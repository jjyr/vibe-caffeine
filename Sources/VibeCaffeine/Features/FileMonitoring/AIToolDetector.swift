import Foundation

struct AIToolDetector {
    /// Session/log directories of known AI coding tools that exist on the current machine.
    /// Monitored by `FileMonitor` — writes to any of these indicate an active AI tool session.
    static let monitoredPaths: [URL] = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return candidatePaths(for: home).filter { FileManager.default.fileExists(atPath: $0.path) }
    }()

    /// All known AI coding tool session/log directories for the given home directory,
    /// whether or not they exist locally.
    static func candidatePaths(for home: URL) -> [URL] {
        return [
            // Claude Code session files
            home.appendingPathComponent(".claude/projects"),
            // Codex session files
            home.appendingPathComponent(".codex/sessions"),
            // OpenCode log files
            home.appendingPathComponent(".local/share/opencode/log"),
            // pi session files
            home.appendingPathComponent(".pi/agent/sessions"),
            // Cursor CLI (cursor-agent) chat session files
            home.appendingPathComponent(".cursor/chats")
        ]
    }
}
