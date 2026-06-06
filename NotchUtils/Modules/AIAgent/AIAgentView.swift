import SwiftUI

// MARK: - Expanded view

struct AIAgentView: View {
    @ObservedObject var monitor: ClaudeAgentMonitor

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Claude", systemImage: "brain.head.profile")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                hookInstallButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            Divider().background(.white.opacity(0.1))

            // Usage gauges
            UsageGaugesView(summary: monitor.usage)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

            Divider().background(.white.opacity(0.1))

            // Sessions list
            if monitor.sessions.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(monitor.sessions) { session in
                            SessionRow(session: session)
                        }
                    }
                }
            }
        }
        .foregroundStyle(.white)
    }

    // MARK: - Sub-views

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 28))
                .foregroundStyle(.white.opacity(0.3))
            Text("No active sessions")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var hookInstallButton: some View {
        Group {
            if !ClaudeHookInstaller.isInstalled() {
                Button {
                    try? ClaudeHookInstaller.install()
                } label: {
                    Label("Install Hooks", systemImage: "bolt.fill")
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.yellow.opacity(0.2))
                        .foregroundStyle(.yellow)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Session row

struct SessionRow: View {
    let session: AgentSession

    var body: some View {
        HStack(spacing: 10) {
            // Status indicator
            Circle()
                .fill(session.status.color)
                .frame(width: 8, height: 8)
                .shadow(color: session.status.color.opacity(session.status == .running ? 0.8 : 0), radius: 4)

            // Project info
            VStack(alignment: .leading, spacing: 2) {
                Text(session.project)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(session.status.label)
                        .font(.system(size: 10))
                        .foregroundStyle(session.status.color.opacity(0.8))

                    if let model = session.model {
                        Text("·")
                            .foregroundStyle(.white.opacity(0.3))
                        Text(shortModelName(model))
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
            }

            Spacer()

            // Token count
            if session.totalTokens > 0 {
                Text(formatTokens(session.totalTokens))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }

            // Relative time
            Text(relativeTime(session.lastActivity))
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    private func shortModelName(_ model: String) -> String {
        // "claude-sonnet-4-6" → "Sonnet 4.6"
        if model.contains("sonnet") { return "Sonnet" }
        if model.contains("haiku") { return "Haiku" }
        if model.contains("opus") { return "Opus" }
        return model
    }

    private func formatTokens(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 1_000 { return String(format: "%.0fk", Double(n) / 1_000) }
        return "\(n)"
    }

    private func relativeTime(_ date: Date) -> String {
        let secs = Int(Date().timeIntervalSince(date))
        if secs < 60 { return "just now" }
        if secs < 3600 { return "\(secs / 60)m ago" }
        return "\(secs / 3600)h ago"
    }
}

// MARK: - Usage gauges

struct UsageGaugesView: View {
    let summary: UsageSummary

    var body: some View {
        HStack(spacing: 12) {
            UsageGauge(
                label: "5h window",
                tokens: summary.session.totalTokens,
                resetDate: summary.sessionResetDate,
                color: .cyan
            )

            Divider()
                .frame(height: 30)
                .background(.white.opacity(0.1))

            UsageGauge(
                label: "Weekly",
                tokens: summary.weekly.totalTokens,
                resetDate: summary.weeklyResetDate,
                color: .purple
            )

            Spacer()

            // Cost estimate
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "$%.3f", summary.session.estimatedCost))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                Text("est. cost")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
    }
}

private struct UsageGauge: View {
    let label: String
    let tokens: Int
    let resetDate: Date
    let color: Color

    private var countdown: String {
        let secs = max(0, Int(resetDate.timeIntervalSinceNow))
        if secs < 3600 { return "\(secs / 60)m" }
        return "\(secs / 3600)h \((secs % 3600) / 60)m"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.45))

            Text(formatTokens(tokens))
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(color)

            HStack(spacing: 3) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 8))
                Text(countdown)
                    .font(.system(size: 9))
            }
            .foregroundStyle(.white.opacity(0.35))
        }
    }

    private func formatTokens(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM tok", Double(n) / 1_000_000) }
        if n >= 1_000 { return String(format: "%.0fk tok", Double(n) / 1_000) }
        return "\(n) tok"
    }
}

// MARK: - Collapsed dots (used by CollapsedView)

struct AgentStatusDotsView: View {
    @ObservedObject var monitor: ClaudeAgentMonitor

    private var activeSessions: [AgentSession] {
        monitor.sessions.filter { $0.status == .running || $0.status == .waiting }
    }

    var body: some View {
        if !activeSessions.isEmpty {
            HStack(spacing: 4) {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.6))

                ForEach(activeSessions.prefix(4)) { session in
                    Circle()
                        .fill(session.status.color)
                        .frame(width: 6, height: 6)
                        .shadow(color: session.status.color, radius: session.status == .running ? 3 : 0)
                }

                if activeSessions.count > 4 {
                    Text("+\(activeSessions.count - 4)")
                        .font(.system(size: 8))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
    }
}
