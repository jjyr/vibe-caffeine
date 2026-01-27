import XCTest
@testable import VibeCaffeine

final class SleepManagerTests: XCTestCase {

    func testPreventSleepAndAllowSleep() throws {
        let manager = SleepManager()

        // Initially not preventing sleep
        XCTAssertFalse(manager.isPreventing)

        // Prevent sleep
        let preventResult = manager.preventSleep(reason: "Test")
        XCTAssertTrue(preventResult)
        XCTAssertTrue(manager.isPreventing)

        // Calling preventSleep again should return true (idempotent)
        let preventAgain = manager.preventSleep(reason: "Test Again")
        XCTAssertTrue(preventAgain)
        XCTAssertTrue(manager.isPreventing)

        // Allow sleep
        let allowResult = manager.allowSleep()
        XCTAssertTrue(allowResult)
        XCTAssertFalse(manager.isPreventing)

        // Calling allowSleep again should return true (idempotent)
        let allowAgain = manager.allowSleep()
        XCTAssertTrue(allowAgain)
        XCTAssertFalse(manager.isPreventing)
    }

    func testDeinitReleasesAssertion() throws {
        var manager: SleepManager? = SleepManager()
        _ = manager?.preventSleep(reason: "Test Deinit")
        XCTAssertTrue(manager?.isPreventing ?? false)

        // Setting to nil should trigger deinit and release the assertion
        manager = nil

        // We can't directly verify the assertion is released,
        // but we can verify no crash occurs
    }
}
