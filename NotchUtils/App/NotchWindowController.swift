import AppKit
import SwiftUI
import Combine

/// Owns the NotchPanel and keeps it correctly positioned on screen.
@MainActor
final class NotchWindowController {

    private var panel: NotchPanel?
    private var hitTestContainer: NotchHitTestContainerView?
    private var viewModel: NotchViewModel
    private let activityQueue = LiveActivityQueue()
    private var liveActivityCenter: LiveActivityCenter!
    private var imageConvertModule: ImageConvertModule!
    private var stateCancellable: AnyCancellable?
    private var peekCancellable: AnyCancellable?
    // nonisolated(unsafe): touched only on main thread during setup/teardown
    nonisolated(unsafe) private var globalMouseMonitor: Any?
    nonisolated(unsafe) private var localMouseMonitor: Any?
    nonisolated(unsafe) private var globalMouseMoveMonitor: Any?
    nonisolated(unsafe) private var localMouseMoveMonitor: Any?

    init() {
        let screen = NotchGeometry.notchScreen
        viewModel = NotchViewModel(screen: screen, activityQueue: activityQueue)
        liveActivityCenter = LiveActivityCenter(queue: activityQueue)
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
            .environmentObject(liveActivityCenter)
            .environmentObject(imageConvertModule.store)

        let container = NotchHitTestContainerView()
        container.frame = panel.contentRect(forFrameRect: frame)
        container.autoresizingMask = [.width, .height]

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)

        // Register as drop destination for image files dragged onto the notch.
        container.registerForDraggedTypes([.fileURL])
        container.dragDelegate = self

        panel.contentView = container
        panel.setFrame(frame, display: true)
        // Start fully transparent; enabled only when cursor is over the active notch area.
        // This lets menu bar clicks pass through uninterrupted when cursor is elsewhere.
        panel.ignoresMouseEvents = true
        panel.orderFrontRegardless()

        self.panel = panel
        self.hitTestContainer = container
        updateHitArea(for: viewModel.state)

