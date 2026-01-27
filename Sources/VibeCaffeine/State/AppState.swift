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

    var onStateChange: (() -> Void)?

    init() {
        setupFileMonitor()
    }

    private func setupFileMonitor() {
        fileMonitor.onActivity = { [weak self] in
            Task { @MainActor in
                self?.handleActivity()
            }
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
