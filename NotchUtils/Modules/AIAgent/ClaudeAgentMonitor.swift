import Foundation
import Combine

/// Merges hook events (real-time) + JSONL session log entries (history/multi-session)
/// into a unified list of AgentSessions.
@MainActor
final class ClaudeAgentMonitor: ObservableObject {

    @Published private(set) var sessions: [AgentSession] = []
    @Published private(set) var usage = UsageSummary()

    private let eventsDir: URL
    private var hookWatcher: FileWatcher?
    private let logWatcher: SessionLogWatcher
    private let usageMonitor = UsageMonitor()
    private var usageCancellable: AnyCancellable?

    init() {
        eventsDir = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Application Support/NotchUtils/agent-events")
        logWatcher = SessionLogWatcher()
        // Set callback after init so self is fully initialized
        logWatcher.onUpdate = { [weak self] entries in
            Task { @MainActor in
                self?.handleLogEntries(entries)
            }
        }
    }

    // MARK: - Start / stop

    func start() {
        try? FileManager.default.createDirectory(at: eventsDir, withIntermediateDirectories: true)

        // Watch hook event files
        hookWatcher = FileWatcher(paths: [eventsDir.path], latency: 0.2) { [weak self] paths in
            let jsonPaths = paths.filter { $0.hasSuffix(".json") }
            guard !jsonPaths.isEmpty else { return }
            Task { @MainActor in
                self?.processHookEvents(at: jsonPaths.map { URL(fileURLWithPath: $0) })
            }
        }
        hookWatcher?.start()

        // Scan any existing event files on startup
        Task { await scanExistingEvents() }

        // Start JSONL watcher
        logWatcher.start()

        // Mirror usage from UsageMonitor
        usageCancellable = usageMonitor.$summary.receive(on: RunLoop.main).assign(to: \.usage, on: self)
    }

    func stop() {
        hookWatcher?.stop()
        hookWatcher = nil
        logWatcher.stop()
        usageCancellable = nil
    }

    // MARK: - Hook events

    private func processHookEvents(at urls: [URL]) {
        let decoder = JSONDecoder()
        for url in urls {
            guard let data = try? Data(contentsOf: url),
                  let event = try? decoder.decode(HookEvent.self, from: data) else { continue }
            applyHookEvent(event)
        }
    }

    func applyHookEvent(_ event: HookEvent) {
        let projectName = URL(fileURLWithPath: event.cwd).lastPathComponent

        if let idx = sessions.firstIndex(where: { $0.id == event.sessionID }) {
            sessions[idx].lastActivity = event.timestamp
            sessions[idx].workingDirectory = event.cwd
            if let model = event.model { sessions[idx].model = model }
            switch event.event {
            case .stop:        sessions[idx].status = .done
            case .notification: sessions[idx].status = .waiting
            case .sessionStart: sessions[idx].status = .running
            }
        } else {
            let status: AgentStatus
            switch event.event {
            case .stop:        status = .done
            case .notification: status = .waiting
            case .sessionStart: status = .running
            }
            sessions.append(AgentSession(
                id: event.sessionID,
                project: projectName,
                status: status,
                model: event.model,
                lastActivity: event.timestamp,
                workingDirectory: event.cwd
            ))
        }

        // Keep list sorted by most-recent activity
        sessions.sort { $0.lastActivity > $1.lastActivity }
        // Trim sessions older than 24h with status=done
        let cutoff = Date().addingTimeInterval(-24 * 3600)
        sessions.removeAll { $0.status == .done && $0.lastActivity < cutoff }
    }

    private func scanExistingEvents() async {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: eventsDir, includingPropertiesForKeys: nil
        ).filter({ $0.pathExtension == "json" }) else { return }

        await MainActor.run { processHookEvents(at: files) }
    }

    // MARK: - JSONL log entries

    private func handleLogEntries(_ entries: [SessionLogEntry]) {
        usageMonitor.update(with: entries)

        // Sum all turns per session — entries now represent every assistant message.
        struct Totals {
            var model: String?
            var inputTokens = 0
            var outputTokens = 0
            var cacheReadTokens = 0
            var cacheWriteTokens = 0
            var latestTimestamp = Date.distantPast
            var projectPath = ""
        }
        var bySession: [String: Totals] = [:]
        for entry in entries {
            var t = bySession[entry.sessionID] ?? Totals()
            t.projectPath = entry.projectPath
            if let m = entry.model { t.model = m }
            t.inputTokens      += entry.usage?.inputTokens            ?? 0
            t.outputTokens     += entry.usage?.outputTokens           ?? 0
            t.cacheReadTokens  += entry.usage?.cacheReadInputTokens   ?? 0
            t.cacheWriteTokens += entry.usage?.cacheCreationInputTokens ?? 0
            if entry.timestamp > t.latestTimestamp { t.latestTimestamp = entry.timestamp }
            bySession[entry.sessionID] = t
        }

        for (sessionID, totals) in bySession {
            let projectName = SessionLogWatcher.decodedProjectName(from: totals.projectPath)
            if let idx = sessions.firstIndex(where: { $0.id == sessionID }) {
                if let model = totals.model { sessions[idx].model = model }
                sessions[idx].inputTokens      = totals.inputTokens
                sessions[idx].outputTokens     = totals.outputTokens
                sessions[idx].cacheReadTokens  = totals.cacheReadTokens
                sessions[idx].cacheWriteTokens = totals.cacheWriteTokens
            } else {
                let ts = totals.latestTimestamp == .distantPast ? Date() : totals.latestTimestamp
                var session = AgentSession(
                    id: sessionID,
                    project: projectName,
                    status: .done,
                    model: totals.model,
                    lastActivity: ts
                )
                session.inputTokens      = totals.inputTokens
                session.outputTokens     = totals.outputTokens
                session.cacheReadTokens  = totals.cacheReadTokens
                session.cacheWriteTokens = totals.cacheWriteTokens
                sessions.append(session)
            }
        }
        sessions.sort { $0.lastActivity > $1.lastActivity }
    }
}
