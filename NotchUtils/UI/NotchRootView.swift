import SwiftUI

/// Root SwiftUI view hosted inside the NotchPanel.
/// Handles layout differences between notch and non-notch screens.
struct NotchRootView: View {
    @EnvironmentObject private var vm: NotchViewModel
    @EnvironmentObject private var activityQueue: LiveActivityQueue

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear // fill the full panel frame

            if vm.hasNotch {
                notchLayout
            } else {
                capsuleLayout
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // Ignore safe areas so we can draw into the notch area
        .ignoresSafeArea()
    }

    // MARK: - Notch layout

    @ViewBuilder
    private var notchLayout: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)

            ZStack {
                NotchBackgroundShape(isExpanded: vm.state.isExpanded, notchWidth: vm.notchWidth)
                    .fill(Color.black)
                    .frame(
                        width: vm.state.isExpanded ? vm.expandedWidth : vm.notchWidth,
                        height: vm.state.isExpanded ? vm.expandedHeight : vm.collapsedHeight
                    )
                    .animation(.spring(response: 0.38, dampingFraction: 0.78), value: vm.state.isExpanded)

                contentView
                    .frame(
                        width: vm.state.isExpanded ? vm.expandedWidth : vm.notchWidth,
                        height: vm.state.isExpanded ? vm.expandedHeight : vm.collapsedHeight
                    )
                    .clipped()
            }
            .frame(height: vm.expandedHeight, alignment: .top)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    // MARK: - Capsule layout (non-notch screen)

    @ViewBuilder
    private var capsuleLayout: some View {
        ZStack {
            Capsule()
                .fill(Color.black)
                .frame(
                    width: vm.state.isExpanded ? vm.expandedWidth : 250,
                    height: vm.state.isExpanded ? vm.expandedHeight : 36
                )
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: vm.state.isExpanded)

            contentView
                .frame(
                    width: vm.state.isExpanded ? vm.expandedWidth : 250,
                    height: vm.state.isExpanded ? vm.expandedHeight : 36
                )
                .clipped()
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: - Content routing

    @ViewBuilder
    private var contentView: some View {
        switch vm.state {
        case .collapsed:
            CollapsedView()
                .transition(.opacity)
        case .peeking:
            PeekingView()
                .transition(.opacity)
        case .expanded(let id):
            if let module = vm.module(for: id) {
                ExpandedView(module: module)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

// MARK: - Notch background shape

/// Rounded rectangle that smoothly extends the notch pill downward when expanded.
struct NotchBackgroundShape: Shape {
    var isExpanded: Bool
    var notchWidth: CGFloat
    var cornerRadius: CGFloat = 12

    var animatableData: Double {
        get { isExpanded ? 1 : 0 }
        set { isExpanded = newValue > 0.5 }
    }

    func path(in rect: CGRect) -> Path {
        let r = cornerRadius
        return Path(roundedRect: CGRect(x: 0, y: 0, width: rect.width, height: rect.height),
                    cornerRadius: r)
    }
}
