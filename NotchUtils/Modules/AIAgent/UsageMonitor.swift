import Foundation
import Combine

// MARK: - Usage window models

struct UsageWindow {
    var inputTokens: Int = 0
    var outputTokens: Int = 0
    var cacheReadTokens: Int = 0
    var cacheWriteTokens: Int = 0

    var totalTokens: Int { inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens }
    var estimatedCost: Double {
        // Claude Sonnet pricing: $3/M input, $15/M output, $0.30/M cache read, $3.75/M cache write
        let inputCost     = Double(inputTokens)     / 1_000_000 * 3.0
        let outputCost    = Double(outputTokens)    / 1_000_000 * 15.0
        let cacheReadCost = Double(cacheReadTokens) / 1_000_000 * 0.30
        let cacheWriteCost = Double(cacheWriteTokens) / 1_000_000 * 3.75
        return inputCost + outputCost + cacheReadCost + cacheWriteCost
    }
}

struct UsageSummary {
    // 5-hour rolling window (Claude's "session" limit)
    var session: UsageWindow = UsageWindow()
    var sessionWindowStart: Date = Date()
    var sessionResetDate: Date { sessionWindowStart.addingTimeInterval(5 * 3600) }

    // Weekly window
    var weekly: UsageWindow = UsageWindow()
    var weeklyWindowStart: Date = Calendar.current.startOfWeek(for: Date())
    var weeklyResetDate: Date { weeklyWindowStart.addingTimeInterval(7 * 24 * 3600) }
}

extension Calendar {
    func startOfWeek(for date: Date) -> Date {
        let components = dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return self.date(from: components) ?? date
    }
}

// MARK: - UsageMonitor

/// On-device usage monitor: sums token counts from JSONL session logs across
/// the 5-hour rolling and weekly windows. No network call needed for v1.
@MainActor
final class UsageMonitor: ObservableObject {
    @Published private(set) var summary = UsageSummary()

    private let claudeProjectsDir = URL(fileURLWithPath: NSHomeDirectory())
        .appendingPathComponent(".claude/projects")

    /// Feed in session log entries from SessionLogWatcher.
    func update(with entries: [SessionLogEntry]) {
        // Reset accumulators
        var newSummary = UsageSummary()

        // Determine session window start: rolling 5h from oldest recent entry
        let sessionCutoff = Date().addingTimeInterval(-5 * 3600)
        let weeklyCutoff = Calendar.current.startOfWeek(for: Date())

        for entry in entries {
            guard let usage = entry.usage else { continue }

            let inputT = usage.inputTokens ?? 0
            let outputT = usage.outputTokens ?? 0
            let cacheRead = usage.cacheReadInputTokens ?? 0
            let cacheWrite = usage.cacheCreationInputTokens ?? 0

            // Weekly accumulation
            if entry.timestamp >= weeklyCutoff {
                newSummary.weekly.inputTokens += inputT
                newSummary.weekly.outputTokens += outputT
                newSummary.weekly.cacheReadTokens += cacheRead
                newSummary.weekly.cacheWriteTokens += cacheWrite
            }

            // 5-hour rolling accumulation
            if entry.timestamp >= sessionCutoff {
                newSummary.session.inputTokens += inputT
                newSummary.session.outputTokens += outputT
                newSummary.session.cacheReadTokens += cacheRead
                newSummary.session.cacheWriteTokens += cacheWrite
            }
        }

        summary = newSummary
    }
}
