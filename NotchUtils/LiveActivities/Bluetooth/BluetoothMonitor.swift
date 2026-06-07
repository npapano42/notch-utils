import Foundation
import IOBluetooth
import Combine

/// Monitors Bluetooth device connect/disconnect via IOBluetooth.
@MainActor
final class BluetoothMonitor: NSObject, ObservableObject {

    @Published private(set) var connectedDevices: [IOBluetoothDevice] = []

    private var connectNotification: IOBluetoothUserNotification?
    private var disconnectNotification: IOBluetoothUserNotification?

    // MARK: - Lifecycle

    func start() {
        // Snapshot currently connected devices
        connectedDevices = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? [])
            .filter { $0.isConnected() }

        // Register for new connections (fires on ANY device connect)
        connectNotification = IOBluetoothDevice.register(
            forConnectNotifications: self,
            selector: #selector(deviceConnected(_:device:))
        )
    }

    func stop() {
        connectNotification?.unregister()
        connectNotification = nil
        disconnectNotification?.unregister()
        disconnectNotification = nil
    }

    // MARK: - Callbacks

    @objc private func deviceConnected(_ notification: IOBluetoothUserNotification,
                                       device: IOBluetoothDevice) {
        Task { @MainActor in
            device.register(forDisconnectNotification: self,
                            selector: #selector(self.deviceDisconnected(_:device:)))
            if !self.connectedDevices.contains(where: { $0.addressString == device.addressString }) {
                self.connectedDevices.append(device)
            }
            self.objectWillChange.send()
        }
    }

    @objc private func deviceDisconnected(_ notification: IOBluetoothUserNotification,
                                          device: IOBluetoothDevice) {
        Task { @MainActor in
            self.connectedDevices.removeAll { $0.addressString == device.addressString }
            self.objectWillChange.send()
        }
    }
}
