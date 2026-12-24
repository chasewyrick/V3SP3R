import Foundation
import SwiftUI
import FlipperKit

enum AppTab: Hashable {
    case chat, device, guide, settings
}

/// App-wide state: chat transcript, OpenRouter agent loop, approval gate, audit log and settings.
@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: AppTab = .chat
    @Published var chat: [ChatEntry] = []
    @Published var input: String = ""
    @Published var isSending = false
    @Published var isListening = false
    @Published var pendingApproval: PendingApproval?
    @Published var apiKey: String = ""
    @Published var model: String = AppState.defaultModel {
        didSet { UserDefaults.standard.set(model, forKey: Self.modelKey) }
    }
    @Published var speakReplies: Bool = UserDefaults.standard.bool(forKey: "vesper.speakReplies") {
        didSet { UserDefaults.standard.set(speakReplies, forKey: "vesper.speakReplies") }
    }
    @Published var audit: [AuditEntry] = []
    @Published var needsAPIKeyAlert = false

    let flipper = FlipperService()
    private let speech = SpeechRecognizer()
    private let announcer = SpeechAnnouncer()

    private var history: [LLMMessage] = []
    private var approvalContinuations: [UUID: CheckedContinuation<Bool, Never>] = [:]
    private var runTask: Task<Void, Never>?
    private var currentRunID = UUID()

    private static let modelKey = "vesper.model"
    private static let defaultModel = "nvidia/nemotron-3.5-super-vl:free"
    private let maxSteps = 8

    private static let systemPrompt = """
    You are Vesper, an AI assistant that controls the user's Flipper Zero over Bluetooth using the provided tools.

    Rules:
    - Use tools to inspect or act on the real device. Never claim you performed an action or saw data unless a tool result confirms it.
    - If a tool reports that the Flipper is not connected, tell the user to connect it on the Device tab.
    - The app asks the user to approve every medium- and high-risk action. If the user denies an action, accept that and do not repeat it unless they explicitly ask again.
    - File paths must be absolute and under /ext (the SD card). Common folders: /ext/subghz, /ext/infrared, /ext/nfc, /ext/rfid, /ext/ibutton, /ext/apps, /ext/badusb, /ext/scripts. Use list_directory when you are unsure what exists.
    - Before transmitting or emulating, make sure the referenced file exists (list or stat it first).
    - When writing Flipper files (.sub, .ir, .nfc, .rfid, .ibtn, BadUSB .txt), produce valid content; read an existing example from the SD card first when unsure of the format.
    - Keep replies concise and practical. Help only with authorized testing on devices the user owns or has permission to test.
    """

    init() {
        let storedKey = normalizeOpenRouterAPIKey(KeychainStore.load())
        let injectedKey = normalizeOpenRouterAPIKey(BuildConfig.openRouterAPIKey)
        if !injectedKey.isEmpty {
            // A TestFlight build with a baked-in key always uses it and replaces any stale
            // or mistyped key left in the Keychain by an older build.
            apiKey = injectedKey
            if storedKey != injectedKey {
                KeychainStore.save(injectedKey)
            }
        } else {
            apiKey = storedKey
        }
        let storedModel = UserDefaults.standard.string(forKey: Self.modelKey) ?? ""
        model = storedModel.isEmpty ? Self.defaultModel : storedModel
        history = [LLMMessage(role: "system", content: Self.systemPrompt)]
        chat = [ChatEntry(.assistant("Hi, I'm Vesper. Connect your Flipper in the Device tab, then ask me to do something with it — for example “what's my battery level?” or “list my Sub-GHz captures”."))]
    }

    // MARK: - Settings

    /// Resolves the key from memory, then Keychain, then build-time injection.
    private var effectiveAPIKey: String {
        let current = normalizeOpenRouterAPIKey(apiKey)
        if !current.isEmpty { return current }
        let stored = normalizeOpenRouterAPIKey(KeychainStore.load())
        if !stored.isEmpty { return stored }
        return normalizeOpenRouterAPIKey(BuildConfig.openRouterAPIKey)
    }

    func saveAPIKey(_ value: String) {
        let trimmed = normalizeOpenRouterAPIKey(value)
        apiKey = trimmed
        KeychainStore.save(trimmed)
    }

    func removeAPIKey() {
        apiKey = ""
        KeychainStore.delete()
    }

    // MARK: - Chat lifecycle

    func startNewChat() {
        cancelRun()
        history = [LLMMessage(role: "system", content: Self.systemPrompt)]
        chat = [ChatEntry(.assistant("New conversation started. What should we do with your Flipper?"))]
    }

    func cancelRun() {
        if let pending = pendingApproval {
            pendingApproval = nil
            approvalContinuations.removeValue(forKey: pending.id)?.resume(returning: false)
        }
        stopVoiceIfNeeded()
        announcer.stop()
        currentRunID = UUID()
        runTask?.cancel()
        runTask = nil
        isSending = false
    }

    func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        guard !effectiveAPIKey.isEmpty else {
            needsAPIKeyAlert = true
            return
        }
        stopVoiceIfNeeded()
        announcer.stop()
        input = ""
        sanitizeHistoryForNewRequest()
        chat.append(ChatEntry(.user(text)))
        history.append(LLMMessage(role: "user", content: text))
        let runID = UUID()
        currentRunID = runID
        isSending = true
        runTask?.cancel()
        runTask = Task { @MainActor [weak self] in
            await self?.runAgentLoop(runID: runID)
        }
    }

    // MARK: - Voice commands

    /// Fills the composer with a suggested prompt and sends it.
    func ask(_ prompt: String) {
        guard !isSending else { return }
        input = prompt
        send()
    }

    /// Starts listening for an AI voice command, or stops and sends the transcript.
    func toggleVoiceInput() {
        if isListening {
            speech.stop()
            isListening = false
            return
        }
        guard !isSending else { return }
        announcer.stop()
        input = ""
        isListening = true
        speech.start(
            onUpdate: { [weak self] text, isFinal in
                guard let self else { return }
                if isFinal {
                    self.isListening = false
                    guard !self.isSending else { return }
                    self.input = text
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    if self.effectiveAPIKey.isEmpty {
                        self.needsAPIKeyAlert = true
                    } else {
                        self.send()
                    }
                } else if !self.isSending {
                    self.input = text
                }
            },
            onError: { [weak self] message in
                guard let self else { return }
                self.isListening = false
                self.chat.append(ChatEntry(.error("Voice input: \(message)")))
            }
        )
    }

    private func stopVoiceIfNeeded() {
        if isListening {
            speech.stop()
            isListening = false
        }
    }

    /// Removes an incomplete tool-call turn left behind by Stop / a dropped connection,
    /// so the next OpenRouter request always has valid assistant-tool / tool-result pairs.
    private func sanitizeHistoryForNewRequest() {
        while let last = history.last {
            if last.role == "tool" {
                history.removeLast()
                continue
            }
            if last.role == "assistant", let calls = last.toolCalls, !calls.isEmpty {
                history.removeLast()
                continue
            }
            break
        }
    }

    // MARK: - Approvals

    func approvePending() {
        guard let pending = pendingApproval else { return }
        pendingApproval = nil
        approvalContinuations.removeValue(forKey: pending.id)?.resume(returning: true)
    }

    func denyPending() {
        guard let pending = pendingApproval else { return }
        pendingApproval = nil
        approvalContinuations.removeValue(forKey: pending.id)?.resume(returning: false)
    }

    private func requestApproval(_ approval: PendingApproval) async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            approvalContinuations[approval.id] = continuation
            pendingApproval = approval
        }
    }

    // MARK: - Agent loop

    private func runAgentLoop(runID: UUID) async {
        defer {
            if currentRunID == runID {
                isSending = false
                runTask = nil
            }
        }
        let toolSchemas = ToolCatalog.all.map { $0.openAIDefinition() }

        for _ in 0..<maxSteps {
            if Task.isCancelled { return }
            let completion: OpenRouterClient.Completion
            do {
                completion = try await chatCompletion(messages: history, tools: toolSchemas)
            } catch {
                if Task.isCancelled || isCancellation(error) { return }
                chat.append(ChatEntry(.error(describeError(error))))
                return
            }
            if Task.isCancelled { return }

            var assistant = LLMMessage(role: "assistant", content: completion.content)
            if !completion.toolCalls.isEmpty {
                assistant.toolCalls = completion.toolCalls
            }
            history.append(assistant)

            if let text = completion.content, !text.isEmpty {
                chat.append(ChatEntry(.assistant(text)))
                if completion.toolCalls.isEmpty && speakReplies {
                    announcer.speak(text)
                }
            }
            if completion.toolCalls.isEmpty { return }

            for call in completion.toolCalls {
                if Task.isCancelled { return }
                let outcome = await handleToolCall(call)
                if Task.isCancelled { return }
                history.append(LLMMessage(role: "tool", content: outcome.text, toolCallID: call.id))
                chat.append(ChatEntry(.tool(name: call.function.name, detail: outcome.summary, success: outcome.success)))
            }
        }
        chat.append(ChatEntry(.notice("Stopped after \(maxSteps) steps. Tell Vesper to continue if needed.")))
    }

    /// Sends one chat completion, automatically recovering from auth, credit, rate-limit
    /// and provider errors by retrying with the injected key and the tested free models.
    private func chatCompletion(messages: [LLMMessage], tools: [[String: Any]]) async throws -> OpenRouterClient.Completion {
        var candidates: [String] = []
        let current = model.trimmingCharacters(in: .whitespacesAndNewlines)
        if !current.isEmpty { candidates.append(current) }
        for fallback in ["nvidia/nemotron-3.5-super-vl:free", "scaledown/toolcall:free"] where !candidates.contains(fallback) {
            candidates.append(fallback)
        }

        var lastError: Error?
        for candidate in candidates {
            if Task.isCancelled { throw CancellationError() }
            var key = effectiveAPIKey
            var triedInjectedKey = false

            while true {
                if Task.isCancelled { throw CancellationError() }
                let client = OpenRouterClient(apiKey: key, model: candidate)
                do {
                    let completion = try await client.chat(messages: messages, tools: tools)
                    if candidate != model {
                        model = candidate
                        chat.append(ChatEntry(.notice("Switched to \(candidate) so chat keeps working.")))
                    }
                    return completion
                } catch {
                    lastError = error
                    if !triedInjectedKey,
                       case OpenRouterClient.ClientError.http(let code, _) = error,
                       code == 401 {
                        let injected = normalizeOpenRouterAPIKey(BuildConfig.openRouterAPIKey)
                        if !injected.isEmpty && injected != key {
                            triedInjectedKey = true
                            apiKey = injected
                            KeychainStore.save(injected)
                            key = injected
                            continue
                        }
                    }
                    break
                }
            }
        }
        throw lastError ?? OpenRouterClient.ClientError.malformed("No model available")
    }

    private func handleToolCall(_ call: LLMToolCall) async -> ToolOutcome {
        let name = call.function.name
        guard let definition = ToolCatalog.definition(named: name) else {
            return ToolOutcome(text: "Error: unknown tool '\(name)'.", summary: "Unknown tool", success: false)
        }
        guard let args = ToolArgs.parse(call.function.arguments) else {
            let preview = String(call.function.arguments.prefix(200))
            return ToolOutcome(text: "Error: tool arguments were not valid JSON: \(preview)", summary: "Invalid arguments", success: false)
        }
        let summary = ToolCatalog.summary(name: name, args: args)

        if definition.risk > .low {
            var shown = ToolArgs.pretty(args)
            if shown.count > 700 {
                shown = String(shown.prefix(700)) + "\n… (truncated)"
            }
            let approval = PendingApproval(toolName: name, risk: definition.risk, summary: summary, arguments: shown)
            let approved = await requestApproval(approval)
            if !approved {
                recordAudit(tool: name, risk: definition.risk, summary: summary, outcome: "Denied")
                return ToolOutcome(
                    text: "The user denied this action. Do not repeat it unless the user explicitly asks.",
                    summary: "Denied — \(summary)",
                    success: false
                )
            }
        }

        let outcome = await executeTool(name: name, args: args)
        recordAudit(tool: name, risk: definition.risk, summary: summary, outcome: outcome.success ? "OK" : "Failed")
        return outcome
    }

    private func recordAudit(tool: String, risk: RiskLevel, summary: String, outcome: String) {
        audit.insert(AuditEntry(date: Date(), tool: tool, risk: risk, summary: summary, outcome: outcome), at: 0)
        if audit.count > 100 { audit.removeLast(audit.count - 100) }
    }

    private func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let urlError = error as? URLError, urlError.code == .cancelled { return true }
        return false
    }

    // MARK: - Tool execution

    private func executeTool(name: String, args: [String: Any]) async -> ToolOutcome {
        guard flipper.isConnected, let client = flipper.activeClient else {
            return ToolOutcome(
                text: "Error: the Flipper is not connected. Ask the user to connect it in the Device tab.",
                summary: "Flipper not connected",
                success: false
            )
        }
        do {
            switch name {
            case "get_device_info":
                let info = try await client.deviceInfo()
                let power = try await client.powerInfo()
                var lines = info.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
                lines += power.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
                return ToolOutcome(text: lines.joined(separator: "\n"), summary: "Read device and battery info", success: true)

            case "get_storage_info":
                let raw = ToolArgs.string(args, "path") ?? "/ext"
                let path = try PathPolicy.ext(raw, allowRoot: true)
                let info = try await client.storageInfo(path: path)
                let free = FlipperService.formatBytes(info.freeSpace)
                let total = FlipperService.formatBytes(info.totalSpace)
                return ToolOutcome(
                    text: "\(path): \(free) free of \(total) (\(info.freeSpace) free / \(info.totalSpace) total bytes).",
                    summary: "Checked storage (\(free) free)",
                    success: true
                )

            case "list_directory":
                let raw = try ToolArgs.requiredString(args, "path")
                let path = try PathPolicy.ext(raw, allowRoot: true)
                let entries = try await client.list(path: path)
                let lines = entries.map { entry -> String in
                    entry.isDirectory ? "[dir]  \(entry.name)/" : "[file] \(entry.name) (\(entry.size) bytes)"
                }
                let text = lines.isEmpty ? "(empty directory)" : "\(path):\n" + lines.joined(separator: "\n")
                return ToolOutcome(text: text, summary: "Listed \(path) (\(entries.count) items)", success: true)

            case "read_file":
                let raw = try ToolArgs.requiredString(args, "path")
                let path = try PathPolicy.ext(raw)
                let requested = ToolArgs.int(args, "max_bytes") ?? 12000
                let limit = min(max(requested, 256), 48000)
                let data = try await client.read(path: path, maxBytes: limit)
                if let text = String(data: data, encoding: .utf8), !text.isEmpty {
                    return ToolOutcome(text: text, summary: "Read \(data.count) bytes from \(path)", success: true)
                }
                let shown = data.prefix(2048)
                let hex = shown.map { String(format: "%02x", $0) }.joined()
                return ToolOutcome(
                    text: "Binary file (\(data.count) bytes). First \(shown.count) bytes in hex: \(hex)",
                    summary: "Read binary \(path) (\(data.count) bytes)",
                    success: true
                )

            case "write_file":
                let raw = try ToolArgs.requiredString(args, "path")
                let path = try PathPolicy.ext(raw)
                let content = try ToolArgs.requiredString(args, "content", allowEmpty: true)
                let data = Data(content.utf8)
                guard data.count <= 262_144 else {
                    throw ToolError.message("Content is too large (\(data.count) bytes). The maximum write size is 262144 bytes.")
                }
                try await client.write(path: path, data: data)
                return ToolOutcome(text: "Wrote \(data.count) bytes to \(path).", summary: "Wrote \(path) (\(data.count) bytes)", success: true)

            case "create_directory":
                let raw = try ToolArgs.requiredString(args, "path")
                let path = try PathPolicy.ext(raw)
                try await client.makeDirectories(path: path)
                return ToolOutcome(text: "Created folder \(path).", summary: "Created \(path)", success: true)

            case "delete_path":
                let raw = try ToolArgs.requiredString(args, "path")
                let path = try PathPolicy.ext(raw)
                try await client.delete(path: path, recursive: false)
                return ToolOutcome(text: "Deleted \(path).", summary: "Deleted \(path)", success: true)

            case "rename_path":
                let from = try PathPolicy.ext(try ToolArgs.requiredString(args, "from"))
                let to = try PathPolicy.ext(try ToolArgs.requiredString(args, "to"))
                try await client.rename(from: from, to: to)
                return ToolOutcome(text: "Renamed \(from) to \(to).", summary: "Renamed \(from) → \(to)", success: true)

            case "launch_app":
                let appName = try ToolArgs.requiredString(args, "name")
                let appArgs = ToolArgs.string(args, "args") ?? ""
                try await client.startApp(name: appName, args: appArgs)
                return ToolOutcome(text: "Launched \(appName).", summary: "Launched \(appName)", success: true)

            case "exit_app":
                try await client.exitApp()
                return ToolOutcome(text: "Closed the running app.", summary: "Closed running app", success: true)

            case "transmit_signal":
                let appKey = (ToolArgs.string(args, "app") ?? "").lowercased()
                let app: FlipperApp
                switch appKey {
                case "subghz", "sub-ghz", "sub_ghz": app = .subGhz
                case "infrared", "ir": app = .infrared
                default: throw ToolError.message("Argument “app” must be 'subghz' or 'infrared'.")
                }
                let path = try PathPolicy.ext(try ToolArgs.requiredString(args, "path"))
                let button = ToolArgs.string(args, "button") ?? ""
                let holdMs = min(max(ToolArgs.int(args, "hold_ms") ?? 400, 100), 3000)
                try await client.transmitOnce(app, path: path, button: button, hold: .milliseconds(holdMs))
                return ToolOutcome(text: "Transmitted \(app.rawValue) signal from \(path).", summary: "Transmitted \(path)", success: true)

            case "emulate":
                let appKey = (ToolArgs.string(args, "app") ?? "").lowercased()
                let app: FlipperApp
                switch appKey {
                case "nfc": app = .nfc
                case "rfid", "125khz rfid", "125 khz rfid": app = .rfid
                case "ibutton", "i-button": app = .iButton
                default: throw ToolError.message("Argument “app” must be 'nfc', 'rfid' or 'ibutton'.")
                }
                let path = try PathPolicy.ext(try ToolArgs.requiredString(args, "path"))
                try await client.emulate(app, path: path)
                return ToolOutcome(
                    text: "Emulating \(app.rawValue) from \(path). It runs until exit_app is called or the user stops it on the Flipper.",
                    summary: "Emulating \(path)",
                    success: true
                )

            case "load_badusb":
                let path = try PathPolicy.ext(try ToolArgs.requiredString(args, "path"))
                try await client.loadBadKeyboardScript(path: path)
                return ToolOutcome(
                    text: "Loaded \(path) into Bad KB. The script is not running: press OK on the Flipper itself to start it.",
                    summary: "Loaded BadUSB script \(path)",
                    success: true
                )

            case "press_button":
                let keyName = (ToolArgs.string(args, "key") ?? "").lowercased()
                let key: FlipperKey
                switch keyName {
                case "up": key = .up
                case "down": key = .down
                case "left": key = .left
                case "right": key = .right
                case "ok": key = .ok
                case "back": key = .back
                default: throw ToolError.message("Argument “key” must be up, down, left, right, ok or back.")
                }
                let isLong = ToolArgs.bool(args, "long") ?? false
                try await client.press(key, long: isLong)
                return ToolOutcome(text: "Pressed \(keyName)\(isLong ? " (long)" : "").", summary: "Pressed \(keyName) button", success: true)

            case "play_alert":
                try await client.playAlert()
                return ToolOutcome(text: "Played alert on the Flipper.", summary: "Played alert", success: true)

            case "reboot_flipper":
                try await client.reboot()
                return ToolOutcome(text: "Rebooting the Flipper. Bluetooth will reconnect when it is back.", summary: "Rebooted the Flipper", success: true)

            default:
                throw ToolError.message("Unknown tool '\(name)'.")
            }
        } catch {
            if isCancellation(error) {
                return ToolOutcome(text: "Cancelled.", summary: "Cancelled", success: false)
            }
            let message = describeError(error)
            return ToolOutcome(text: "Error: \(message)", summary: message, success: false)
        }
    }
}
