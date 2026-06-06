import Foundation
import Combine

// MARK: - JSONL entry types (subset we care about)

private struct JSONLEntry: Decodable {
    let type: String?
    let role: String?
    let message: MessagePayload?
    let sessionId: String?
    let model: String?

    enum CodingKeys: String, CodingKey {
        case type, role, message, model
        case sessionId = "session_id"
    }
}

private struct MessagePayload: Decodable {
    let usage: UsagePayload?
    let model: String?
    let role: String?
}

struct UsagePayload: Decodable {
    let inputTokens: Int?
    let outputTokens: Int?
    let cacheReadInputTokens: Int?
    let cacheCreationInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
    }
}

// MARK: - Session log entry (parsed)

struct SessionLogEntry {
    let sessionID: String
    let projectPath: String   // the ~/.claude/projects/<encoded-path> directory
    let model: String?
    let usage: UsagePayload?
    let timestamp: Date       // file modification date
}

// MARK: - SessionLogWatcher

/// Watches ~/.claude/projects/*/*.jsonl via FSEvents and extracts session/usage info.
/// @unchecked Sendable: internal state mutated only on DispatchQueue inside FileWatcher;
/// callbacks always dispatched to MainActor via Task.
final class SessionLogWatcher: @unchecked Sendable {

    typealias UpdateHandler = @Sendable ([SessionLogEntry]) -> Void

    private let claudeProjectsDir: URL
    private var watcher: FileWatcher?
    /// Set before calling start(). Callback is always dispatched to main actor by the caller.
    var onUpdate: UpdateHandler?
    private var knownFiles: Set<URL> = []

    init() {
        self.claudeProjectsDir = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent(".claude/projects")
    }

    func start() {
        guard FileManager.default.fileExists(atPath: claudeProjectsDir.path) else { return }

        watcher = FileWatcher(
            paths: [claudeProjectsDir.path],
            latency: 0.3
        ) { [weak self] changed in
            let jsonlPaths = changed.filter { $0.hasSuffix(".jsonl") }
            guard !jsonlPaths.isEmpty else { return }
            Task { [weak self] in
                await self?.processChanges(at: jsonlPaths)
            }
        }
        watcher?.start()

        // Initial scan
        Task { await scanAll() }
    }

    func stop() {
        watcher?.stop()
        watcher = nil
    }

    // MARK: - Parsing

    private func processChanges(at paths: [String]) async {
        var entries: [SessionLogEntry] = []
        for path in paths {
            if let entry = await parseLastEntry(at: URL(fileURLWithPath: path)) {
                entries.append(entry)
            }
        }
        if !entries.isEmpty { onUpdate?(entries) }
    }

    private func scanAll() async {
        guard let projectDirs = try? FileManager.default.contentsOfDirectory(
            at: claudeProjectsDir,
            includingPropertiesForKeys: nil
        ) else { return }

        var entries: [SessionLogEntry] = []
        for dir in projectDirs {
            guard let jsonlFiles = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey]
            ).filter({ $0.pathExtension == "jsonl" }) else { continue }

            for file in jsonlFiles {
                if let entry = await parseLastEntry(at: file) {
                    entries.append(entry)
                }
            }
        }
        if !entries.isEmpty { onUpdate?(entries) }
    }

    /// Parse the last assistant message from the JSONL file to get session ID, model, usage.
    private func parseLastEntry(at url: URL) async -> SessionLogEntry? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let lines = String(decoding: data, as: UTF8.self)
            .components(separatedBy: .newlines)
            .filter { !$0.isEmpty }

        // Walk backwards to find the last assistant message with usage
        let decoder = JSONDecoder()
        for line in lines.reversed() {
            guard let lineData = line.data(using: .utf8),
                  let entry = try? decoder.decode(JSONLEntry.self, from: lineData) else { continue }

            // We want assistant-role messages with usage, or summary entries
            if entry.role == "assistant" || entry.type == "assistant",
               let usage = entry.message?.usage ?? nil {
                let sessionID = entry.sessionId ?? url.deletingPathExtension().lastPathComponent
                let projectPath = url.deletingLastPathComponent().lastPathComponent
                let modDate = (try? url.resourceValues(forKeys: [.contentModificationDateKey])
                    .contentModificationDate) ?? Date()
                return SessionLogEntry(
                    sessionID: sessionID,
                    projectPath: projectPath,
                    model: entry.model ?? entry.message?.model,
                    usage: usage,
                    timestamp: modDate
                )
            }
        }

        // Fallback: no usage found, but file exists → return minimal entry
        let sessionID = url.deletingPathExtension().lastPathComponent
        let projectPath = url.deletingLastPathComponent().lastPathComponent
        let modDate = (try? url.resourceValues(forKeys: [.contentModificationDateKey])
            .contentModificationDate) ?? Date()
        return SessionLogEntry(
            sessionID: sessionID,
            projectPath: projectPath,
            model: nil,
            usage: nil,
            timestamp: modDate
        )
    }

    /// Decode project path: ~/.claude/projects uses URL-encoded directory names.
    static func decodedProjectName(from encoded: String) -> String {
        // Claude encodes paths like: -Users-nick-Code-my-project → /Users/nick/Code/my-project
        let decoded = encoded.replacingOccurrences(of: "-", with: "/")
        return URL(fileURLWithPath: decoded).lastPathComponent.isEmpty
            ? encoded
            : URL(fileURLWithPath: decoded).lastPathComponent
    }
}
