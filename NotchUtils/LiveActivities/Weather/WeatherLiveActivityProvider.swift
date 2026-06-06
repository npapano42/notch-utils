import Foundation
import Combine

/// Fires a low-priority periodic peek with current conditions (morning refresh).
@MainActor
final class WeatherLiveActivityProvider: LiveActivityProviding {

    private let monitor: WeatherMonitor
    private let queue: LiveActivityQueue
    private var cancellable: AnyCancellable?
    private var lastFiredDate: Date?

    init(monitor: WeatherMonitor, queue: LiveActivityQueue) {
        self.monitor = monitor
        self.queue = queue
    }

    func start() {
        cancellable = monitor.$current
            .compactMap { $0 }
            .receive(on: RunLoop.main)
            .sink { [weak self] weather in self?.handleUpdate(weather) }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    // MARK: - Private

    private func handleUpdate(_ weather: CurrentWeather) {
        // Only surface the weather peek once per 30 minutes — it's ambient, not urgent
        if let last = lastFiredDate, Date().timeIntervalSince(last) < 30 * 60 { return }
        lastFiredDate = Date()

        queue.enqueue(LiveActivity(
            icon: weather.symbolName,
            title: weather.temperatureString,
            subtitle: weather.description,
            color: .cyan,
            duration: 5,
            priority: 3    // lowest priority — informational only
        ))
    }
}
