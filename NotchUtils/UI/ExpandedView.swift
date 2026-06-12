import SwiftUI

/// Wrapper for whichever module is currently expanded.
struct ExpandedView: View {
    @EnvironmentObject private var vm: NotchViewModel
    let module: any NotchModule

    var body: some View {
        VStack(spacing: 0) {
            // Module tab bar (shown when there are multiple modules).
            // On notch screens the panel starts at y=0 (top of display), so the physical
            // notch camera covers the first safeAreaInsets.top (~32 pt). Push the bar below
            // that so all tab labels are visible below the camera housing.
            if vm.modules.count > 1 {
                ModuleTabBar()
                    .padding(.top, vm.hasNotch ? vm.screen.safeAreaInsets.top + 4 : 10)
            }

            // Active module content
            module.makeExpandedView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Collapse handle
            Button {
                vm.collapse()
            } label: {
                Capsule()
                    .fill(.white.opacity(0.2))
                    .frame(width: 36, height: 4)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Module tab bar

private struct ModuleTabBar: View {
    @EnvironmentObject private var vm: NotchViewModel

    var body: some View {
        HStack(spacing: 4) {
            ForEach(vm.modules, id: \.id) { module in
                let isActive = vm.state.expandedModuleID == module.id
                Button {
                    vm.expand(to: module.id)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: module.icon)
                            .font(.system(size: 11))
                        Text(module.title)
                            .font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isActive ? Color.white.opacity(0.15) : Color.clear)
                    .clipShape(Capsule())
                    .foregroundStyle(isActive ? .white : .white.opacity(0.55))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
    }
}
