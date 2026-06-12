import Foundation
import SwiftUI

// MARK: - Agent session status

enum AgentStatus: String, Equatable, Hashable {
    case running   // actively processing
    case waiting   // awaiting user input or permission
    case done      // finished last turn
    case error     // crashed / hook reported error

    var label: String {
        switch self {
        case .running: "Running"
        case .waiting: "Waiting"
        case .done: "Done"
        case .error: "Error"
        }
    }

    var color: Color {
        switch self {
        case .running: .green
        case .waiting: .yellow
        case .done: Color.white.opacity(0.5)
        case .error: .red
        }
    }

    var icon: String {
        switch self {
        case .running: "circle.fill"
        case .waiting: "circle.dashed"
        case .done: "checkmark.circle.fill"
        case .error: "exclamationmark.circle.fill"
        }
    }
}

// MARK: - Session model

struct AgentSession: Identifiable, Equatable {
    let id: String              // Claude session ID
    var project: String         // derived from cwd / project path
    var status: AgentStatus
    var model: String?
    var lastActivity: Date
    var workingDirectory: String?

    // Usage — accumulated from JSONL
    var inputTokens: Int = 0
    var outputTokens: Int = 0
    var cacheReadTokens: Int = 0
    var cacheWriteTokens: Int = 0

    var totalTokens: Int { inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens }
}

// MARK: - Hook event (written by the bundled helper)

struct HookEvent: Decodable {
    let sessionID: String
    let event: HookEventType
    let cwd: String
    let timestamp: Date
    let model: String?

    enum CodingKeys: String, CodingKey {
        case sessionID = "session_id"
        case event
        case cwd
        case timestamp = "ts"
        case model
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sessionID = try c.decode(String.self, forKey: .sessionID)
        event = try c.decode(HookEventType.self, forKey: .event)
        cwd = try c.decode(String.self, forKey: .cwd)
        let ts = try c.decode(Double.self, forKey: .timestamp)
        timestamp = Date(timeIntervalSince1970: ts)
        model = try c.decodeIfPresent(String.self, forKey: .model)
    }

    init(sessionID: String, event: HookEventType, cwd: String, timestamp: Date = Date(), model: String? = nil) {
        self.sessionID = sessionID
        self.event = event
        self.cwd = cwd
        self.timestamp = timestamp
        self.model = model
    }
}

enum HookEventType: String, Decodable {
    case sessionStart = "session_start"
    case stop
    case notification
}
