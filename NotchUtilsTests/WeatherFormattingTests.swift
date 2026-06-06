import XCTest
@testable import NotchUtils

final class WeatherFormattingTests: XCTestCase {

    // MARK: - Temperature string

    func testCelsiusFormatsWithDegreeSymbol() {
        let w = CurrentWeather(temperatureC: 22, weatherCode: 0, isDay: true)
        let str = w.temperatureString
        XCTAssertTrue(str.contains("°"))
    }

    func testCelsiusRoundsToInteger() {
        let w = CurrentWeather(temperatureC: 22.7, weatherCode: 0, isDay: true)
        // Should be 23 (or 22) but definitely an integer
        XCTAssertFalse(w.temperatureString.contains("."))
    }

    func testFahrenheitConversion() {
        let w = CurrentWeather(temperatureC: 0, weatherCode: 0, isDay: true)
        XCTAssertEqual(w.temperatureF, 32.0, accuracy: 0.01)
    }

    func testBoilingPointConversion() {
        let w = CurrentWeather(temperatureC: 100, weatherCode: 0, isDay: true)
        XCTAssertEqual(w.temperatureF, 212.0, accuracy: 0.01)
    }

    // MARK: - WMO symbol mapping

    func testClearSkyDaytimeMapsToSun() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 0, isDay: true),  "sun.max.fill")
        XCTAssertEqual(WeatherMonitor.symbol(for: 0, isDay: false), "moon.stars.fill")
    }

    func testOvercastMapsToCloud() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 3, isDay: true),  "cloud.fill")
        XCTAssertEqual(WeatherMonitor.symbol(for: 3, isDay: false), "cloud.fill")
    }

    func testRainMapsToRainCloud() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 61, isDay: true), "cloud.rain.fill")
        XCTAssertEqual(WeatherMonitor.symbol(for: 63, isDay: true), "cloud.rain.fill")
    }

    func testSnowMapsToSnowCloud() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 71, isDay: true), "cloud.snow.fill")
    }

    func testThunderstormMapsToThunder() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 95, isDay: true), "cloud.bolt.rain.fill")
    }

    func testUnknownCodeFallsBackToCloud() {
        XCTAssertEqual(WeatherMonitor.symbol(for: 999, isDay: true), "cloud.fill")
    }

    // MARK: - WMO description

    func testClearSkyDescription() {
        XCTAssertEqual(WeatherMonitor.description(for: 0), "Clear sky")
    }

    func testOvercastDescription() {
        XCTAssertEqual(WeatherMonitor.description(for: 3), "Overcast")
    }

    func testRainDescription() {
        XCTAssertEqual(WeatherMonitor.description(for: 61), "Rain")
        XCTAssertEqual(WeatherMonitor.description(for: 65), "Rain")
    }

    func testUnknownCodeDescription() {
        XCTAssertEqual(WeatherMonitor.description(for: 999), "Cloudy")
    }
}
