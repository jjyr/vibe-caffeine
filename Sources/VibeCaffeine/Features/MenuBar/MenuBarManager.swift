import AppKit
import ServiceManagement

final class MenuBarManager: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let appState: AppState
    private lazy var menu: NSMenu = {
        let menu = NSMenu()
        menu.delegate = self

        let modeItem = NSMenuItem(title: "Mode: Auto", action: nil, keyEquivalent: "")
        modeItem.tag = 100
        menu.addItem(modeItem)

        let statusItem = NSMenuItem(title: "Status: Idle", action: nil, keyEquivalent: "")
        statusItem.tag = 101
        menu.addItem(statusItem)

        menu.addItem(NSMenuItem.separator())

        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        launchItem.tag = 102
        menu.addItem(launchItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }()

    init(appState: AppState) {
        self.appState = appState
        super.init()
        setupStatusItem()
        appState.onStateChange = { [weak self] in
            self?.updateIcon()
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        guard let button = statusItem?.button else { return }

        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.action = #selector(handleClick(_:))
        button.target = self

        // Don't set menu here - we'll show it manually on right-click
        updateIcon()
    }

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            // Right-click: show menu
            showMenu()
        } else {
            // Left-click: toggle mode
            appState.toggleMode()
        }
    }

    private func showMenu() {
        updateMenuItems()
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        // Clear menu after it closes so left-click works again
        DispatchQueue.main.async {
            self.statusItem?.menu = nil
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        // Ensure menu is cleared when closed
        statusItem?.menu = nil
    }

    private func updateMenuItems() {
        if let modeItem = menu.item(withTag: 100) {
            modeItem.title = "Mode: \(appState.mode == .auto ? "Auto" : "Manual")"
        }

        if let statusItem = menu.item(withTag: 101) {
            statusItem.title = "Status: \(appState.isCaffeinated ? "Caffeinated" : "Idle")"
        }

        if let launchItem = menu.item(withTag: 102) {
            launchItem.state = isLaunchAtLoginEnabled ? .on : .off
        }
    }

    // MARK: - Launch at Login

    private var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if isLaunchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            print("[MenuBarManager] Failed to toggle launch at login: \(error)")
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func updateIcon() {
        let title: String
        switch (appState.mode, appState.isCaffeinated) {
        case (.auto, false):
            title = "☕️"  // Idle - empty cup
        case (.auto, true):
            title = "☕️"  // Active - will add indicator
        case (.manual, _):
            title = "🔒"  // Manual mode - locked
        }

        statusItem?.button?.title = title

        // Try SF Symbols as image (works better on some systems)
        let symbolName: String
        switch (appState.mode, appState.isCaffeinated) {
        case (.auto, false):
            symbolName = "cup.and.saucer"
        case (.auto, true):
            symbolName = "cup.and.saucer.fill"
        case (.manual, _):
            symbolName = "lock.fill"
        }

        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Vibe Caffeine") {
            image.isTemplate = true
            statusItem?.button?.image = image
            statusItem?.button?.title = ""  // Clear text if image works
        }
    }
}
