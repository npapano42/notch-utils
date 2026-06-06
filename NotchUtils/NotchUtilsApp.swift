import SwiftUI

@main
struct NotchUtilsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No windows — the notch panel is managed by AppDelegate/NotchWindowController.
        // Settings opens programmatically from the menu-bar extra.
        Settings {
            SettingsView()
        }
    }
}
