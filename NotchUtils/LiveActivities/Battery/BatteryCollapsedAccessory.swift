import SwiftUI

/// Shows a bolt icon in the collapsed notch while the Mac is charging.
struct BatteryCollapsedAccessory: View {
    @EnvironmentObject private var center: LiveActivityCenter

    var body: some View {
        if center.battery.isCharging {
            Image(systemName: "bolt.fill")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.yellow)
        }
    }
}
