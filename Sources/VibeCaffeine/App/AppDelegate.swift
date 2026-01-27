import AppKit

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    private var appState: AppState!
    private var menuBarManager: MenuBarManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        appState = AppState()
        menuBarManager = MenuBarManager(appState: appState)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
