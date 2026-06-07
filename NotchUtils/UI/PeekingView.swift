import SwiftUI

/// Brief expanded peek shown for live activity notifications.
struct PeekingView: View {
    @EnvironmentObject private var vm: NotchViewModel
    @EnvironmentObject private var activityQueue: LiveActivityQueue

    var body: some View {
        Group {
            if let activity = activityQueue.current {
                HStack(spacing: 10) {
                    Image(systemName: activity.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(activity.color)
                        .frame(width: 20)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(activity.title)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        if let subtitle = activity.subtitle {
                            Text(subtitle)
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    // Tap to expand — prefer the activity's source module, else first module
                    Button {
                        vm.expand(to: activityQueue.current?.moduleID ?? vm.modules.first?.id)
                    } label: {
                        Image(systemName: "chevron.down.circle.fill")
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .onTapGesture {
                    vm.expand(to: activityQueue.current?.moduleID ?? vm.modules.first?.id)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