        stateCancellable = viewModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.updateHitArea(for: state)
                self?.updateMousePassthrough()
            }

        liveActivityCenter.start()
        setupMouseMonitors()
        setupMousePassthrough()
        setupPeekAutoSurface()
    }

    /// Called from AppDelegate's timer menu — routes into the live-activity center.
    func addTimer(label: String, seconds: Int) {
        liveActivityCenter.timers.addTimer(label: label, seconds: seconds)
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
        // Shared stores (injected into both their own module and the Dashboard)
        let notesStore    = NotesStore()
        let calendarStore = CalendarStore()

        let agentModule    = AIAgentModule(activityQueue: activityQueue)
        let calendarModule = CalendarModule(store: calendarStore, activityQueue: activityQueue)
        let notesModule    = NotesModule(store: notesStore)
        let dashboard      = DashboardModule(agent: agentModule.monitor,
                                             calendar: calendarStore,
                                             notes: notesStore)
        imageConvertModule = ImageConvertModule(activityQueue: activityQueue)

        // Dashboard first so it's the default expand target
        viewModel.modules = [dashboard, agentModule, calendarModule, notesModule, imageConvertModule]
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

        // GLOBAL monitor: collapse when the user clicks outside the active content area while expanded.
        // Must check the active content bounds (not the full panel frame, which spans screen width).
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, case .expanded = self.viewModel.state else { return }
                let mouseLocation = NSEvent.mouseLocation
                guard let frame = self.panel?.frame,
                      let container = self.hitTestContainer else { return }
                let midX = frame.midX
                let isInsideContent = mouseLocation.x >= midX - container.activeHalfWidth
                    && mouseLocation.x <= midX + container.activeHalfWidth
                    && mouseLocation.y >= frame.maxY - container.activeHeight
                    && mouseLocation.y <= frame.maxY
                if !isInsideContent {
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
            // Only expand if the click lands within the notch hit area.
            // (Panel spans full screen width, so side-of-screen clicks must not trigger expand.)
            if let container = hitTestContainer {
                let midX = panel.frame.midX
                guard abs(screenPt.x - midX) <= container.activeHalfWidth else { return }
            }
            viewModel.expand(to: viewModel.modules.first?.id)
        case .expanded:
            // Collapse if the click is outside the active content's horizontal bounds.
            // The panel spans full screen width, so the global monitor never fires for
            // clicks that are beside (not below) the notch — handle them here instead.
            if let container = hitTestContainer {
                let midX = panel.frame.midX
                let isInsideContent = screenPt.x >= midX - container.activeHalfWidth
                    && screenPt.x <= midX + container.activeHalfWidth
                if !isInsideContent {
                    viewModel.collapse()
                }
            }
        case .dropTarget:
            break // drag in progress; ignore stray clicks
        }
    }

    private func updateHitArea(for state: NotchState) {
        guard let container = hitTestContainer else { return }
        switch state {
        case .collapsed:
            container.activeHalfWidth = viewModel.notchWidth / 2
            container.activeHeight = viewModel.collapsedHeight
        case .peeking:
            container.activeHalfWidth = viewModel.peekingWidth / 2
            container.activeHeight = viewModel.peekingHeight
        case .expanded:
            container.activeHalfWidth = viewModel.expandedWidth / 2
            container.activeHeight = viewModel.expandedHeight
        case .dropTarget:
            container.activeHalfWidth = viewModel.dropTargetWidth / 2
            container.activeHeight = viewModel.dropTargetHeight
        }
    }

    // MARK: - Auto-surface peeks (F1)

    private func setupPeekAutoSurface() {
        // When a live activity arrives, auto-surface the peek without requiring hover.
        // When the queue clears, collapse back to resting state.
        // Never interrupt an already-expanded panel.
        peekCancellable = activityQueue.$current
            .receive(on: RunLoop.main)
            .sink { [weak self] current in
                guard let self else { return }
                if current != nil {
                    viewModel.peek()          // guards case .collapsed internally
                } else {
                    viewModel.endPeekIfNeeded()
                }
            }
    }

    // MARK: - Mouse passthrough

    private func setupMousePassthrough() {
        // AppKit event monitors are always called on the main thread, so MainActor.assumeIsolated
        // is safe here and avoids async dispatch delays that would cause a race with click events.
        globalMouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            MainActor.assumeIsolated { self?.updateMousePassthrough(isDrag: event.type == .leftMouseDragged) }
        }
        // Local monitor fires when cursor moves while the panel is active (ignoresMouseEvents = false).
        // Needed to detect when the cursor exits the notch area so ignoresMouseEvents can be re-enabled.
        localMouseMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            MainActor.assumeIsolated { self?.updateMousePassthrough(isDrag: event.type == .leftMouseDragged) }
            return event
        }
        updateMousePassthrough()
    }

    private func updateMousePassthrough(isDrag: Bool = false) {
        guard let panel, let container = hitTestContainer else { return }
        let loc = NSEvent.mouseLocation
        let frame = panel.frame
        let midX = frame.midX
        // During a file drag, widen the passthrough zone so the drag reaches the notch
        // before the panel decides to block it. This ensures draggingEntered: fires reliably.
        let halfWidth = isDrag ? (viewModel.dropTargetWidth / 2) : container.activeHalfWidth
        let height: CGFloat = isDrag ? 60 : container.activeHeight
        let isOverActive = abs(loc.x - midX) <= halfWidth
            && loc.y <= frame.maxY
            && loc.y >= frame.maxY - height
        panel.ignoresMouseEvents = !isOverActive
    }

    deinit {
        if let m = globalMouseMonitor     { NSEvent.removeMonitor(m) }
        if let m = localMouseMonitor      { NSEvent.removeMonitor(m) }
        if let m = globalMouseMoveMonitor { NSEvent.removeMonitor(m) }
        if let m = localMouseMoveMonitor  { NSEvent.removeMonitor(m) }
    }
}

// MARK: - NotchDragDelegate

extension NotchWindowController: NotchDragDelegate {

    func dragEntered() {
        viewModel.enterDropTarget()
    }

    func dragUpdated(xFraction: CGFloat) {
        imageConvertModule.store.hoveredFormat = ImageFormat.zone(for: xFraction)
    }

    func performDrop(urls: [URL], xFraction: CGFloat) {
        let format = ImageFormat.zone(for: xFraction)
        imageConvertModule.store.runConversion(urls: urls, to: format)
        imageConvertModule.store.hoveredFormat = nil
        viewModel.exitDropTarget()
    }

    func dragExited() {
        imageConvertModule.store.hoveredFormat = nil
        viewModel.exitDropTarget()
    }
}
