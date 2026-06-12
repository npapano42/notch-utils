import AppKit

// MARK: - Drag delegate

/// Bridge between AppKit drag events on `NotchHitTestContainerView` and the view model / store.
@MainActor
protocol NotchDragDelegate: AnyObject {
    /// The drag cursor has entered the active notch band.
    func dragEntered()
    /// Drag is moving; `xFraction` is 0–1 within the active band (left → right).
    func dragUpdated(xFraction: CGFloat)
    /// User released the drag; `xFraction` encodes which of the three format zones was targeted.
    func performDrop(urls: [URL], xFraction: CGFloat)
    /// Drag left the view or was cancelled.
    func dragExited()
}

// MARK: - Hit-test container + drag destination

/// Transparent container view that restricts hit-testing to the active notch content band.
/// Points outside the band return nil, which lets events fall through to windows below.
/// Also acts as the AppKit drag destination for file-conversion drops.
final class NotchHitTestContainerView: NSView {
    /// Half-width of the active content region, measured from the view's horizontal center.
    var activeHalfWidth: CGFloat = 0
    /// Height of the active content region, anchored to the top of the view.
    var activeHeight: CGFloat = 0

    weak var dragDelegate: NotchDragDelegate?

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard abs(point.x - bounds.midX) <= activeHalfWidth,
              point.y >= bounds.maxY - activeHeight else { return nil }
        return super.hitTest(point)
    }

    // MARK: - NSDraggingDestination

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard isOverActiveBand(sender.draggingLocation) else { return [] }
        dragDelegate?.dragEntered()
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard isOverActiveBand(sender.draggingLocation) else {
            dragDelegate?.dragExited()
            return []
        }
        dragDelegate?.dragUpdated(xFraction: xFraction(for: sender.draggingLocation.x))
        return .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = (sender.draggingPasteboard
            .readObjects(forClasses: [NSURL.self], options: nil) as? [URL]) ?? []
        dragDelegate?.performDrop(
            urls: urls,
            xFraction: xFraction(for: sender.draggingLocation.x)
        )
        return true
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        dragDelegate?.dragExited()
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        dragDelegate?.dragExited()
    }

    // MARK: - Helpers

    private func isOverActiveBand(_ location: NSPoint) -> Bool {
        abs(location.x - bounds.midX) <= activeHalfWidth
    }

    /// 0.0 = left edge of active band, 1.0 = right edge.
    func xFraction(for x: CGFloat) -> CGFloat {
        let leftEdge = bounds.midX - activeHalfWidth
        let width = activeHalfWidth * 2
        guard width > 0 else { return 0.5 }
        return max(0, min(1, (x - leftEdge) / width))
    }
}

/// A borderless, transparent NSPanel that floats above the menu bar over the notch area.
final class NotchPanel: NSPanel {

    override init(
        contentRect: NSRect,
        styleMask: NSWindow.StyleMask,
        backing: NSWindow.BackingStoreType,
        defer flag: Bool
    ) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        // Visual appearance
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false

        // Float above the menu bar
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 2)

        // Persist across all Spaces and full-screen apps
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        // Allow the SwiftUI content to receive mouse events
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
    }

    /// NSPanel override: allows the panel to become key for hover tracking
    /// without stealing focus from the frontmost app.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
