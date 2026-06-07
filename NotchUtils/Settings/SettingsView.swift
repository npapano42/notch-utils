import SwiftUI

struct SettingsView: View {
    @State private var hooksInstalled = ClaudeHookInstaller.isInstalled()
    @State private var hookError: String?

    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem { Label("General", systemImage: "gear") }

            claudeSettingsTab
                .tabItem { Label("Claude", systemImage: "brain.head.profile") }

            LiveActivitiesSettingsTab()
                .tabItem { Label("Live Activities", systemImage: "livephoto") }
        }
        .frame(width: 440, height: 380)
    }

    // MARK: - Claude tab

    private var claudeSettingsTab: some View {
        Form {
            Section("Claude Code Integration") {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hook Status")
                            .font(.headline)
                        Text(hooksInstalled
                             ? "Stop & Notification hooks are active"
                             : "Hooks not installed — status tracking uses log watching only")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if hooksInstalled {
                        Label("Installed", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.caption)
                        Button("Remove") {
                            try? ClaudeHookInstaller.uninstall()
                            hooksInstalled = false
                        }
                        .controlSize(.small)
                    } else {
                        Button("Install Hooks") {
                            do {
                                try ClaudeHookInstaller.install()
                                hooksInstalled = true
                                hookError = nil
                            } catch {
                                hookError = error.localizedDescription
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }

                if let err = hookError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("Data Sources") {
                LabeledContent("Settings file", value: ClaudeHookInstaller.settingsURL.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                LabeledContent("Session logs", value: "~/.claude/projects/**/*.jsonl")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Live Activities tab

private struct LiveActivitiesSettingsTab: View {
    @AppStorage("liveactivity.media")     private var mediaEnabled     = true
    @AppStorage("liveactivity.battery")   private var batteryEnabled   = true
    @AppStorage("liveactivity.downloads") private var downloadsEnabled = true
    @AppStorage("liveactivity.timers")    private var timersEnabled    = true
    @AppStorage("liveactivity.bluetooth") private var bluetoothEnabled = true
    @AppStorage("liveactivity.weather")   private var weatherEnabled   = true

    var body: some View {
        Form {
            Section("Enable / Disable") {
                Toggle("Media & Now Playing",    isOn: $mediaEnabled)
                Toggle("Battery & Charging",     isOn: $batteryEnabled)
                Toggle("Downloads & AirDrop",    isOn: $downloadsEnabled)
                Toggle("Timers",                 isOn: $timersEnabled)
                Toggle("Bluetooth",              isOn: $bluetoothEnabled)
                Toggle("Weather",                isOn: $weatherEnabled)
            }
            Section("Weather") {
                Text("Uses Open-Meteo (free, no API key). Requires location access.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - General tab

private struct GeneralSettingsTab: View {
    @AppStorage("launchAtLogin") private var launchAtLogin = false

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at login", isOn: $launchAtLogin)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
