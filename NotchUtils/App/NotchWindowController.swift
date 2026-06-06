import AppKit
import SwiftUI

/// Owns the NotchPanel and keeps it correctly positioned on screen.
@MainActor
final class NotchWindowController {

    private var panel: NotchPanel?
    private var viewModel: NotchViewModel
    private let activityQueue = LiveActivityQueue()
    // nonisolated(unsafe): only touched on main thread (setup + deinit), safe here
    nonisolated(unsafe) private var mouseMonitor: Any?

    init() {
        let screen = NotchGeometry.notchScreen
        viewModel = NotchViewModel(screen: screen, activityQueue: activityQueue)
        setupModules()
    }

    func show() {
        let screen = NotchGeometry.notchScreen
        let frame = NotchGeometry.panelFrame(for: screen, expandedHeight: viewModel.expandedHeight)

        let panel = NotchPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        let rootView = NotchRootView()
            .environmentObject(viewModel)
            .environmentObject(activityQueue)

        panel.contentView = NSHostingView(rootView: rootView)
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()

        self.panel = panel
        setupMouseMonitor()
    }

    func handleScreenChange() {
        let screen = NotchGeometry.notchScreen
        viewModel.handleScreenChange(to: screen)
        let frame = NotchGeometry.panelFrame(for: screen, expandedHeight: viewModel.expandedHeight)
        panel?.setFrame(frame, display: true)
        panel?.orderFrontRegardless()
    }

    // MARK: - Modules

    private func setupModules() {
        let agentModule = AIAgentModule(activityQueue: activityQueue)
        viewModel.modules = [agentModule]
    }

    // MARK: - Mouse monitor (collapse on outside click)

    private func setupMouseMonitor() {
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, case .expanded = self.viewModel.state else { return }
                // Check if click is outside the panel
                let mouseLocation = NSEvent.mouseLocation
                if let panelFrame = self.panel?.frame, !panelFrame.contains(mouseLocation) {
                    self.viewModel.collapse()
                }
            }
        }
    }

    deinit {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}
