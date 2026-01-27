---
title: "feat: Vibe Caffeine macOS Menu Bar App"
type: feat
date: 2026-01-27
---

# Vibe Caffeine macOS Menu Bar App

## Overview

构建一个 Swift 原生 macOS 菜单栏应用，当检测到 AI 编程工具（Claude Code、Codex、OpenCode）正在活跃工作时，自动阻止 Mac 进入睡眠状态。支持自动检测和手动强制两种模式。

## Problem Statement / Motivation

AI 编程工具（如 Claude Code、Codex）执行长时间任务时，Mac 可能因空闲而进入睡眠，导致任务中断。现有的 caffeinate 命令或 Amphetamine 等工具需要手动开关，无法智能判断 AI 是否真正在工作。

## Proposed Solution

通过监控 AI 工具的 session/log 文件变化来检测活动状态，比进程检测更准确。

### 架构设计

```
┌─────────────────────────────────────────────────────────┐
│                    VibeCaffeineApp                      │
├─────────────────────────────────────────────────────────┤
│  MenuBarManager          AppState           FileMonitor │
│  ┌───────────┐      ┌─────────────┐     ┌────────────┐ │
│  │NSStatusItem│◄────│ isActive    │◄────│ DispatchSrc│ │
│  │   Icon    │      │ mode        │     │  Watchers  │ │
│  └───────────┘      │ lastActivity│     └────────────┘ │
│        │            └──────┬──────┘           │        │
│        ▼                   │                  │        │
│  User Click ───────────────┼──────────────────┘        │
│                            ▼                           │
│                    ┌─────────────┐                     │
│                    │SleepManager │                     │
│                    │IOPMAssertion│                     │
│                    └─────────────┘                     │
└─────────────────────────────────────────────────────────┘
```

## Technical Approach

### 项目结构

```
VibeCaffeine/
├── VibeCaffeine.xcodeproj
├── VibeCaffeine/
│   ├── App/
│   │   ├── main.swift                 # App entry point
│   │   └── AppDelegate.swift          # NSApplicationDelegate
│   ├── Features/
│   │   ├── MenuBar/
│   │   │   └── MenuBarManager.swift   # NSStatusItem management
│   │   ├── SleepPrevention/
│   │   │   └── SleepManager.swift     # IOPMAssertion wrapper
│   │   └── FileMonitoring/
│   │       ├── FileMonitor.swift      # DispatchSource file watcher
│   │       └── AIToolDetector.swift   # AI tool detection logic
│   ├── State/
│   │   └── AppState.swift             # Central state management
│   ├── Resources/
│   │   ├── Assets.xcassets/
│   │   │   └── AppIcon.appiconset/
│   │   └── Info.plist
│   └── VibeCaffeine.entitlements
└── README.md
```

### 核心组件

#### 1. SleepManager.swift

```swift
import IOKit
import IOKit.pwr_mgt

final class SleepManager {
    private var assertionID: IOPMAssertionID = 0
    private var isPreventingSleep = false

    @discardableResult
    func preventSleep(reason: String = "AI tool is working") -> Bool {
        guard !isPreventingSleep else { return true }

        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypeNoDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &assertionID
        )

        isPreventingSleep = (result == kIOReturnSuccess)
        return isPreventingSleep
    }

    @discardableResult
    func allowSleep() -> Bool {
        guard isPreventingSleep else { return true }

        let result = IOPMAssertionRelease(assertionID)
        if result == kIOReturnSuccess {
            isPreventingSleep = false
            assertionID = 0
            return true
        }
        return false
    }

    var isPreventing: Bool { isPreventingSleep }

    deinit { allowSleep() }
}
```

#### 2. FileMonitor.swift

```swift
import Foundation

final class FileMonitor {
    private var sources: [DispatchSourceFileSystemObject] = []
    private var fileDescriptors: [CInt] = []
    private let queue = DispatchQueue(label: "FileMonitor")

    var onActivity: (() -> Void)?

    func watch(directories: [URL]) {
        for url in directories {
            guard let fd = openDirectory(url) else { continue }
            fileDescriptors.append(fd)

            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd,
                eventMask: [.write, .extend],
                queue: queue
            )

            source.setEventHandler { [weak self] in
                DispatchQueue.main.async {
                    self?.onActivity?()
                }
            }

            source.setCancelHandler {
                close(fd)
            }

            source.resume()
            sources.append(source)
        }
    }

    private func openDirectory(_ url: URL) -> CInt? {
        let fd = open(url.path, O_EVTONLY)
        return fd != -1 ? fd : nil
    }

    func stop() {
        sources.forEach { $0.cancel() }
        sources.removeAll()
        fileDescriptors.removeAll()
    }

    deinit { stop() }
}
```

#### 3. AIToolDetector.swift

```swift
import Foundation

struct AIToolDetector {
    static let monitoredPaths: [URL] = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            home.appendingPathComponent(".claude/projects"),
            home.appendingPathComponent(".codex/sessions"),
            home.appendingPathComponent(".local/share/opencode/log")
        ].filter { FileManager.default.fileExists(atPath: $0.path) }
    }()
}
```

#### 4. AppState.swift

