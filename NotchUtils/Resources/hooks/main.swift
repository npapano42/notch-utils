/// notch-agent-hook — bundled CLI helper invoked by Claude Code hooks.
///
/// Claude Code sets environment variables before running the hook command:
///   CLAUDE_SESSION_ID   — unique session identifier
///   CLAUDE_CWD          — working directory of the Claude session
///   CLAUDE_MODEL        — model being used (may be absent in Notification hook)
///
/// Usage:  notch-agent-hook <event>
///   event: stop | notification | session_start
///
/// Writes a JSON event file to:
///   ~/Library/Application Support/NotchUtils/agent-events/<session_id>-<event>-<timestamp>.json
/// The main app watches this directory with FSEvents.

import Foundation

// MARK: - Read inputs

let args = CommandLine.arguments
guard args.count >= 2 else {
    fputs("Usage: notch-agent-hook <event>\n", stderr)
    exit(1)
}

let eventArg = args[1]
let sessionID = ProcessInfo.processInfo.environment["CLAUDE_SESSION_ID"]
    ?? ProcessInfo.processInfo.environment["CLAUDE_CODE_SESSION_ID"]
    ?? UUID().uuidString
let cwd = ProcessInfo.processInfo.environment["CLAUDE_CWD"]
    ?? ProcessInfo.processInfo.environment["CLAUDE_TOOL_USE_CWD"]
    ?? FileManager.default.currentDirectoryPath
let model = ProcessInfo.processInfo.environment["CLAUDE_MODEL"]

// MARK: - Build event payload

let timestamp = Date().timeIntervalSince1970

var payload: [String: Any] = [
    "session_id": sessionID,
    "event": eventArg,
    "cwd": cwd,
    "ts": timestamp
]
if let model {
    payload["model"] = model
}

// MARK: - Write to events directory

let eventsDir = URL(fileURLWithPath: NSHomeDirectory())
    .appendingPathComponent("Library/Application Support/NotchUtils/agent-events")

try? FileManager.default.createDirectory(at: eventsDir, withIntermediateDirectories: true)

let fileName = "\(sessionID)-\(eventArg)-\(Int(timestamp)).json"
let fileURL = eventsDir.appendingPathComponent(fileName)

do {
    let data = try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted])
    try data.write(to: fileURL)
} catch {
    fputs("notch-agent-hook: failed to write event: \(error)\n", stderr)
    exit(1)
}
