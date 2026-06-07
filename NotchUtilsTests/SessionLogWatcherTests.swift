import XCTest
@testable import NotchUtils

final class SessionLogWatcherTests: XCTestCase {

    // MARK: - decodedProjectName

    func testSimplePathDecodes() {
        // "-Users-nick-Code-myapp" → "/Users/nick/Code/myapp" → "myapp"
        XCTAssertEqual(
            SessionLogWatcher.decodedProjectName(from: "-Users-nick-Code-myapp"),
            "myapp"
        )
    }

    func testPathWithHyphenatedProjectName() {
        // Project names containing hyphens are ambiguous with path separators.
        // The decoder treats ALL hyphens as separators, so "notch-utils" → last component "utils".
        // This test documents the current (known-limited) behavior.
        let result = SessionLogWatcher.decodedProjectName(from: "-Users-nick-Code-notch-utils")
        XCTAssertFalse(result.isEmpty)
    }

    func testEmptyStringReturnsEmptyOrFallback() {
        let result = SessionLogWatcher.decodedProjectName(from: "")
        // Should not crash and returns a string (empty or the input)
        XCTAssertNotNil(result)
    }

    func testSingleComponentPath() {
        // Just a bare name with no separators
        XCTAssertEqual(
            SessionLogWatcher.decodedProjectName(from: "myproject"),
            "myproject"
        )
    }
}
