import XCTest
@testable import NotchUtils

@MainActor
final class NotesStoreTests: XCTestCase {

    private var tempDir: URL!
    private var fileURL: URL!

    override func setUp() {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        fileURL = tempDir.appendingPathComponent("scratchpad.txt")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
    }

    // MARK: - Persistence

    func testSaveAndLoadRoundTrip() {
        let store = NotesStore(fileURL: fileURL)
        store.text = "Hello, notch!"
        store.save()

        let store2 = NotesStore(fileURL: fileURL)
        XCTAssertEqual(store2.text, "Hello, notch!")
    }

    func testEmptyFileLoadsEmptyText() {
        let store = NotesStore(fileURL: fileURL)
        XCTAssertEqual(store.text, "")
    }

    func testMissingFileLoadsEmptyText() {
        let missing = tempDir.appendingPathComponent("nonexistent.txt")
        let store = NotesStore(fileURL: missing)
        XCTAssertEqual(store.text, "")
    }

    func testSaveWritesUtf8() throws {
        let store = NotesStore(fileURL: fileURL)
        store.text = "🎸 Rock"
        store.save()

        let loaded = try String(contentsOf: fileURL, encoding: .utf8)
        XCTAssertEqual(loaded, "🎸 Rock")
    }

    // MARK: - Summary

    func testSummaryReturnsFirstNonEmptyLine() {
        let store = NotesStore(fileURL: fileURL)
        store.text = "\n\nBuy milk\nAnd eggs"
        XCTAssertEqual(store.summary, "Buy milk")
    }

    func testSummaryReturnsEmptyWhenNoText() {
        let store = NotesStore(fileURL: fileURL)
        store.text = ""
        XCTAssertEqual(store.summary, "Empty")
    }

    func testSummaryReturnsEmptyForWhitespaceOnlyText() {
        let store = NotesStore(fileURL: fileURL)
        store.text = "   \n\n   "
        XCTAssertEqual(store.summary, "Empty")
    }

    func testSummaryTruncatesLongFirstLine() {
        let store = NotesStore(fileURL: fileURL)
        store.text = String(repeating: "a", count: 80)
        XCTAssertEqual(store.summary.count, 50)
    }
}
