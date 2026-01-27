import Foundation

enum AppMode: String {
    case auto = "auto"
    case manual = "manual"
}

final class AppState {
    private(set) var mode: AppMode = .auto
    private(set) var isCaffeinated: Bool = false

    private let sleepManager = SleepManager()
    private let fileMonitor = FileMonitor()
    private var idleTimer: Timer?
    private let idleTimeout: TimeInterval = 30

    var onStateChange: (() -> Void)?

    private let debugMode: Bool

    init() {
        debugMode = ProcessInfo.processInfo.environment["VIBE_DEBUG"] != nil
        setupFileMonitor()

        if debugMode {
            print("[AppState] Debug mode enabled")
            print("[AppState] Monitored paths: \(AIToolDetector.monitoredPaths.map { $0.path })")
        }
    }

    private func setupFileMonitor() {
        fileMonitor.debugLogging = debugMode
        fileMonitor.onActivity = { [weak self] in
            DispatchQueue.main.async {
                self?.handleActivity()
            }
        }
        fileMonitor.watch(directories: AIToolDetector.monitoredPaths)
    }

    private func handleActivity() {
        if debugMode {
            print("[AppState] Activity detected! mode=\(mode), isCaffeinated=\(isCaffeinated)")
        }

        guard mode == .auto else { return }

        if !isCaffeinated {
            activate()
        }
        resetIdleTimer()
    }

    private func resetIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: idleTimeout, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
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
        onStateChange?()
    }

    private func activate() {
        isCaffeinated = true
        sleepManager.preventSleep()
        onStateChange?()
    }

    private func deactivate() {
        isCaffeinated = false
        sleepManager.allowSleep()
        idleTimer?.invalidate()
        idleTimer = nil
        onStateChange?()
    }
}
