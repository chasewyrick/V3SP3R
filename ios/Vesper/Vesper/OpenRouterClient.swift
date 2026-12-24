import Foundation

/// Minimal OpenRouter (OpenAI-compatible) chat-completions client with tool calling.
struct OpenRouterClient {
    let apiKey: String
    let model: String
    var session: URLSession = .shared

    struct Completion {
        let content: String?
        let toolCalls: [LLMToolCall]
    }

    enum ClientError: LocalizedError {
        case missingAPIKey
        case badURL
        case http(Int, String)
        case malformed(String)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "No OpenRouter API key. Add one in the Settings tab."
            case .badURL:
                return "Invalid API endpoint."
            case .http(let code, let message):
                return "OpenRouter error \(code): \(message)"
            case .malformed(let why):
                return "Unexpected response from OpenRouter: \(why)"
            }
        }
    }

    func chat(messages: [LLMMessage], tools: [[String: Any]]) async throws -> Completion {
        let key = normalizeOpenRouterAPIKey(apiKey)
        guard !key.isEmpty else { throw ClientError.missingAPIKey }
        guard let url = URL(string: "https://openrouter.ai/api/v1/chat/completions") else {
            throw ClientError.badURL
        }

        let modelName = model.trimmingCharacters(in: .whitespacesAndNewlines)
        var body: [String: Any] = [
            "model": modelName.isEmpty ? "nvidia/nemotron-3.5-super-vl:free" : modelName,
            "messages": messages.map { Self.wireMessage($0) },
            "tool_choice": "auto",
        ]
        if !tools.isEmpty { body["tools"] = tools }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("https://github.com/chasewyrick/V3SP3R", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("Vesper iOS", forHTTPHeaderField: "X-Title")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ClientError.malformed("no HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = Self.errorMessage(from: data) ?? String(data: data.prefix(400), encoding: .utf8) ?? "HTTP \(http.statusCode)"
            if http.statusCode == 401 {
                throw ClientError.http(401, "Authentication failed — the Authorization header was missing or the key is invalid. Re-save your OpenRouter key in Settings. (\(message))")
            }
            throw ClientError.http(http.statusCode, message)
        }

        let decoded: APIResponse
        do {
            decoded = try JSONDecoder().decode(APIResponse.self, from: data)
        } catch {
            throw ClientError.malformed(error.localizedDescription)
        }
        if let apiError = decoded.error, let message = apiError.message, !message.isEmpty {
            throw ClientError.malformed(message)
        }
        guard let first = decoded.choices?.first else {
            throw ClientError.malformed("no choices returned")
        }

        let content = first.message.content?.trimmingCharacters(in: .whitespacesAndNewlines)
        let calls: [LLMToolCall] = (first.message.toolCalls ?? []).map { call in
            LLMToolCall(
                id: call.id,
                type: call.type ?? "function",
                function: LLMFunctionCall(name: call.function.name, arguments: call.function.arguments)
            )
        }
        return Completion(content: (content?.isEmpty ?? true) ? nil : content, toolCalls: calls)
    }

    // MARK: - Encoding helpers

    private static func wireMessage(_ message: LLMMessage) -> [String: Any] {
        var object: [String: Any] = ["role": message.role]
        if let content = message.content {
            object["content"] = content
        } else if message.role == "assistant" {
            object["content"] = NSNull()
        }
        if let calls = message.toolCalls, !calls.isEmpty {
            object["tool_calls"] = calls.map { call -> [String: Any] in
                [
                    "id": call.id,
                    "type": call.type,
                    "function": [
                        "name": call.function.name,
                        "arguments": call.function.arguments,
                    ],
                ]
            }
        }
        if let toolCallID = message.toolCallID {
            object["tool_call_id"] = toolCallID
        }
        return object
    }

    private static func errorMessage(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let error = object["error"] as? [String: Any], let message = error["message"] as? String {
            return message
        }
        if let message = object["error"] as? String { return message }
        if let message = object["message"] as? String { return message }
        return nil
    }

    // MARK: - Response DTOs

    private struct APIResponse: Decodable {
        let choices: [Choice]?
        let error: APIError?
    }

    private struct APIError: Decodable {
        let message: String?
    }

    private struct Choice: Decodable {
        let message: Message
    }

    private struct Message: Decodable {
        let content: String?
        let toolCalls: [ToolCallDTO]?

        enum CodingKeys: String, CodingKey {
            case content
            case toolCalls = "tool_calls"
        }
    }

    private struct ToolCallDTO: Decodable {
        let id: String
        let type: String?
        let function: FunctionDTO
    }

    private struct FunctionDTO: Decodable {
        let name: String
        let arguments: String
    }
}
