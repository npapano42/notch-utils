import SwiftUI

/// The compact view shown when the notch is in its default collapsed state.
/// Shows a row of live-status accessories: media, timers, battery, then Claude sessions.
/// Note: onTapGesture is bypassed by NotchWindowController's local mouse monitor
/// because .nonactivatingPanel doesn't reliably fire SwiftUI tap gestures.
/// onHover still works and is kept for the peeking state.
struct CollapsedView: View {
    @EnvironmentObject private var vm: NotchViewModel
    @EnvironmentObject private var activityQueue: LiveActivityQueue

    var body: some View {
        HStack(spacing: 6) {
            Spacer()
            MediaCollapsedAccessory()
            TimerCollapsedAccessory()
            BatteryCollapsedAccessory()
            AgentStatusPill()
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onHover { hovering in
            // onHover works fine in non-activating panels
            if hovering { vm.peek() }
        }
    }
}

/// Compact status dots for active Claude sessions, shown in the collapsed notch.
private struct AgentStatusPill: View {
    @EnvironmentObject private var vm: NotchViewModel

    private var agentModule: AIAgentModule? {
        vm.modules.first(where: { $0.id == AIAgentModule.moduleID }) as? AIAgentModule
    }

    var body: some View {
        if let monitor = agentModule?.monitor {
            AgentStatusDotsView(monitor: monitor)
        }
    }
}
