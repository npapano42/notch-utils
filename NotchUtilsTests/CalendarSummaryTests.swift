import XCTest
@testable import NotchUtils

final class CalendarSummaryTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func event(title: String = "Standup",
                       startsInSeconds: TimeInterval,
                       isAllDay: Bool = false) -> CalendarEventSummary {
        CalendarEventSummary(
            title: title,
            startDate: now.addingTimeInterval(startsInSeconds),
            endDate: now.addingTimeInterval(startsInSeconds + 3600),
            isAllDay: isAllDay
        )
    }

    // MARK: - shouldAlert

    func testAlertFiresWhenEventStartsIn3Min() {
        let e = event(startsInSeconds: 3 * 60)
        XCTAssertTrue(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertFiresWhenEventStartsNow() {
        let e = event(startsInSeconds: 0)
        XCTAssertTrue(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertDoesNotFireWhenEventStartsIn10Min() {
        let e = event(startsInSeconds: 10 * 60)
        XCTAssertFalse(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertDoesNotFireForPastEvent() {
        let e = event(startsInSeconds: -60)
        XCTAssertFalse(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertDoesNotFireForAllDayEvent() {
        let e = event(startsInSeconds: 2 * 60, isAllDay: true)
        XCTAssertFalse(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertFiresAtExactly5MinBoundary() {
        let e = event(startsInSeconds: 5 * 60)
        XCTAssertTrue(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    func testAlertDoesNotFireJustOver5Min() {
        let e = event(startsInSeconds: 5 * 60 + 1)
        XCTAssertFalse(CalendarEventSummary.shouldAlert(event: e, now: now))
    }

    // MARK: - minutesUntil

    func testMinutesUntilReturnsCorrectValue() {
        let e = event(startsInSeconds: 3 * 60)
        XCTAssertEqual(CalendarEventSummary.minutesUntil(event: e, now: now), 3)
    }

    func testMinutesUntilMinimumIsOne() {
        let e = event(startsInSeconds: 10) // 10 seconds → floors to 0 → clamps to 1
        XCTAssertEqual(CalendarEventSummary.minutesUntil(event: e, now: now), 1)
    }

    // MARK: - summary string

    func testSummaryIncludesTitleAndTime() {
        let e = CalendarEventSummary(
            title: "Design Review",
            startDate: now,
            endDate: now.addingTimeInterval(3600)
        )
        XCTAssertTrue(e.summary.contains("Design Review"))
        XCTAssertFalse(e.summary.isEmpty)
    }

    func testAllDayEventTimeLabelIsAllDay() {
        let e = event(startsInSeconds: 0, isAllDay: true)
        XCTAssertEqual(e.timeLabel, "All Day")
    }
}
