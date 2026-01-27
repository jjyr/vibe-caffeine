# Vibe Caffeine 设计头脑风暴

**日期**: 2026-01-27
**状态**: 已确认

## 我们要构建什么

一个 macOS 菜单栏应用，当检测到 AI 编程工具（Claude Code、Codex）正在活跃工作时，自动阻止 Mac 进入睡眠状态。

### 核心功能

1. **自动检测模式**: 监控 AI 工具的 session 文件变化，有活动时自动激活咖啡因
2. **手动模式**: 用户可强制保持咖啡因状态
3. **菜单栏图标**: 简洁的状态指示和模式切换

## 为什么选择这个方案

### 技术选型: Swift

- 原生 macOS 开发，与系统集成最佳
- 菜单栏应用的首选语言
- 直接访问 IOKit 和 FSEvents API
- 程序体积小，资源占用低

### 检测机制: 文件变化监控

**选择原因**: 进程检测只能知道工具是否启动，无法判断是否真正在工作。通过监控 session 文件的修改时间，可以准确判断工具是否在活跃处理任务。

**监控目标**:
| 工具 | Session 文件路径 |
|------|------------------|
| Claude Code | `~/.claude/projects/*/*.jsonl` |
| Codex | `~/.codex/sessions/*/*/*.jsonl` |
| OpenCode | `~/.local/share/opencode/log/*.log` |

**检测逻辑**:
- 使用 FSEvents/DispatchSource 监控目录变化
- 文件有更新 → 激活咖啡因
- 30 秒无更新 → 解除咖啡因

## 关键决策

### 状态模型

```
模式: 自动(Auto) / 手动(Manual)
状态: 休眠(Inactive) / 咖啡因(Caffeine)
```

| 模式 | 触发条件 | 行为 |
|------|----------|------|
| 自动 + 无活动 | session 文件 30秒无变化 | 允许睡眠 |
| 自动 + 有活动 | session 文件有更新 | 阻止睡眠 |
| 手动 | 用户点击切换 | 强制阻止睡眠 |

### 交互设计

- **单击菜单栏图标**: 循环切换 `自动 → 手动 → 自动`
- **图标状态**:
  - 灰色咖啡杯: 自动模式，无咖啡因
  - 亮色咖啡杯: 自动模式，咖啡因激活
  - 亮色咖啡杯+锁: 手动模式，强制咖啡因

### 技术实现

| 组件 | 技术 |
|------|------|
| UI | NSStatusItem (菜单栏) |
| 睡眠阻止 | IOPMAssertionCreateWithName |
| 文件监控 | DispatchSource.makeFileSystemObjectSource |
| 无 Dock 图标 | LSUIElement = true |

## 待确认问题

1. 是否需要"退出"菜单项，或者只通过活动监视器关闭

## 下一步

运行 `/workflows:plan` 生成详细实现计划。
