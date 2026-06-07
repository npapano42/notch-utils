import Foundation
import SwiftUI
import Combine

/// Peeks for charging transitions and low-battery thresholds.
@MainActor
final class BatteryLiveActivityProvider: LiveActivityProviding {

    private let monitor: BatteryMonitor
    private let queue: LiveActivityQueue
    private var cancellables = Set<AnyCancellable>()

    // State tracking for de-dupe
    private var prevIsCharging: Bool?
    private var prevIsPluggedIn: Bool?
    private var prevIsFullyCharged: Bool?
    private var firedLowThresholds: Set<Int> = []   // e.g. 20, 10

    init(monitor: BatteryMonitor, queue: LiveActivityQueue) {
        self.monitor = monitor
        self.queue = queue
    }

    func start() {
        monitor.$isCharging
            .combineLatest(monitor.$isPluggedIn, monitor.$isFullyCharged, monitor.$level)
            .receive(on: RunLoop.main)
            .sink { [weak self] charging, plugged, full, level in
                self?.handleUpdate(charging: charging, pluggedIn: plugged,
                                   fullyCharged: full, level: level)
            }
            .store(in: &cancellables)
    }

    func stop() {
        cancellables.removeAll()
    }

    // MARK: - Private

    private func handleUpdate(charging: Bool, pluggedIn: Bool, fullyCharged: Bool, level: Double) {
        defer {
            prevIsCharging     = charging
            prevIsPluggedIn    = pluggedIn
            prevIsFullyCharged = fullyCharged
        }

        // Skip the very first observation (startup state, not a real transition)
        guard prevIsCharging != nil else { return }

        // Plugged in → charging started
        if charging && prevIsCharging == false {
            enqueue(icon: "bolt.fill", title: "Charging", subtitle: percentString(level), color: .yellow, duration: 3, priority: 12)
            return
        }

        // Unplugged
        if !pluggedIn && prevIsPluggedIn == true {
            enqueue(icon: "battery.100percent", title: "On battery", subtitle: percentString(level), color: .white, duration: 3, priority: 10)
            return
        }

        // Fully charged
        if fullyCharged && prevIsFullyCharged == false {
            enqueue(icon: "bolt.circle.fill", title: "Fully charged", color: .green, duration: 4, priority: 12)
            return
        }

        // Low battery thresholds — fire once per threshold per discharge cycle
        // Reset when charging starts
        if charging {
            firedLowThresholds.removeAll()
            return
        }
        let pct = Int(level * 100)
        for threshold in [20, 10] where pct <= threshold && !firedLowThresholds.contains(threshold) {
            firedLowThresholds.insert(threshold)
            let urgent = threshold == 10
            enqueue(icon: urgent ? "battery.0percent" : "battery.25percent",
                    title: "Battery low",
                    subtitle: percentString(level),
                    color: urgent ? .red : .orange,
                    duration: urgent ? 0 : 5,
                    priority: urgent ? 25 : 15)
            break  // only one threshold at a time
        }
    }

    private func enqueue(icon: String, title: String, subtitle: String? = nil,
                         color: Color, duration: TimeInterval, priority: Int) {
        queue.enqueue(LiveActivity(icon: icon, title: title, subtitle: subtitle,
                                   color: color, duration: duration, priority: priority))
    }

    private func percentString(_ level: Double) -> String {
        "\(Int(level * 100))%"
    }
}
