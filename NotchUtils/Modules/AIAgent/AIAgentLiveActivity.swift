import Foundation
import Combine

/// Watches ClaudeAgentMonitor for status transitions and pushes peek activities
/// into the LiveActivityQueue (Warp-style notifications).
@MainActor
final class AIAgentLiveActivityProvider: LiveActivityProviding {
    var onActivity: ((LiveActivity) -> Void)?

    private weak var _monitor: ClaudeAgentMonitor?
    private var previousStatuses: [String: AgentStatus] = [:]
    private var cancellable: AnyCancellable?
    private let queue: LiveActivityQueue

    var monitor: ClaudeAgentMonitor? {
        get { _monitor }
        set {
            _monitor = newValue
            if isStarted { setupObserver() }
        }
    }

    private var isStarted = false

    init(activityQueue: LiveActivityQueue) {
        queue = activityQueue
    }

    func start() {
        isStarted = true
        if _monitor != nil { setupObserver() }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
        isStarted = false
    }

    private func setupObserver() {
        cancellable?.cancel()
        cancellable = _monitor?.$sessions
            .receive(on: RunLoop.main)
            .sink { [weak self] sessions in
                self?.handleSessionsUpdate(sessions)
            }
    }

    private func handleSessionsUpdate(_ sessions: [AgentSession]) {
        for session in sessions {
            let prev = previousStatuses[session.id]
            let curr = session.status

            if prev != curr {
                notifyTransition(session: session, from: prev, to: curr)
            }
        }
        // Update tracking
        previousStatuses = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, $0.status) })
    }

    private func notifyTransition(session: AgentSession, from: AgentStatus?, to: AgentStatus) {
        let activity: LiveActivity
        switch to {
        case .done:
            activity = LiveActivity(
                icon: "checkmark.circle.fill",
                title: "Claude finished",
                subtitle: session.project,
                color: .green,
                duration: 5,
                priority: 10
            )
        case .waiting:
            activity = LiveActivity(
                icon: "circle.dashed",
                title: "Claude needs input",
                subtitle: session.project,
                color: .yellow,
                duration: 0,  // stays until dismissed or user responds
                priority: 20
            )
        case .running where from == .done || from == nil:
            activity = LiveActivity(
                icon: "brain.head.profile",
                title: "Claude started",
                subtitle: session.project,
                color: .blue,
                duration: 3,
                priority: 5
            )
        default:
            return
        }

        queue.enqueue(activity)
    }
}
