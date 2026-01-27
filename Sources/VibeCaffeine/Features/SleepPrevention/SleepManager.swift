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
