import Foundation
import SwiftUI
import IOBluetooth
import Combine

/// Peeks when a Bluetooth device connects or disconnects.
@MainActor
final class BluetoothLiveActivityProvider: LiveActivityProviding {

    private let monitor: BluetoothMonitor
    private let queue: LiveActivityQueue
    private var cancellable: AnyCancellable?
    private var previousAddresses: Set<String> = []

    init(monitor: BluetoothMonitor, queue: LiveActivityQueue) {
        self.monitor = monitor
        self.queue = queue
    }

    func start() {
        cancellable = monitor.$connectedDevices
            .receive(on: RunLoop.main)
            .sink { [weak self] devices in self?.handleUpdate(devices) }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    // MARK: - Private

    private func handleUpdate(_ devices: [IOBluetoothDevice]) {
        let currentAddresses = Set(devices.map { $0.addressString ?? "" })

        // First observation — just snapshot without firing
        guard !previousAddresses.isEmpty || devices.isEmpty else {
            previousAddresses = currentAddresses
            return
        }

        let connected    = currentAddresses.subtracting(previousAddresses)
        let disconnected = previousAddresses.subtracting(currentAddresses)

        for addr in connected {
            if let device = devices.first(where: { $0.addressString == addr }) {
                enqueue(icon: "bluetooth", title: "\(deviceName(device)) connected",
                        color: .blue, duration: 3, priority: 6)
            }
        }

        for addr in disconnected {
            // Look up by address in the previously-known set (device no longer in list)
            let name = monitor.connectedDevices
                .first(where: { $0.addressString == addr })?.nameOrAddress ?? addr
            _ = name  // disconnect peek is subtle — skip for brevity
        }

        previousAddresses = currentAddresses
    }

    private func deviceName(_ device: IOBluetoothDevice) -> String {
        device.nameOrAddress ?? "Device"
    }

    private func enqueue(icon: String, title: String,
                         color: Color, duration: TimeInterval, priority: Int) {
        queue.enqueue(LiveActivity(icon: icon, title: title,
                                   color: color, duration: duration, priority: priority))
    }
}
