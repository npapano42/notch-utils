import Foundation
import Combine

/// Watches CalendarStore for events starting within 5 minutes and pushes peek
/// activities into the LiveActivityQueue. Fires once per event ID to avoid repeats.
@MainActor
final class CalendarLiveActivityProvider: LiveActivityProviding {

    var store: CalendarStore?

    private var cancellable: AnyCancellable?
    private var timer: Timer?
    private var alertedEventIDs: Set<String> = []
    private let queue: LiveActivityQueue

    init(activityQueue: LiveActivityQueue) {
        queue = activityQueue
    }

    func start() {
        guard let store else { return }

        // Re-check whenever events change
        cancellable = store.$events
            .receive(on: RunLoop.main)
            .sink { [weak self] events in self?.checkUpcoming(events) }

        // Also re-check every 60 s (events don't change, but time does)
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkUpcoming(self?.store?.events ?? [])
            }
        }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Private

    private func checkUpcoming(_ events: [CalendarEventSummary]) {
        let now = Date()
        for event in events {
            guard !alertedEventIDs.contains(event.id),
                  CalendarEventSummary.shouldAlert(event: event, now: now) else { continue }
            alertedEventIDs.insert(event.id)
            let mins = CalendarEventSummary.minutesUntil(event: event, now: now)
            let title = "Meeting in \(mins) min"
            queue.enqueue(LiveActivity(
                icon: "calendar",
                title: title,
                subtitle: event.title,
                color: .orange,
                duration: 0,
                priority: 30,
                moduleID: CalendarModule.moduleID
            ))
        }
    }
}
