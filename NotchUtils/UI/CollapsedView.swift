import SwiftUI

/// The compact view shown when the notch is in its default collapsed state.
struct CollapsedView: View {
    @EnvironmentObject private var vm: NotchViewModel
    @EnvironmentObject private var activityQueue: LiveActivityQueue

    var body: some View {
        HStack(spacing: 6) {
            Spacer()

            // Minimal status indicators shown in the notch
            AgentStatusPill()

            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            vm.expand(to: vm.modules.first?.id)
        }
        .onHover { hovering in
            if hovering { vm.peek() }
        }
    }
}

/// Compact status dots for active Claude sessions, shown in the collapsed notch.
private struct AgentStatusPill: View {
    @EnvironmentObject private var vm: NotchViewModel

    // Reach into the AIAgentModule from the module list
    private var agentModule: AIAgentModule? {
        vm.modules.first(where: { $0.id == AIAgentModule.moduleID }) as? AIAgentModule
    }

    var body: some View {
        if let monitor = agentModule?.monitor {
            AgentStatusDotsView(monitor: monitor)
        }
    }
}
