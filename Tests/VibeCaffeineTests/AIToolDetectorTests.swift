import XCTest
@testable import VibeCaffeine

final class AIToolDetectorTests: XCTestCase {

    private var testHome: URL {
        URL(fileURLWithPath: "/Users/test")
    }

    func testCandidatePathsIncludePiSessions() throws {
        let paths = AIToolDetector.candidatePaths(for: testHome)
        XCTAssertTrue(
            paths.contains(testHome.appendingPathComponent(".pi/agent/sessions")),
            "pi session directory should be monitored"
        )
    }

    func testCandidatePathsIncludeAllKnownTools() throws {
        let paths = AIToolDetector.candidatePaths(for: testHome)
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".claude/projects")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".codex/sessions")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".local/share/opencode/log")))
        XCTAssertEqual(paths.count, 4)
    }

    func testMonitoredPathsContainPiWhenInstalled() throws {
        // Environment-dependent: only meaningful on machines where pi is installed.
        let piSessions = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".pi/agent/sessions")
        if FileManager.default.fileExists(atPath: piSessions.path) {
            XCTAssertTrue(AIToolDetector.monitoredPaths.contains(piSessions))
        }
    }
}
