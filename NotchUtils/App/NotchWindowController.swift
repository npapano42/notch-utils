import AppKit
import SwiftUI

/// Owns the NotchPanel and keeps it correctly positioned on screen.
@MainActor
final class NotchWindowController {

    private var panel: NotchPanel?
    private var viewModel: NotchViewModel
    private let activityQueue = LiveActivityQueue()
    // nonisolated(unsafe): touched only on main thread during setup/teardown
    nonisolated(unsafe) private var globalMouseMonitor: Any?
    nonisolated(unsafe) private var localMouseMonitor: Any?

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

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = panel.contentRect(forFrameRect: frame)
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView = hostingView
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()

        self.panel = panel
        setupMouseMonitors()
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

    // MARK: - Mouse monitors

    private func setupMouseMonitors() {
        // LOCAL monitor: fires for events delivered to our own app/window.
        // SwiftUI onTapGesture doesn't fire reliably inside a .nonactivatingPanel,
        // so we handle expand/collapse here at the AppKit level.
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleLocalClick(event: event)
            }
            return event  // pass event through so SwiftUI can also handle it
        }

        // GLOBAL monitor: collapse when the user clicks outside our panel while expanded.
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, case .expanded = self.viewModel.state else { return }
                let mouseLocation = NSEvent.mouseLocation
                if let panelFrame = self.panel?.frame, !panelFrame.contains(mouseLocation) {
                    self.viewModel.collapse()
                }
            }
        }
    }

    private func handleLocalClick(event: NSEvent) {
        guard let panel else { return }
        // Convert click location to screen coordinates
        let screenPt = panel.convertToScreen(NSRect(origin: event.locationInWindow, size: .zero)).origin

        // Ignore clicks outside the panel
        guard panel.frame.contains(screenPt) else { return }

        switch viewModel.state {
        case .collapsed, .peeking:
            // Tap anywhere on the visible notch → expand to first module
            viewModel.expand(to: viewModel.modules.first?.id)
        case .expanded:
            // Clicks inside the expanded panel are handled by SwiftUI (module content,
            // tab bar, collapse handle). No action needed here.
            break
        }
    }

    deinit {
        if let m = globalMouseMonitor { NSEvent.removeMonitor(m) }
        if let m = localMouseMonitor  { NSEvent.removeMonitor(m) }
    }
}
