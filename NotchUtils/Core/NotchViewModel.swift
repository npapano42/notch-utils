import SwiftUI
import Combine

// MARK: - State

enum NotchState: Equatable {
    case collapsed
    case peeking
    case expanded(String) // module id
    /// Transient: user is dragging image files over the notch.
    case dropTarget

    var isExpanded: Bool {
        if case .expanded = self { return true }
        return false
    }

    var expandedModuleID: String? {
        if case .expanded(let id) = self { return id }
        return nil
    }
}

// MARK: - ViewModel

@MainActor
final class NotchViewModel: ObservableObject {

    // MARK: Published state
    @Published private(set) var state: NotchState = .collapsed
    @Published private(set) var screen: NSScreen
    @Published var modules: [any NotchModule] = []

    // MARK: Geometry
    var hasNotch: Bool { NotchGeometry.hasNotch(screen) }
    var notchWidth: CGFloat { NotchGeometry.notchWidth(screen) }

    // Collapsed height = menu bar height (26 px on notch Macs)
    var collapsedHeight: CGFloat { hasNotch ? (screen.safeAreaInsets.top + 8) : 36 }
    var expandedHeight: CGFloat { 340 }
    // Extra width accommodates the 5-tab bar (Home / Claude / Calendar / Notes / Convert).
    var expandedWidth: CGFloat { hasNotch ? notchWidth + 260 : 500 }
    // Peek pill needs room for icon + title + subtitle + chevron.
    var peekingWidth: CGFloat { hasNotch ? notchWidth + 160 : 360 }
    var peekingHeight: CGFloat { hasNotch ? collapsedHeight + 24 : 52 }
    // Drop target: wide enough for 3 zones; taller than the collapsed pill.
    var dropTargetWidth: CGFloat { hasNotch ? notchWidth + 260 : 500 }
    var dropTargetHeight: CGFloat { hasNotch ? collapsedHeight + 44 : 72 }

    // Live activity queue (injected)
    let activityQueue: LiveActivityQueue

    // MARK: - Init
    init(screen: NSScreen, activityQueue: LiveActivityQueue) {
        self.screen = screen
        self.activityQueue = activityQueue
    }

    // MARK: - State transitions

    func expand(to moduleID: String? = nil) {
        let id = moduleID ?? modules.first?.id ?? ""
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            state = .expanded(id)
        }
    }

    func collapse() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            state = .collapsed
        }
    }

    func toggleExpanded(moduleID: String? = nil) {
        switch state {
        case .expanded(let current):
            if let id = moduleID, id != current {
                expand(to: id)
            } else {
                collapse()
            }
        default:
            expand(to: moduleID)
        }
    }

    func peek() {
        guard case .collapsed = state else { return }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            state = .peeking
        }
    }

    /// Called when the live-activity queue clears. Collapses only if currently peeking
    /// (never interrupts an expanded session the user is actively viewing).
    func endPeekIfNeeded() {
        guard case .peeking = state else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            state = .collapsed
        }
    }

    /// Enter the drop-target state when the user drags image files over the notch.
    /// No-ops if expanded (never interrupt an active session).
    func enterDropTarget() {
        guard case .collapsed = state else { return }
        withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
            state = .dropTarget
        }
    }

    /// Return to collapsed after a drop completes or the drag is cancelled.
    func exitDropTarget() {
        guard case .dropTarget = state else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            state = .collapsed
        }
    }

    // MARK: - Helpers

    func module(for id: String) -> (any NotchModule)? {
        modules.first { $0.id == id }
    }

    func handleScreenChange(to newScreen: NSScreen) {
        screen = newScreen
    }
}
