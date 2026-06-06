import XCTest
@testable import NotchUtils

@MainActor
final class TimerStoreTests: XCTestCase {

    private var tempDir: URL!
    private var storeURL: URL!

    override func setUp() {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        storeURL = tempDir.appendingPathComponent("timers.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
    }

    // MARK: - ActiveTimer model

    func testRemainingSecondsIsNonNegative() {
        let past = ActiveTimer(id: UUID(), label: "Test",
                               totalSeconds: 60,
                               endDate: Date().addingTimeInterval(-10))
        XCTAssertEqual(past.remainingSeconds, 0)
    }

    func testIsExpiredWhenEndDatePassed() {
        let past = ActiveTimer(id: UUID(), label: "Test",
                               totalSeconds: 60,
                               endDate: Date().addingTimeInterval(-1))
        XCTAssertTrue(past.isExpired)
    }

    func testIsNotExpiredWhenEndDateFuture() {
        let future = ActiveTimer(id: UUID(), label: "Test",
                                 totalSeconds: 60,
                                 endDate: Date().addingTimeInterval(60))
        XCTAssertFalse(future.isExpired)
    }

    func testRemainingSecondsApproximate() {
        let seconds = 120
        let timer = ActiveTimer(id: UUID(), label: "Test",
                                totalSeconds: seconds,
                                endDate: Date().addingTimeInterval(TimeInterval(seconds)))
        // Allow ±1s for timing slop
        XCTAssertTrue(abs(timer.remainingSeconds - seconds) <= 1)
    }

    // MARK: - Persistence round-trip (inject URL via NSKeyValueCoding workaround)
    // TimerStore uses AppSupport internally, but ActiveTimer is Codable directly.

    func testCodableRoundTrip() throws {
        let t1 = ActiveTimer(id: UUID(), label: "Focus",
                             totalSeconds: 1500,
                             endDate: Date().addingTimeInterval(1500))
        let t2 = ActiveTimer(id: UUID(), label: "Break",
                             totalSeconds: 300,
                             endDate: Date().addingTimeInterval(300))

        let data = try JSONEncoder().encode([t1, t2])
        let decoded = try JSONDecoder().decode([ActiveTimer].self, from: data)

        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].id, t1.id)
        XCTAssertEqual(decoded[0].label, "Focus")
        XCTAssertEqual(decoded[0].totalSeconds, 1500)
        XCTAssertEqual(decoded[1].id, t2.id)
        XCTAssertEqual(decoded[1].label, "Break")
    }

    func testExpiredTimersHaveZeroRemaining() throws {
        let past = ActiveTimer(id: UUID(), label: "Old",
                               totalSeconds: 60,
                               endDate: Date().addingTimeInterval(-100))
        let data = try JSONEncoder().encode([past])
        let decoded = try JSONDecoder().decode([ActiveTimer].self, from: data)
        XCTAssertEqual(decoded[0].remainingSeconds, 0)
        XCTAssertTrue(decoded[0].isExpired)
    }

    // MARK: - Time formatting (mirrors TimerCollapsedAccessory)

    func testTimeFormatMinutesAndSeconds() {
        let format: (Int) -> String = { s in
            let m = s / 60; let sec = s % 60
            return String(format: "%d:%02d", m, sec)
        }
        XCTAssertEqual(format(0),   "0:00")
        XCTAssertEqual(format(60),  "1:00")
        XCTAssertEqual(format(90),  "1:30")
        XCTAssertEqual(format(3599), "59:59")
    }
}
