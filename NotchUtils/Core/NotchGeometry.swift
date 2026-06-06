import AppKit

/// Geometry helpers for positioning the notch panel on the correct screen.
struct NotchGeometry {

    /// The primary screen that has the physical notch (safe area inset > 0),
    /// or falls back to the main screen.
    static var notchScreen: NSScreen {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    /// Whether a physical notch is present on the given screen.
    static func hasNotch(_ screen: NSScreen) -> Bool {
        screen.safeAreaInsets.top > 0
    }

    /// The frame (in screen coordinates) for the notch overlay panel.
    /// On notch screens this spans the camera cutout; on others it's a capsule positioned
    /// at the top-centre of the screen (Dynamic Island style).
    static func panelFrame(for screen: NSScreen, expandedHeight: CGFloat) -> CGRect {
        let screenFrame = screen.frame

        if hasNotch(screen) {
            // On a notch screen the menu bar occupies safeAreaInsets.top pixels.
            // We size the panel to cover the full screen width so the SwiftUI content
            // can position itself correctly relative to the notch.
            return CGRect(
                x: screenFrame.minX,
                y: screenFrame.maxY - expandedHeight,
                width: screenFrame.width,
                height: expandedHeight
            )
        } else {
            // Floating capsule — 280 px wide, 36 px tall, centred at top.
            let capsuleWidth: CGFloat = 280
            let capsuleHeight: CGFloat = expandedHeight
            return CGRect(
                x: screenFrame.midX - capsuleWidth / 2,
                y: screenFrame.maxY - capsuleHeight - 6,
                width: capsuleWidth,
                height: capsuleHeight
            )
        }
    }

    /// The notch's approximate intrinsic width on the current screen.
    static func notchWidth(_ screen: NSScreen) -> CGFloat {
        guard hasNotch(screen) else { return 250 }
        // Derive from the auxiliary menu-bar areas that flank the notch.
        let fullWidth = screen.frame.width
        let leftWidth = screen.auxiliaryTopLeftArea?.width ?? 0
        let rightWidth = screen.auxiliaryTopRightArea?.width ?? 0
        return max(fullWidth - leftWidth - rightWidth, 120)
    }
}
