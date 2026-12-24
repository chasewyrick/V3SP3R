import Foundation

enum BuildConfig {
    /// Optional OpenRouter key injected at build time (for example from a CI secret).
    /// Empty in normal builds, in which case the user enters the key in Settings.
    static var openRouterAPIKey: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "VesperOpenRouterAPIKey") as? String ?? ""
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
