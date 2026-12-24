import Foundation

enum BuildConfig {
    /// Optional OpenRouter key injected at build time (TestFlight CI only).
    /// Empty in normal and public unsigned builds; the user enters the key in Settings.
    static var openRouterAPIKey: String {
        BuildSecrets.openRouterAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
