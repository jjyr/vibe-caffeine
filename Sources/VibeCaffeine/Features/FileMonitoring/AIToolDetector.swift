import Foundation

struct AIToolDetector {
    static let monitoredPaths: [URL] = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            // Claude Code session files
            home.appendingPathComponent(".claude/projects"),
            // Codex session files
            home.appendingPathComponent(".codex/sessions"),
            // OpenCode log files
            home.appendingPathComponent(".local/share/opencode/log")
        ].filter { FileManager.default.fileExists(atPath: $0.path) }
    }()
}
