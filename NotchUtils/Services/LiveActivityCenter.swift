import Foundation
import Combine
import SwiftUI

/// Owns all Phase-3 live-activity data sources and their providers.
/// Decoupled from NotchModule (these features have no expanded tab).
/// Injected into the SwiftUI environment so collapsed accessories can read live state.
@MainActor
final class LiveActivityCenter: ObservableObject {

    // MARK: - Data sources (populated per-feature as they're added)

    let downloads: DownloadsWatcher
    let battery: BatteryMonitor
    let timers: TimerStore
    let bluetooth: BluetoothMonitor
    let media: MediaMonitor
    let weather: WeatherMonitor

    // MARK: - Providers

    private let downloadsProvider: DownloadsLiveActivityProvider
    private let batteryProvider: BatteryLiveActivityProvider
    private let timersProvider: TimersLiveActivityProvider
    private let bluetoothProvider: BluetoothLiveActivityProvider
    private let mediaProvider: MediaLiveActivityProvider
    private let weatherProvider: WeatherLiveActivityProvider

    private var allProviders: [any LiveActivityProviding] {
        [downloadsProvider, batteryProvider, timersProvider,
         bluetoothProvider, mediaProvider, weatherProvider]
    }

    // MARK: - Init

    init(queue: LiveActivityQueue) {
        downloads = DownloadsWatcher()
        battery   = BatteryMonitor()
        timers    = TimerStore()
        bluetooth = BluetoothMonitor()
        media     = MediaMonitor()
        weather   = WeatherMonitor()

        downloadsProvider = DownloadsLiveActivityProvider(watcher: downloads, queue: queue)
        batteryProvider   = BatteryLiveActivityProvider(monitor: battery, queue: queue)
        timersProvider    = TimersLiveActivityProvider(store: timers, queue: queue)
        bluetoothProvider = BluetoothLiveActivityProvider(monitor: bluetooth, queue: queue)
        mediaProvider     = MediaLiveActivityProvider(monitor: media, queue: queue)
        weatherProvider   = WeatherLiveActivityProvider(monitor: weather, queue: queue)
    }

    // MARK: - Lifecycle

    func start() {
        let mediaEnabled     = UserDefaults.standard.object(forKey: "liveactivity.media")     as? Bool ?? true
        let batteryEnabled   = UserDefaults.standard.object(forKey: "liveactivity.battery")   as? Bool ?? true
        let downloadsEnabled = UserDefaults.standard.object(forKey: "liveactivity.downloads") as? Bool ?? true
        let timersEnabled    = UserDefaults.standard.object(forKey: "liveactivity.timers")    as? Bool ?? true
        let bluetoothEnabled = UserDefaults.standard.object(forKey: "liveactivity.bluetooth") as? Bool ?? true
        let weatherEnabled   = UserDefaults.standard.object(forKey: "liveactivity.weather")   as? Bool ?? true

        if mediaEnabled     { media.start();     mediaProvider.start() }
        if batteryEnabled   { battery.start();   batteryProvider.start() }
        if downloadsEnabled { downloads.start(); downloadsProvider.start() }
        if timersEnabled    { timers.start();    timersProvider.start() }
        if bluetoothEnabled { bluetooth.start(); bluetoothProvider.start() }
        if weatherEnabled   { weather.start();   weatherProvider.start() }
    }

    func stop() {
        for provider in allProviders { provider.stop() }
        downloads.stop()
        battery.stop()
        timers.stop()
        bluetooth.stop()
        media.stop()
        weather.stop()
    }
}
