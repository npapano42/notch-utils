import SwiftUI
import Combine

// MARK: - State

enum NotchState: Equatable {
    case collapsed
    case peeking
    case expanded(String) // module id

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
    var expandedWidth: CGFloat { hasNotch ? notchWidth + 120 : 400 }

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

    // MARK: - Helpers

    func module(for id: String) -> (any NotchModule)? {
        modules.first { $0.id == id }
    }

    func handleScreenChange(to newScreen: NSScreen) {
        screen = newScreen
    }
}
