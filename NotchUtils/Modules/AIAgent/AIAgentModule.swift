import SwiftUI

/// The Claude AI Agent module — status, sessions, and usage.
@MainActor
final class AIAgentModule: NotchModule {

    static let moduleID = "ai-agent"

    let id = moduleID
    let title = "Claude"
    let icon = "brain.head.profile"

    let monitor: ClaudeAgentMonitor
    private let activityProvider: AIAgentLiveActivityProvider

    init(activityQueue: LiveActivityQueue) {
        monitor = ClaudeAgentMonitor()
        activityProvider = AIAgentLiveActivityProvider(activityQueue: activityQueue)

        // Wire monitor → live activity provider
        activityProvider.monitor = monitor
        monitor.start()
        activityProvider.start()
    }

    @MainActor
    func makeExpandedView() -> AnyView {
        AnyView(AIAgentView(monitor: monitor))
    }

    var liveActivityProvider: (any LiveActivityProviding)? { activityProvider }

    // stop() is @MainActor; schedule cleanup asynchronously from deinit
    nonisolated func cleanup() {
        Task { @MainActor [weak self] in self?.monitor.stop() }
    }
}
