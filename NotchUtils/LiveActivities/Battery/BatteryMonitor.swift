import Foundation
import IOKit.ps
import Combine

/// Observes IOKit power-source notifications and publishes battery state.
@MainActor
final class BatteryMonitor: ObservableObject {

    @Published private(set) var level: Double = 1.0        // 0.0–1.0
    @Published private(set) var isCharging: Bool = false
    @Published private(set) var isPluggedIn: Bool = false
    @Published private(set) var isFullyCharged: Bool = false
    @Published private(set) var timeRemainingMinutes: Int? = nil  // nil = calculating

    private var runLoopSource: CFRunLoopSource?

    // MARK: - Lifecycle

    func start() {
        refresh()
        let ctx = Unmanaged.passRetained(self).toOpaque()
        let src = IOPSNotificationCreateRunLoopSource({ ctx in
            guard let ctx else { return }
            let monitor = Unmanaged<BatteryMonitor>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in monitor.refresh() }
        }, ctx)
        runLoopSource = src?.takeRetainedValue()
        if let src = runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), src, .defaultMode)
        }
    }

    func stop() {
        if let src = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .defaultMode)
        }
        runLoopSource = nil
    }

    // MARK: - Private

    private func refresh() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef],
              let source = list.first,
              let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue()
                  as? [String: Any]
        else { return }

        let capacity  = desc[kIOPSCurrentCapacityKey] as? Int ?? 100
        let maxCap    = desc[kIOPSMaxCapacityKey]     as? Int ?? 100
        let state     = desc[kIOPSPowerSourceStateKey] as? String ?? ""
        let charging  = desc[kIOPSIsChargingKey] as? Bool ?? false
        let fullyChgd = desc[kIOPSIsChargedKey]  as? Bool ?? false
        let timeRem   = desc[kIOPSTimeToEmptyKey] as? Int ?? -1

        level           = maxCap > 0 ? Double(capacity) / Double(maxCap) : 1.0
        isCharging      = charging
        isPluggedIn     = state == kIOPSACPowerValue
        isFullyCharged  = fullyChgd
        timeRemainingMinutes = timeRem > 0 ? timeRem : nil
    }
}
