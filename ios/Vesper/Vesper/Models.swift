import Foundation

// MARK: - Risk

enum RiskLevel: Int, Comparable {
    case low = 0
    case medium = 1
    case high = 2

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
}

// MARK: - Chat transcript shown in the UI

struct ChatEntry: Identifiable, Equatable {
    enum Kind: Equatable {
        case user(String)
        case assistant(String)
        case tool(name: String, detail: String, success: Bool)
        case notice(String)
        case error(String)
    }

    let id = UUID()
    let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }
}

// MARK: - OpenRouter wire messages

struct LLMToolCall: Codable, Equatable {
    var id: String
    var type: String
    var function: LLMFunctionCall

    init(id: String, type: String = "function", function: LLMFunctionCall) {
        self.id = id
        self.type = type
        self.function = function
    }
}

struct LLMFunctionCall: Codable, Equatable {
    var name: String
    var arguments: String
}

struct LLMMessage: Codable, Equatable {
    var role: String
    var content: String?
    var toolCalls: [LLMToolCall]?
    var toolCallID: String?

    init(role: String, content: String? = nil, toolCalls: [LLMToolCall]? = nil, toolCallID: String? = nil) {
        self.role = role
        self.content = content
        self.toolCalls = toolCalls
        self.toolCallID = toolCallID
    }

    enum CodingKeys: String, CodingKey {
        case role, content
        case toolCalls = "tool_calls"
        case toolCallID = "tool_call_id"
    }
}

// MARK: - Approvals / audit

struct PendingApproval: Identifiable, Equatable {
    let id = UUID()
    let toolName: String
    let risk: RiskLevel
    let summary: String
    let arguments: String
}

struct AuditEntry: Identifiable {
    let id = UUID()
    let date: Date
    let tool: String
    let risk: RiskLevel
    let summary: String
    let outcome: String
}

struct ToolOutcome {
    let text: String
    let summary: String
    let success: Bool
}

enum ToolError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}

func normalizeOpenRouterAPIKey(_ raw: String) -> String {
    var key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    key = key.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
    key = key.replacingOccurrences(of: "\u{200B}", with: "")
    key = key.replacingOccurrences(of: "\u{FEFF}", with: "")
    if key.lowercased().hasPrefix("bearer ") {
        key = String(key.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    return key.trimmingCharacters(in: .whitespacesAndNewlines)
}

func describeError(_ error: Error) -> String {
    if let localized = error as? LocalizedError, let text = localized.errorDescription, !text.isEmpty {
        return text
    }
    return String(describing: error)
}
