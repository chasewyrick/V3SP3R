import Foundation
import FlipperKit

struct ToolDefinition {
    let name: String
    let description: String
    let risk: RiskLevel
    let parameters: [String: Any]

    func openAIDefinition() -> [String: Any] {
        [
            "type": "function",
            "function": [
                "name": name,
                "description": description,
                "parameters": parameters,
            ] as [String: Any],
        ]
    }
}

/// Every capability the AI can invoke. Risk levels are decided here, in code — never by the model.
@MainActor
enum ToolCatalog {
    static let all: [ToolDefinition] = [
        ToolDefinition(
            name: "get_device_info",
            description: "Get the Flipper's firmware, hardware model, battery level and charging state.",
            risk: .low,
            parameters: schema()
        ),
        ToolDefinition(
            name: "get_storage_info",
            description: "Get total and free space for a storage path (default /ext, the SD card).",
            risk: .low,
            parameters: schema(properties: ["path": string("Storage path, usually /ext")])
        ),
        ToolDefinition(
            name: "list_directory",
            description: "List files and folders in a directory on the Flipper.",
            risk: .low,
            parameters: schema(properties: ["path": string("Absolute path, e.g. /ext/subghz")], required: ["path"])
        ),
        ToolDefinition(
            name: "read_file",
            description: "Read a text file from the Flipper (default limit 12 KB, max 48 KB).",
            risk: .low,
            parameters: schema(
                properties: [
                    "path": string("Absolute path under /ext"),
                    "max_bytes": integer("Maximum bytes to read (default 12000, max 48000)"),
                ],
                required: ["path"]
            )
        ),
        ToolDefinition(
            name: "write_file",
            description: "Create or overwrite a file on the SD card with text content (e.g. a .sub, .ir, .txt or .nfc file).",
            risk: .medium,
            parameters: schema(
                properties: [
                    "path": string("Absolute path under /ext, e.g. /ext/subghz/garage.sub"),
                    "content": string("Full text content of the file"),
                ],
                required: ["path", "content"]
            )
        ),
        ToolDefinition(
            name: "create_directory",
            description: "Create a folder (and any missing parents) on the SD card.",
            risk: .medium,
            parameters: schema(properties: ["path": string("Absolute folder path under /ext")], required: ["path"])
        ),
        ToolDefinition(
            name: "delete_path",
            description: "Delete a file or an EMPTY folder from the SD card. Cannot delete /ext itself.",
            risk: .high,
            parameters: schema(properties: ["path": string("Absolute path under /ext")], required: ["path"])
        ),
        ToolDefinition(
            name: "rename_path",
            description: "Rename or move a file or folder on the SD card.",
            risk: .high,
            parameters: schema(
                properties: [
                    "from": string("Current absolute path under /ext"),
                    "to": string("New absolute path under /ext"),
                ],
                required: ["from", "to"]
            )
        ),
        ToolDefinition(
            name: "launch_app",
            description: "Launch a Flipper app by its loader name, e.g. 'Sub-GHz', 'Infrared', 'NFC', '125 kHz RFID', 'iButton', 'Bad KB', 'Sub-GHz Remote'.",
            risk: .medium,
            parameters: schema(
                properties: [
                    "name": string("App name as shown in the Flipper app loader"),
                    "args": string("Optional arguments passed to the app"),
                ],
                required: ["name"]
            )
        ),
        ToolDefinition(
            name: "exit_app",
            description: "Close the currently running app on the Flipper (also stops an emulation or transmission).",
            risk: .low,
            parameters: schema()
        ),
        ToolDefinition(
            name: "transmit_signal",
            description: "Transmit a saved Sub-GHz (.sub) or Infrared (.ir) signal once using the Flipper.",
            risk: .high,
            parameters: schema(
                properties: [
                    "app": ["type": "string", "enum": ["subghz", "infrared"], "description": "Radio to use"],
                    "path": string("Path to a .sub or .ir file under /ext"),
                    "button": string("For infrared: button name inside the remote file (optional)"),
                    "hold_ms": integer("Button hold time in milliseconds (100-3000, default 400)"),
                ],
                required: ["app", "path"]
            )
        ),
        ToolDefinition(
            name: "emulate",
            description: "Start emulating a saved NFC, RFID or iButton credential from the SD card. It keeps running until exit_app or the user stops it.",
            risk: .high,
            parameters: schema(
                properties: [
                    "app": ["type": "string", "enum": ["nfc", "rfid", "ibutton"], "description": "Type of credential to emulate"],
                    "path": string("Path to a .nfc, .rfid or .ibtn file under /ext"),
                ],
                required: ["app", "path"]
            )
        ),
        ToolDefinition(
            name: "load_badusb",
            description: "Load a BadUSB (.txt) script from the SD card into the Bad KB app. The script is NOT started: someone must press OK on the Flipper itself to run it.",
            risk: .high,
            parameters: schema(properties: ["path": string("Path to a .txt BadUSB script under /ext")], required: ["path"])
        ),
        ToolDefinition(
            name: "press_button",
            description: "Press one of the Flipper's physical buttons remotely (for navigating the current app).",
            risk: .medium,
            parameters: schema(
                properties: [
                    "key": ["type": "string", "enum": ["up", "down", "left", "right", "ok", "back"], "description": "Button to press"],
                    "long": boolean("True for a long press, false for a short press (default)"),
                ],
                required: ["key"]
            )
        ),
        ToolDefinition(
            name: "play_alert",
            description: "Make the Flipper beep, blink its LED and vibrate so the user can find it.",
            risk: .low,
            parameters: schema()
        ),
        ToolDefinition(
            name: "reboot_flipper",
            description: "Reboot the Flipper. The Bluetooth connection drops and must be re-established.",
            risk: .high,
            parameters: schema()
        ),
    ]

