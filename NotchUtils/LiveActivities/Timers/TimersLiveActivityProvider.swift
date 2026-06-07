import Foundation
import Combine

/// Fires a sticky peek when a countdown timer completes.
@MainActor
final class TimersLiveActivityProvider: LiveActivityProviding {

    private let store: TimerStore
    private let queue: LiveActivityQueue
    private var cancellable: AnyCancellable?
    private var firedTimers: Set<UUID> = []

    init(store: TimerStore, queue: LiveActivityQueue) {
        self.store = store
        self.queue = queue
    }

    func start() {
        // Observe every tick; check if any timer just expired
        cancellable = store.$timers
            .receive(on: RunLoop.main)
            .sink { [weak self] timers in self?.checkExpired(timers) }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    // MARK: - Private

    private func checkExpired(_ timers: [ActiveTimer]) {
        for timer in timers where timer.isExpired && !firedTimers.contains(timer.id) {
            firedTimers.insert(timer.id)
            queue.enqueue(LiveActivity(
                icon: "timer",
                title: "Timer done",
                subtitle: timer.label,
                color: .cyan,
                duration: 0,     // sticky — user must dismiss
                priority: 18
            ))
            // Remove from store so it doesn't re-fire
            store.markFired(id: timer.id)
        }
    }
}
