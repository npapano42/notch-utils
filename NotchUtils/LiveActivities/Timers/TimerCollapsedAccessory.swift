import SwiftUI

/// Shows a live mm:ss countdown in the collapsed notch when a timer is running.
struct TimerCollapsedAccessory: View {
    @EnvironmentObject private var center: LiveActivityCenter

    private var activeTimer: ActiveTimer? {
        center.timers.timers.first(where: { !$0.isExpired })
    }

    var body: some View {
        if let timer = activeTimer {
            HStack(spacing: 2) {
                Image(systemName: "timer")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.cyan.opacity(0.7))
                Text(formatTime(timer.remainingSeconds))
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.cyan)
            }
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
