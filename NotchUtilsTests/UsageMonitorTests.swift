import XCTest
@testable import NotchUtils

@MainActor
final class UsageMonitorTests: XCTestCase {

    var sut: UsageMonitor!

    override func setUp() {
        sut = UsageMonitor()
    }

    private func entry(input: Int, output: Int, cacheRead: Int = 0, cacheWrite: Int = 0,
                       secondsAgo: TimeInterval) -> SessionLogEntry {
        SessionLogEntry(
            sessionID: UUID().uuidString,
            projectPath: "proj",
            model: nil,
            usage: UsagePayload(
                inputTokens: input, outputTokens: output,
                cacheReadInputTokens: cacheRead, cacheCreationInputTokens: cacheWrite
            ),
            timestamp: Date().addingTimeInterval(-secondsAgo)
        )
    }

    // MARK: - Empty / zero state

    func testEmptyEntriesProduceZeroSummary() {
        sut.update(with: [])
        XCTAssertEqual(sut.summary.session.totalTokens, 0)
        XCTAssertEqual(sut.summary.weekly.totalTokens, 0)
    }

    // MARK: - 5-hour session window

    func testRecentEntryCountedInSessionWindow() {
        sut.update(with: [entry(input: 100, output: 50, secondsAgo: 3600)])
        XCTAssertEqual(sut.summary.session.inputTokens, 100)
        XCTAssertEqual(sut.summary.session.outputTokens, 50)
        XCTAssertEqual(sut.summary.session.totalTokens, 150)
    }

    func testEntryOlderThan5HoursExcludedFromSession() {
        sut.update(with: [entry(input: 999, output: 999, secondsAgo: 6 * 3600)])
        XCTAssertEqual(sut.summary.session.totalTokens, 0)
    }

    func testMultipleEntriesAccumulateInSession() {
        sut.update(with: [
            entry(input: 100, output: 50,  secondsAgo: 1000),
            entry(input: 200, output: 75,  secondsAgo: 2000),
        ])
        XCTAssertEqual(sut.summary.session.inputTokens, 300)
        XCTAssertEqual(sut.summary.session.outputTokens, 125)
    }

    // MARK: - Cache tokens

    func testCacheTokensAccumulatedCorrectly() {
        sut.update(with: [entry(input: 0, output: 0, cacheRead: 500, cacheWrite: 250, secondsAgo: 60)])
        XCTAssertEqual(sut.summary.session.cacheReadTokens, 500)
        XCTAssertEqual(sut.summary.session.cacheWriteTokens, 250)
    }

    // MARK: - Entries without usage are ignored

    func testEntryWithNilUsageIsIgnored() {
        let noUsage = SessionLogEntry(
            sessionID: "s1", projectPath: "p", model: nil, usage: nil,
            timestamp: Date().addingTimeInterval(-60)
        )
        sut.update(with: [noUsage])
        XCTAssertEqual(sut.summary.session.totalTokens, 0)
    }

    // MARK: - Estimated cost

    func testEstimatedCostCalculation() {
        var window = UsageWindow()
        window.inputTokens  = 1_000_000   // $3.00
        window.outputTokens = 1_000_000   // $15.00
        XCTAssertEqual(window.estimatedCost, 18.0, accuracy: 0.001)
    }

    func testZeroCostForEmptyWindow() {
        XCTAssertEqual(UsageWindow().estimatedCost, 0.0, accuracy: 0.001)
    }
}
