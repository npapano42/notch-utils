import SwiftUI

/// Home view — one card per module showing a glanceable summary.
/// Tapping a card expands directly to that module.
struct DashboardView: View {
    @EnvironmentObject private var vm: NotchViewModel
    @ObservedObject var agent: ClaudeAgentMonitor
    @ObservedObject var calendar: CalendarStore
    @ObservedObject var notes: NotesStore

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Home", systemImage: "square.grid.2x2")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            Divider().background(.white.opacity(0.1))

            // Summary cards
            VStack(spacing: 0) {
                SummaryCard(
                    icon: "brain.head.profile",
                    title: "Claude",
                    value: agentSummary,
                    accentColor: agentColor
                ) { vm.expand(to: AIAgentModule.moduleID) }

                Divider().background(.white.opacity(0.08)).padding(.leading, 48)

                SummaryCard(
                    icon: "calendar",
                    title: "Calendar",
                    value: calendar.summary,
                    accentColor: .orange
                ) { vm.expand(to: CalendarModule.moduleID) }

                Divider().background(.white.opacity(0.08)).padding(.leading, 48)

                SummaryCard(
                    icon: "note.text",
                    title: "Notes",
                    value: notes.summary,
                    accentColor: .yellow
                ) { vm.expand(to: NotesModule.moduleID) }
            }
            .padding(.vertical, 6)

            Spacer()
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Agent summary helpers

    private var activeSessions: [AgentSession] {
        agent.sessions.filter { $0.status == .running || $0.status == .waiting }
    }

    private var agentSummary: String {
        let active = activeSessions.count
        if active == 0 { return "No active sessions" }
        return active == 1 ? "1 active session" : "\(active) active sessions"
    }

    private var agentColor: Color {
        guard let first = activeSessions.first else { return .white.opacity(0.4) }
        return first.status == .waiting ? .yellow : .green
    }
}

// MARK: - Summary card

private struct SummaryCard: View {
    let icon: String
    let title: String
    let value: String
    let accentColor: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(accentColor)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.45))
                    Text(value)
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.25))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
