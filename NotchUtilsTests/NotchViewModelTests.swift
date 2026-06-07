import XCTest
@testable import NotchUtils

@MainActor
final class NotchViewModelTests: XCTestCase {

    var sut: NotchViewModel!

    override func setUpWithError() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        sut = NotchViewModel(screen: screen, activityQueue: LiveActivityQueue())
    }

    // MARK: - Initial state

    func testInitialStateIsCollapsed() {
        XCTAssertEqual(sut.state, .collapsed)
    }

    func testInitialStateIsNotExpanded() {
        XCTAssertFalse(sut.state.isExpanded)
        XCTAssertNil(sut.state.expandedModuleID)
    }

    // MARK: - expand / collapse

    func testExpandSetsExpandedState() {
        sut.expand(to: "module-a")
        XCTAssertEqual(sut.state, .expanded("module-a"))
    }

    func testExpandSetsIsExpandedTrue() {
        sut.expand(to: "module-a")
        XCTAssertTrue(sut.state.isExpanded)
        XCTAssertEqual(sut.state.expandedModuleID, "module-a")
    }

    func testCollapseReturnsToCollapsed() {
        sut.expand(to: "module-a")
        sut.collapse()
        XCTAssertEqual(sut.state, .collapsed)
    }

    func testExpandOverwritesPreviousModule() {
        sut.expand(to: "module-a")
        sut.expand(to: "module-b")
        XCTAssertEqual(sut.state, .expanded("module-b"))
    }

    // MARK: - toggleExpanded

    func testToggleExpandsWhenCollapsed() {
        sut.toggleExpanded(moduleID: "mod")
        XCTAssertEqual(sut.state, .expanded("mod"))
    }

    func testToggleCollapsesWhenSameModuleExpanded() {
        sut.expand(to: "mod")
        sut.toggleExpanded(moduleID: "mod")
        XCTAssertEqual(sut.state, .collapsed)
    }

    func testToggleSwitchesToDifferentModule() {
        sut.expand(to: "mod-a")
        sut.toggleExpanded(moduleID: "mod-b")
        XCTAssertEqual(sut.state, .expanded("mod-b"))
    }

    // MARK: - peek

    func testPeekFromCollapsedTransitionsToPeeking() {
        sut.peek()
        XCTAssertEqual(sut.state, .peeking)
    }

    func testPeekIsNoOpWhenExpanded() {
        sut.expand(to: "mod")
        sut.peek()
        XCTAssertEqual(sut.state, .expanded("mod"))
    }

    func testPeekIsNoOpWhenAlreadyPeeking() {
        sut.peek()
        sut.peek()
        XCTAssertEqual(sut.state, .peeking)
    }
}
