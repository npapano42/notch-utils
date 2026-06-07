import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var notchController: NotchWindowController?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // no Dock icon

        setupMenuBarExtra()
        setupNotchWindow()

        // Observe screen configuration changes (display added/removed/resolution changed)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    // MARK: - Menu bar extra

    private func setupMenuBarExtra() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "brain.head.profile", accessibilityDescription: "NotchUtils")
            button.action = #selector(statusItemClicked)
            button.target = self
        }
    }

    @objc private func statusItemClicked() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(.separator())

        // Timer quick-start submenu
        let timerItem = NSMenuItem(title: "Start Timer", action: nil, keyEquivalent: "")
        let timerSubmenu = NSMenu(title: "Start Timer")
        for (label, seconds) in [("5 minutes", 5 * 60), ("10 minutes", 10 * 60),
                                  ("25 minutes", 25 * 60), ("1 hour", 60 * 60)] {
            let item = NSMenuItem(title: label, action: #selector(startTimer(_:)), keyEquivalent: "")
            item.representedObject = (label: label, seconds: seconds) as AnyObject
            timerSubmenu.addItem(item)
        }
        timerItem.submenu = timerSubmenu
        menu.addItem(timerItem)
        menu.addItem(.separator())

        menu.addItem(NSMenuItem(title: "Quit NotchUtils", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func startTimer(_ sender: NSMenuItem) {
        guard let info = sender.representedObject as? (label: String, seconds: Int) else { return }
        Task { @MainActor in
            self.notchController?.addTimer(label: info.label, seconds: info.seconds)
        }
    }

    @objc private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Notch window

    private func setupNotchWindow() {
        notchController = NotchWindowController()
        notchController?.show()
    }

    @objc private func screensChanged() {
        notchController?.handleScreenChange()
    }
}
