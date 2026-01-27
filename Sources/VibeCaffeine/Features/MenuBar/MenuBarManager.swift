import AppKit

final class MenuBarManager: NSObject {
    private var statusItem: NSStatusItem?
    private let appState: AppState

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

        setupMenu()
        updateIcon()
    }

    private func setupMenu() {
        let menu = NSMenu()

        let modeItem = NSMenuItem(title: "Mode: Auto", action: nil, keyEquivalent: "")
        modeItem.tag = 100
        menu.addItem(modeItem)

        let statusItem = NSMenuItem(title: "Status: Idle", action: nil, keyEquivalent: "")
        statusItem.tag = 101
        menu.addItem(statusItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.statusItem?.menu = menu
    }

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            // Right-click shows menu (handled automatically by setting statusItem.menu)
            updateMenuItems()
            statusItem?.button?.performClick(nil)
        } else {
            // Left-click toggles mode
            statusItem?.menu = nil
            appState.toggleMode()
            setupMenu()
        }
    }

    private func updateMenuItems() {
        guard let menu = statusItem?.menu else { return }

        if let modeItem = menu.item(withTag: 100) {
            modeItem.title = "Mode: \(appState.mode == .auto ? "Auto" : "Manual")"
        }

        if let statusItem = menu.item(withTag: 101) {
            statusItem.title = "Status: \(appState.isCaffeinated ? "Caffeinated" : "Idle")"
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
