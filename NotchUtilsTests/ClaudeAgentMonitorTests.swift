import XCTest
@testable import NotchUtils

@MainActor
final class ClaudeAgentMonitorTests: XCTestCase {

    var sut: ClaudeAgentMonitor!
    // Use a recent time so done-sessions are not trimmed by the 24h cutoff.
    let t0 = Date().addingTimeInterval(-3600) // 1 hour ago

    override func setUp() {
        sut = ClaudeAgentMonitor()
    }

    // MARK: - Session creation from hook events

    func testSessionStartCreatesRunningSession() {
        let event = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/code/myapp", timestamp: t0)
        sut.applyHookEvent(event)

        XCTAssertEqual(sut.sessions.count, 1)
        XCTAssertEqual(sut.sessions[0].id, "s1")
        XCTAssertEqual(sut.sessions[0].status, .running)
        XCTAssertEqual(sut.sessions[0].project, "myapp")
    }

    func testStopEventCreatesDoneSession() {
        let event = HookEvent(sessionID: "s1", event: .stop, cwd: "/code/myapp", timestamp: t0)
        sut.applyHookEvent(event)

        XCTAssertEqual(sut.sessions[0].status, .done)
    }

    func testNotificationEventCreatesWaitingSession() {
        let event = HookEvent(sessionID: "s1", event: .notification, cwd: "/code/myapp", timestamp: t0)
        sut.applyHookEvent(event)

        XCTAssertEqual(sut.sessions[0].status, .waiting)
    }

    // MARK: - Session updates (no duplicates)

    func testSubsequentEventsUpdateExistingSession() {
        let start = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/code/myapp", timestamp: t0)
        let stop  = HookEvent(sessionID: "s1", event: .stop,         cwd: "/code/myapp", timestamp: t0.addingTimeInterval(60))
        sut.applyHookEvent(start)
        sut.applyHookEvent(stop)

        XCTAssertEqual(sut.sessions.count, 1)
        XCTAssertEqual(sut.sessions[0].status, .done)
    }

    func testModelUpdatedFromHookEvent() {
        let start  = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/code/p", timestamp: t0, model: nil)
        let update = HookEvent(sessionID: "s1", event: .stop,         cwd: "/code/p", timestamp: t0.addingTimeInterval(1), model: "claude-sonnet-4-6")
        sut.applyHookEvent(start)
        sut.applyHookEvent(update)

        XCTAssertEqual(sut.sessions[0].model, "claude-sonnet-4-6")
    }

    // MARK: - Sorting

    func testSessionsSortedByMostRecentActivityFirst() {
        let e1 = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/p", timestamp: t0)
        let e2 = HookEvent(sessionID: "s2", event: .sessionStart, cwd: "/p", timestamp: t0.addingTimeInterval(10))
        sut.applyHookEvent(e1)
        sut.applyHookEvent(e2)

        XCTAssertEqual(sut.sessions[0].id, "s2")
        XCTAssertEqual(sut.sessions[1].id, "s1")
    }

    // MARK: - Project name derived from cwd

    func testProjectNameIsLastPathComponent() {
        let event = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/Users/nick/Code/awesome-app", timestamp: t0)
        sut.applyHookEvent(event)

        XCTAssertEqual(sut.sessions[0].project, "awesome-app")
    }
}
