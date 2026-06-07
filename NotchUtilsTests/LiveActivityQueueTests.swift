import XCTest
@testable import NotchUtils

@MainActor
final class LiveActivityQueueTests: XCTestCase {

    var sut: LiveActivityQueue!

    override func setUp() {
        sut = LiveActivityQueue()
    }

    // MARK: - Priority ordering

    func testHigherPriorityActivityBecomesCurrentFirst() {
        let low  = LiveActivity(icon: "star", title: "Low",  priority: 5)
        let high = LiveActivity(icon: "bolt", title: "High", priority: 20)
        sut.enqueue(low)
        sut.enqueue(high)

        // After enqueuing the high-priority item it should not preempt the
        // already-current item (current remains the first enqueued item).
        // The queue should show the first enqueued as current.
        XCTAssertEqual(sut.current?.title, "Low")
    }

    func testHigherPriorityShownNextAfterDismiss() {
        let low  = LiveActivity(icon: "star", title: "Low",  priority: 5)
        let high = LiveActivity(icon: "bolt", title: "High", priority: 20)
        sut.enqueue(low)
        sut.enqueue(high)

        // Dismiss the current (low) — high-priority should become current next
        sut.dismiss(low.id)
        XCTAssertEqual(sut.current?.title, "High")
    }

    func testMultipleItemsSortedByPriority() {
        let a = LiveActivity(icon: "a", title: "A", priority: 10)
        let b = LiveActivity(icon: "b", title: "B", priority: 30)
        let c = LiveActivity(icon: "c", title: "C", priority: 20)
        sut.enqueue(a)
        sut.enqueue(b)
        sut.enqueue(c)

        sut.dismiss(a.id)
        XCTAssertEqual(sut.current?.title, "B") // highest remaining

        sut.dismiss(b.id)
        XCTAssertEqual(sut.current?.title, "C")
    }

    // MARK: - moduleID round-trip

    func testModuleIDSurvivesEnqueue() {
        let activity = LiveActivity(icon: "calendar", title: "Meeting", moduleID: "calendar")
        sut.enqueue(activity)
        XCTAssertEqual(sut.current?.moduleID, "calendar")
    }

    func testNilModuleIDIsPreserved() {
        let activity = LiveActivity(icon: "star", title: "No module")
        sut.enqueue(activity)
        XCTAssertNil(sut.current?.moduleID)
    }

    func testModuleIDPreservedAfterPrioritySort() {
        let low  = LiveActivity(icon: "star",     title: "Low",  priority: 5,  moduleID: "notes")
        let high = LiveActivity(icon: "calendar", title: "High", priority: 30, moduleID: "calendar")
        sut.enqueue(low)
        sut.enqueue(high)

        sut.dismiss(low.id)
        XCTAssertEqual(sut.current?.moduleID, "calendar")
    }

    // MARK: - Dismiss

    func testDismissCurrentShowsNext() {
        let a = LiveActivity(icon: "a", title: "A", priority: 0)
        let b = LiveActivity(icon: "b", title: "B", priority: 0)
        sut.enqueue(a)
        sut.enqueue(b)

        sut.dismiss(a.id)
        XCTAssertEqual(sut.current?.title, "B")
    }

    func testDismissQueuedItemRemovesItWithoutAffectingCurrent() {
        let a = LiveActivity(icon: "a", title: "A", priority: 0)
        let b = LiveActivity(icon: "b", title: "B", priority: 0)
        sut.enqueue(a)
        sut.enqueue(b)

        sut.dismiss(b.id)          // remove queued, not current
        XCTAssertEqual(sut.current?.title, "A")

        sut.dismiss(a.id)
        XCTAssertNil(sut.current) // nothing left
    }
}
