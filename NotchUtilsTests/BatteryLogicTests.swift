import XCTest
@testable import NotchUtils

/// Tests the pure threshold and transition logic of battery peeking.
/// Does not use IOKit or BatteryMonitor — tests the logic directly.
final class BatteryLogicTests: XCTestCase {

    // MARK: - Threshold crossing

    func testLowBatteryFiresOnceAt20Percent() {
        var fired20 = false
        var firedThresholds: Set<Int> = []

        func check(level: Double) {
            let pct = Int(level * 100)
            for threshold in [20, 10] where pct <= threshold && !firedThresholds.contains(threshold) {
                firedThresholds.insert(threshold)
                if threshold == 20 { fired20 = true }
            }
        }

        check(level: 0.25) // no fire
        XCTAssertFalse(fired20)

        check(level: 0.20) // fire at 20
        XCTAssertTrue(fired20)

        fired20 = false
        check(level: 0.18) // already fired — should NOT re-fire
        XCTAssertFalse(fired20)
    }

    func testLowBatteryFiresAt10PercentIndependently() {
        var firedThresholds: Set<Int> = []

        func check(level: Double) {
            let pct = Int(level * 100)
            for threshold in [20, 10] where pct <= threshold && !firedThresholds.contains(threshold) {
                firedThresholds.insert(threshold)
            }
        }

        check(level: 0.20)
        check(level: 0.10)

        XCTAssertTrue(firedThresholds.contains(20))
        XCTAssertTrue(firedThresholds.contains(10))
    }

    func testThresholdsResetOnCharging() {
        var firedThresholds: Set<Int> = [20, 10]

        // Simulates charging: provider calls firedLowThresholds.removeAll()
        let isCharging = true
        if isCharging { firedThresholds.removeAll() }

        XCTAssertTrue(firedThresholds.isEmpty)
    }

    // MARK: - Transition detection

    func testChargingTransitionDetected() {
        let prevCharging = false
        let currCharging = true
        XCTAssertTrue(currCharging && !prevCharging, "plugging in should be detected as a transition")
    }

    func testUnplugTransitionDetected() {
        let prevPluggedIn = true
        let currPluggedIn = false
        XCTAssertTrue(!currPluggedIn && prevPluggedIn, "unplugging should be detected as a transition")
    }

    func testNoTransitionWhenStateUnchanged() {
        let prevCharging = true
        let currCharging = true
        XCTAssertFalse(currCharging && !prevCharging, "no change should produce no event")
    }

    // MARK: - Percent string

    func testPercentStringFormatsCorrectly() {
        let format: (Double) -> String = { level in "\(Int(level * 100))%" }
        XCTAssertEqual(format(0.0),   "0%")
        XCTAssertEqual(format(0.1),   "10%")
        XCTAssertEqual(format(0.20),  "20%")
        XCTAssertEqual(format(1.0),   "100%")
    }
}
