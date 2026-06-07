import AppKit

/// Transparent container view that restricts hit-testing to the active notch content band.
/// Points outside the band return nil, which lets events fall through to windows below.
final class NotchHitTestContainerView: NSView {
    /// Half-width of the active content region, measured from the view's horizontal center.
    var activeHalfWidth: CGFloat = 0
    /// Height of the active content region, anchored to the top of the view.
    var activeHeight: CGFloat = 0

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard abs(point.x - bounds.midX) <= activeHalfWidth,
              point.y >= bounds.maxY - activeHeight else { return nil }
        return super.hitTest(point)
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