```swift
import Foundation

enum AppMode: String {
    case auto = "auto"
    case manual = "manual"
}

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var mode: AppMode = .auto
    @Published private(set) var isCaffeinated: Bool = false

    private let sleepManager = SleepManager()
    private let fileMonitor = FileMonitor()
    private var idleTimer: Timer?
    private let idleTimeout: TimeInterval = 30

    init() {
        setupFileMonitor()
    }

    private func setupFileMonitor() {
        fileMonitor.onActivity = { [weak self] in
            self?.handleActivity()
        }
        fileMonitor.watch(directories: AIToolDetector.monitoredPaths)
    }

    private func handleActivity() {
        guard mode == .auto else { return }

        if !isCaffeinated {
            activate()
        }
        resetIdleTimer()
    }

    private func resetIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: idleTimeout, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.deactivateIfAuto()
            }
        }
    }

    private func deactivateIfAuto() {
        guard mode == .auto else { return }
        deactivate()
    }

    func toggleMode() {
        switch mode {
        case .auto:
            mode = .manual
            activate()
        case .manual:
            mode = .auto
            deactivate()
        }
    }

    private func activate() {
        isCaffeinated = true
        sleepManager.preventSleep()
    }

    private func deactivate() {
        isCaffeinated = false
        sleepManager.allowSleep()
    }
}
```

#### 5. MenuBarManager.swift

```swift
import AppKit

@MainActor
final class MenuBarManager {
    private var statusItem: NSStatusItem?
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
        setupStatusItem()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        guard let button = statusItem?.button else { return }
        button.sendAction(on: [.leftMouseUp])
        button.action = #selector(handleClick)
        button.target = self

        updateIcon()
    }

    @objc private func handleClick() {
        appState.toggleMode()
        updateIcon()
    }

    private func updateIcon() {
        let iconName: String
        switch (appState.mode, appState.isCaffeinated) {
        case (.auto, false):
            iconName = "cup.and.saucer"
        case (.auto, true):
            iconName = "cup.and.saucer.fill"
        case (.manual, _):
            iconName = "lock.fill"
        }

        statusItem?.button?.image = NSImage(
            systemSymbolName: iconName,
            accessibilityDescription: "Vibe Caffeine"
        )
        statusItem?.button?.image?.isTemplate = true
    }
}
```

#### 6. AppDelegate.swift

```swift
import AppKit

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    private var appState: AppState!
    private var menuBarManager: MenuBarManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        appState = AppState()
        menuBarManager = MenuBarManager(appState: appState)
    }
}
```

### Info.plist 配置

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Vibe Caffeine</string>
    <key>CFBundleIdentifier</key>
    <string>com.yourname.VibeCaffeine</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
```

## Implementation Phases

### Phase 1: 项目基础

- [ ] 创建 Xcode 项目 (macOS App, Swift, AppKit)
- [ ] 配置 Info.plist (LSUIElement = true)
- [ ] 实现 SleepManager (IOPMAssertion)
- [ ] 验证睡眠阻止功能

### Phase 2: 菜单栏 UI

- [ ] 实现 MenuBarManager
- [ ] 添加 SF Symbols 图标
- [ ] 实现点击切换逻辑
- [ ] 添加右键菜单（退出选项）

### Phase 3: 文件监控

- [ ] 实现 FileMonitor (DispatchSource)
- [ ] 实现 AIToolDetector (路径配置)
- [ ] 实现 AppState (状态管理)
- [ ] 连接监控与睡眠控制

### Phase 4: 完善

- [ ] 添加 30 秒超时逻辑
- [ ] 图标状态更新
- [ ] 测试各种场景
- [ ] 优化资源占用

## Acceptance Criteria

### Functional Requirements

- [ ] 启动后显示菜单栏图标，不显示 Dock 图标
- [ ] 自动模式：检测到 AI 工具活动时阻止睡眠
- [ ] 自动模式：30 秒无活动后允许睡眠
- [ ] 手动模式：强制阻止睡眠
- [ ] 单击图标切换模式
- [ ] 图标正确反映当前状态

### Non-Functional Requirements

- [ ] 内存占用 < 20MB
- [ ] CPU 占用接近 0%（空闲时）
- [ ] 支持 macOS 13+

## Dependencies

- IOKit.framework (睡眠控制)
- AppKit.framework (菜单栏 UI)
- 无第三方依赖

## References

### 监控路径

| 工具 | 路径 |
|------|------|
| Claude Code | `~/.claude/projects/*/*.jsonl` |
| Codex | `~/.codex/sessions/*/*/*.jsonl` |
| OpenCode | `~/.local/share/opencode/log/*.log` |

### 技术文档

- [NSStatusItem](https://developer.apple.com/documentation/appkit/nsstatusitem)
- [IOPMAssertionTypes](https://developer.apple.com/documentation/iokit/iopmlib_h/iopmassertiontypes)
- [DispatchSource.FileSystemEvent](https://developer.apple.com/documentation/dispatch/dispatchsource/filesystemevent)

### 设计文档

- [Brainstorm](../brainstorms/2026-01-27-vibe-caffeine-brainstorm.md)
