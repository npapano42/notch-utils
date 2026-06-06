import SwiftUI

/// The pluggable module protocol — each feature area implements this.
@MainActor
protocol NotchModule: AnyObject {
    /// Stable, unique identifier used in settings persistence.
    var id: String { get }
    var title: String { get }
    /// SF Symbol name for the module icon.
    var icon: String { get }

    /// The full expanded view rendered when this module is the active expanded content.
    @MainActor
    func makeExpandedView() -> AnyView

    /// Optional: supply live activity events to show while the notch is collapsed/peeking.
    var liveActivityProvider: (any LiveActivityProviding)? { get }
}

extension NotchModule {
    var liveActivityProvider: (any LiveActivityProviding)? { nil }
}

// MARK: - Live activity protocol

/// A source that can push transient peek-activities into the LiveActivityQueue.
@MainActor
protocol LiveActivityProviding: AnyObject {
    func start()
    func stop()
}

// MARK: - LiveActivity

struct LiveActivity: Identifiable {
    let id: UUID
    let icon: String          // SF Symbol
    let title: String
    let subtitle: String?
    let color: Color
    let duration: TimeInterval // how long to show the peek (0 = until dismissed)
    let priority: Int          // higher = shown first

    /// When set, tapping the peek expands directly to this module instead of the first module.
    let moduleID: String?

    init(
        icon: String,
        title: String,
        subtitle: String? = nil,
        color: Color = .accentColor,
        duration: TimeInterval = 4,
        priority: Int = 0,
        moduleID: String? = nil
    ) {
        self.id = UUID()
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.color = color
        self.duration = duration
        self.priority = priority
        self.moduleID = moduleID
    }
}
