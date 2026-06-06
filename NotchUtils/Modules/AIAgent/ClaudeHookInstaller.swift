import Foundation

/// Idempotently installs Claude Code hooks into ~/.claude/settings.json.
/// The hooks invoke the bundled `notch-agent-hook` helper which writes
/// JSON event files into ~/Library/Application Support/NotchUtils/agent-events/.
enum ClaudeHookInstaller {

    enum InstallError: LocalizedError {
        case helperNotFound
        case settingsReadFailed
        case settingsWriteFailed(underlying: Error)

        var errorDescription: String? {
            switch self {
            case .helperNotFound: "notch-agent-hook helper not found in app bundle."
            case .settingsReadFailed: "Could not read ~/.claude/settings.json."
            case .settingsWriteFailed(let e): "Failed to write ~/.claude/settings.json: \(e.localizedDescription)"
            }
        }
    }

    static var settingsURL: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".claude/settings.json")
    }

    static var helperURL: URL? {
        Bundle.main.url(forResource: "notch-agent-hook", withExtension: nil)
    }

    /// Returns true if hooks are already installed.
    static func isInstalled() -> Bool {
        guard let data = try? Data(contentsOf: settingsURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let hooks = json["hooks"] as? [String: Any] else { return false }
        return hooks["Stop"] != nil || hooks["Notification"] != nil
    }

    /// Installs the hooks. Backs up the existing settings file first.
    @discardableResult
    static func install() throws -> Bool {
        guard let helperPath = helperURL?.path else { throw InstallError.helperNotFound }

        // Ensure ~/.claude exists
        let claudeDir = settingsURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: claudeDir, withIntermediateDirectories: true)

        // Read existing settings (or start fresh)
        var settings: [String: Any] = [:]
        if let data = try? Data(contentsOf: settingsURL),
           let existing = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            settings = existing

            // Backup
            let backupURL = settingsURL.deletingPathExtension()
                .appendingPathExtension("notchutils-backup.json")
            try? data.write(to: backupURL)
        }

        // Merge hooks
        var hooks = settings["hooks"] as? [String: Any] ?? [:]

        let command = hookCommand(helperPath: helperPath)

        // Stop hook — fires when Claude finishes a response
        hooks["Stop"] = [["matcher": "", "hooks": [["type": "command", "command": command("stop")]]]]

        // Notification hook — fires when Claude needs user input/permission
        hooks["Notification"] = [["matcher": "", "hooks": [["type": "command", "command": command("notification")]]]]

        settings["hooks"] = hooks

        // Write back
        let data = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys])
        do {
            try data.write(to: settingsURL, options: .atomic)
        } catch {
            throw InstallError.settingsWriteFailed(underlying: error)
        }
        return true
    }

    /// Removes NotchUtils hooks from settings.json.
    static func uninstall() throws {
        guard var data = try? Data(contentsOf: settingsURL),
              var settings = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        settings.removeValue(forKey: "hooks")
        data = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: settingsURL, options: .atomic)
    }

    // MARK: - Private

    private static func hookCommand(helperPath: String) -> (_ event: String) -> String {
        return { event in
            // The helper receives event type + session_id + cwd via env vars set by Claude Code hooks
            "\(helperPath) \(event)"
        }
    }
}
