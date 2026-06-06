import AppKit
import CoreLocation
import Combine

/// Current weather conditions decoded from the Open-Meteo free API.
struct CurrentWeather: Equatable {
    let temperatureC: Double
    let weatherCode: Int      // WMO code
    let isDay: Bool

    var temperatureF: Double { temperatureC * 9 / 5 + 32 }

    /// Temperature string respecting system locale units.
    var temperatureString: String {
        let usesMetric = Locale.current.measurementSystem == .metric
        let val = usesMetric ? temperatureC : temperatureF
        let unit = usesMetric ? "°C" : "°F"
        return "\(Int(val.rounded()))\(unit)"
    }

    /// SF Symbol for the WMO weather code.
    var symbolName: String { WeatherMonitor.symbol(for: weatherCode, isDay: isDay) }

    /// Short description string.
    var description: String { WeatherMonitor.description(for: weatherCode) }
}

/// Fetches weather from Open-Meteo using CoreLocation for coordinates.
/// Updates every 30 minutes. Needs NSLocationWhenInUseUsageDescription in Info.plist.
@MainActor
final class WeatherMonitor: NSObject, ObservableObject, CLLocationManagerDelegate {

    @Published private(set) var current: CurrentWeather?
    @Published private(set) var locationAuthorized: Bool = false

    private var locationManager: CLLocationManager?
    private var refreshTimer: Timer?
    private var lastCoords: CLLocationCoordinate2D?

    // MARK: - Lifecycle

    func start() {
        let lm = CLLocationManager()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager = lm

        switch lm.authorizationStatus {
        case .authorizedAlways, .authorized:
            locationAuthorized = true
            lm.requestLocation()
            scheduleRefresh()
        case .notDetermined:
            lm.requestWhenInUseAuthorization()
        default:
            break
        }
    }

    func stop() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        locationManager?.stopUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self else { return }
            locationAuthorized = (status == .authorizedAlways || status == .authorized)
            if locationAuthorized {
                self.locationManager?.requestLocation()
                self.scheduleRefresh()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let coords = locations.last?.coordinate else { return }
        Task { @MainActor [weak self] in
            self?.lastCoords = coords
            await self?.fetchWeather(lat: coords.latitude, lon: coords.longitude)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didFailWithError error: Error) {}

    // MARK: - Fetching

    private func scheduleRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                if let c = self?.lastCoords {
                    await self?.fetchWeather(lat: c.latitude, lon: c.longitude)
                }
            }
        }
    }

    private func fetchWeather(lat: Double, lon: Double) async {
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code,is_day"
        guard let url = URL(string: urlStr),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let curr = json["current"] as? [String: Any]
        else { return }

        let temp = curr["temperature_2m"] as? Double ?? 0
        let code = curr["weather_code"] as? Int ?? 0
        let day  = (curr["is_day"] as? Int ?? 1) == 1
        current = CurrentWeather(temperatureC: temp, weatherCode: code, isDay: day)
    }

    // MARK: - WMO lookup tables

    nonisolated static func symbol(for code: Int, isDay: Bool) -> String {
        switch code {
        case 0:        return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2:     return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3:        return "cloud.fill"
        case 45, 48:   return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67: return "cloud.rain.fill"
        case 71, 73, 75, 77:     return "cloud.snow.fill"
        case 80, 81, 82:         return "cloud.heavyrain.fill"
        case 85, 86:             return "cloud.snow.fill"
        case 95:                 return "cloud.bolt.rain.fill"
        case 96, 99:             return "cloud.bolt.fill"
        default:                 return "cloud.fill"
        }
    }

    nonisolated static func description(for code: Int) -> String {
        switch code {
        case 0:         return "Clear sky"
        case 1:         return "Mostly clear"
        case 2:         return "Partly cloudy"
        case 3:         return "Overcast"
        case 45, 48:    return "Foggy"
        case 51...57:   return "Drizzle"
        case 61...67:   return "Rain"
        case 71...77:   return "Snow"
        case 80...82:   return "Heavy rain"
        case 85, 86:    return "Snow showers"
        case 95:        return "Thunderstorm"
        case 96, 99:    return "Thunderstorm"
        default:        return "Cloudy"
        }
    }
}
