import Foundation
import Combine

/// An in-progress countdown timer.
struct ActiveTimer: Identifiable, Codable {
    let id: UUID
    let label: String            // e.g. "25 min", or a custom name
    let totalSeconds: Int
    var endDate: Date            // when it fires

    var remainingSeconds: Int {
        max(0, Int(endDate.timeIntervalSinceNow))
    }

    var isExpired: Bool { remainingSeconds == 0 }
}

/// Manages a list of countdown timers, persisted via AppSupport so they survive relaunch.
@MainActor
final class TimerStore: ObservableObject {

    @Published private(set) var timers: [ActiveTimer] = []

    private var tickTimer: Timer?
    private var persistURL: URL {
        AppSupport.subdirectory("Timers").appendingPathComponent("active-timers.json")
    }

    // MARK: - Lifecycle

    func start() {
        load()
        // Remove any already-expired timers from a previous session before starting
        timers.removeAll { $0.isExpired }
        startTicking()
    }

    func stop() {
        tickTimer?.invalidate()
        tickTimer = nil
    }

    // MARK: - Public API

    /// Add a new countdown.
    func addTimer(label: String, seconds: Int) {
        let t = ActiveTimer(id: UUID(), label: label, totalSeconds: seconds,
                            endDate: Date().addingTimeInterval(TimeInterval(seconds)))
        timers.append(t)
        persist()
    }

    /// Cancel and remove a timer.
    func cancelTimer(id: UUID) {
        timers.removeAll { $0.id == id }
        persist()
    }

    // MARK: - Ticking

    private func startTicking() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
    }

    private func tick() {
        // Trigger objectWillChange so CollapsedAccessory re-renders the countdown.
        // Expired timers are cleaned up by the provider after the peek fires.
        objectWillChange.send()
    }

    /// Called by the provider after firing the "done" peek for a timer.
    func markFired(id: UUID) {
        timers.removeAll { $0.id == id }
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        guard let data = try? JSONEncoder().encode(timers) else { return }
        try? data.write(to: persistURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: persistURL),
              let saved = try? JSONDecoder().decode([ActiveTimer].self, from: data)
        else { return }
        timers = saved
    }
}
