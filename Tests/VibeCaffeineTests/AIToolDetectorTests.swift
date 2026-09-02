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

    func testCandidatePathsIncludeCursorChats() throws {
        let paths = AIToolDetector.candidatePaths(for: testHome)
        XCTAssertTrue(
            paths.contains(testHome.appendingPathComponent(".cursor/chats")),
            "Cursor CLI chat session directory should be monitored"
        )
    }

    func testCandidatePathsIncludeAllKnownTools() throws {
        let paths = AIToolDetector.candidatePaths(for: testHome)
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".claude/projects")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".codex/sessions")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".local/share/opencode/log")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".pi/agent/sessions")))
        XCTAssertTrue(paths.contains(testHome.appendingPathComponent(".cursor/chats")))
        XCTAssertEqual(paths.count, 5)
    }
}
