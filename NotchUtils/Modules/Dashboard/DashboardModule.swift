import SwiftUI

/// Home tab — shows glanceable summaries from every other module.
/// Holds references to sibling stores; owns no data source of its own.
@MainActor
final class DashboardModule: NotchModule {

    static let moduleID = "dashboard"

    let id = moduleID
    let title = "Home"
    let icon = "square.grid.2x2"

    private let agent: ClaudeAgentMonitor
    private let calendar: CalendarStore
    private let notes: NotesStore

    init(agent: ClaudeAgentMonitor, calendar: CalendarStore, notes: NotesStore) {
        self.agent    = agent
        self.calendar = calendar
        self.notes    = notes
    }

    func makeExpandedView() -> AnyView {
        AnyView(DashboardView(agent: agent, calendar: calendar, notes: notes))
    }

    // No live activity — other modules handle their own peeks.
}