    static func definition(named name: String) -> ToolDefinition? {
        all.first { $0.name == name }
    }

    /// Human-readable one-line description shown in the approval card.
    static func summary(name: String, args: [String: Any]) -> String {
        let path = ToolArgs.string(args, "path") ?? "?"
        switch name {
        case "write_file":
            let bytes = (ToolArgs.string(args, "content") ?? "").utf8.count
            return "Write \(path) (\(bytes) bytes)"
        case "create_directory":
            return "Create folder \(path)"
        case "delete_path":
            return "Delete \(path)"
        case "rename_path":
            return "Rename \(ToolArgs.string(args, "from") ?? "?") → \(ToolArgs.string(args, "to") ?? "?")"
        case "launch_app":
            let extra = ToolArgs.string(args, "args") ?? ""
            return "Launch app “\(ToolArgs.string(args, "name") ?? "?")”" + (extra.isEmpty ? "" : " with args “\(extra)”")
        case "transmit_signal":
            return "Transmit \(ToolArgs.string(args, "app") ?? "?") signal from \(path)"
        case "emulate":
            return "Emulate \(ToolArgs.string(args, "app") ?? "?") credential from \(path)"
        case "load_badusb":
            return "Load BadUSB script \(path) (you still press OK on the Flipper to run it)"
        case "press_button":
            return "Press \(ToolArgs.string(args, "key") ?? "?")" + (ToolArgs.bool(args, "long") == true ? " (long)" : "")
        case "reboot_flipper":
            return "Reboot the Flipper"
        default:
            return name
        }
    }

    // MARK: - JSON schema helpers

    private static func schema(properties: [String: Any] = [:], required: [String] = []) -> [String: Any] {
        var schema: [String: Any] = [
            "type": "object",
            "properties": properties,
            "additionalProperties": false,
        ]
        if !required.isEmpty { schema["required"] = required }
        return schema
    }

    private static func string(_ description: String) -> [String: Any] {
        ["type": "string", "description": description]
    }

    private static func integer(_ description: String) -> [String: Any] {
        ["type": "integer", "description": description]
    }

    private static func boolean(_ description: String) -> [String: Any] {
        ["type": "boolean", "description": description]
    }
}

// MARK: - Argument helpers

enum ToolArgs {
    static func parse(_ raw: String) -> [String: Any]? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [:] }
        guard let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let dictionary = object as? [String: Any] else { return nil }
        return dictionary
    }

    static func string(_ args: [String: Any], _ key: String) -> String? {
        if let value = args[key] as? String { return value }
        if let value = args[key] as? NSNumber { return value.stringValue }
        return nil
    }

    static func int(_ args: [String: Any], _ key: String) -> Int? {
        if let value = args[key] as? NSNumber { return value.intValue }
        if let value = args[key] as? String { return Int(value) }
        return nil
    }

    static func bool(_ args: [String: Any], _ key: String) -> Bool? {
        if let value = args[key] as? Bool { return value }
        if let value = args[key] as? NSNumber { return value.boolValue }
        if let value = args[key] as? String {
            return ["true", "1", "yes"].contains(value.lowercased())
        }
        return nil
    }

    static func requiredString(_ args: [String: Any], _ key: String, allowEmpty: Bool = false) throws -> String {
        guard let value = string(args, key) else {
            throw ToolError.message("Missing required argument “\(key)”.")
        }
        if !allowEmpty && value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ToolError.message("Argument “\(key)” must not be empty.")
        }
        return value
    }

    static func pretty(_ args: [String: Any]) -> String {
        guard JSONSerialization.isValidJSONObject(args),
              let data = try? JSONSerialization.data(withJSONObject: args, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
}

// MARK: - Path policy

/// The AI may only touch the SD card by default; internal/system storage stays off-limits.
enum PathPolicy {
    static func ext(_ raw: String, allowRoot: Bool = false) throws -> String {
        let normalized = try FlipperPath.normalize(raw)
        guard normalized == "/ext" || normalized.hasPrefix("/ext/") else {
            throw ToolError.message("Only SD-card paths under /ext are allowed. Got: \(raw)")
        }
        if !allowRoot && normalized == "/ext" {
            throw ToolError.message("Refusing to modify the /ext root itself.")
        }
        return normalized
    }
}
