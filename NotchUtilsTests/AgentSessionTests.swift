import XCTest
@testable import NotchUtils

final class AgentSessionTests: XCTestCase {

    // MARK: - AgentSession model

    func testTotalTokensIsSumOfInputAndOutput() {
        var session = AgentSession(
            id: "s1", project: "proj", status: .running,
            model: nil, lastActivity: Date()
        )
        session.inputTokens = 300
        session.outputTokens = 100
        XCTAssertEqual(session.totalTokens, 400)
    }

    func testTotalTokensIsZeroByDefault() {
        let session = AgentSession(
            id: "s1", project: "proj", status: .running,
            model: nil, lastActivity: Date()
        )
        XCTAssertEqual(session.totalTokens, 0)
    }

    // MARK: - AgentStatus labels and icons

    func testStatusLabels() {
        XCTAssertEqual(AgentStatus.running.label, "Running")
        XCTAssertEqual(AgentStatus.waiting.label, "Waiting")
        XCTAssertEqual(AgentStatus.done.label,    "Done")
        XCTAssertEqual(AgentStatus.error.label,   "Error")
    }

    func testStatusIcons() {
        XCTAssertEqual(AgentStatus.running.icon, "circle.fill")
        XCTAssertEqual(AgentStatus.waiting.icon, "circle.dashed")
        XCTAssertEqual(AgentStatus.done.icon,    "checkmark.circle.fill")
        XCTAssertEqual(AgentStatus.error.icon,   "exclamationmark.circle.fill")
    }

    // MARK: - HookEvent decoding

    func testHookEventDecodesFromJSON() throws {
        let json = """
        {
          "session_id": "abc-123",
          "event": "stop",
          "cwd": "/Users/nick/Code/my-project",
          "ts": 1700000000.0,
          "model": "claude-sonnet-4-6"
        }
        """
        let event = try JSONDecoder().decode(HookEvent.self, from: Data(json.utf8))
        XCTAssertEqual(event.sessionID, "abc-123")
        XCTAssertEqual(event.event, .stop)
        XCTAssertEqual(event.cwd, "/Users/nick/Code/my-project")
        XCTAssertEqual(event.model, "claude-sonnet-4-6")
        XCTAssertEqual(event.timestamp, Date(timeIntervalSince1970: 1_700_000_000))
    }

    func testHookEventMissingModelIsNil() throws {
        let json = """
        {"session_id":"s","event":"notification","cwd":"/","ts":0}
        """
        let event = try JSONDecoder().decode(HookEvent.self, from: Data(json.utf8))
        XCTAssertNil(event.model)
    }

    func testAllHookEventTypesDecodeCorrectly() throws {
        let cases: [(String, HookEventType)] = [
            ("stop",          .stop),
            ("notification",  .notification),
            ("session_start", .sessionStart),
        ]
        for (raw, expected) in cases {
            let json = "{\"session_id\":\"s\",\"event\":\"\(raw)\",\"cwd\":\"/\",\"ts\":0}"
            let event = try JSONDecoder().decode(HookEvent.self, from: Data(json.utf8))
            XCTAssertEqual(event.event, expected, "Failed for event type '\(raw)'")
        }
    }

    func testHookEventConvenienceInit() {
        let ts = Date(timeIntervalSince1970: 1_000)
        let event = HookEvent(sessionID: "s1", event: .sessionStart, cwd: "/tmp", timestamp: ts, model: "claude-opus-4")
        XCTAssertEqual(event.sessionID, "s1")
        XCTAssertEqual(event.event, .sessionStart)
        XCTAssertEqual(event.cwd, "/tmp")
        XCTAssertEqual(event.timestamp, ts)
        XCTAssertEqual(event.model, "claude-opus-4")
    }
}
