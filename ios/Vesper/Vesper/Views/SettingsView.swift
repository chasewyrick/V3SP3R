import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @State private var keyDraft = ""
    @State private var showSaved = false
    @FocusState private var keyFocused: Bool

    private let suggestedModels = [
        "anthropic/claude-sonnet-4",
        "anthropic/claude-opus-4.6",
        "anthropic/claude-haiku-4",
        "nousresearch/hermes-4",
        "openai/gpt-4o",
    ]

    var body: some View {
        Form {
            apiKeySection
            modelSection
            voiceSection
            safetySection
            activitySection
            aboutSection
        }
        .navigationTitle("Settings")
        .scrollDismissesKeyboard(.interactively)
        .onAppear { keyDraft = app.apiKey }
        .alert("API key saved", isPresented: $showSaved) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your OpenRouter key is stored in the iOS Keychain.")
        }
    }

    // MARK: - API key

    private var apiKeySection: some View {
        Section {
            SecureField("sk-or-v1-…", text: $keyDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($keyFocused)

            Button("Save API key") {
                keyFocused = false
                app.saveAPIKey(keyDraft)
                keyDraft = app.apiKey
                showSaved = true
            }
            .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            if !app.apiKey.isEmpty {
                HStack {
                    Label("Key stored in Keychain", systemImage: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundStyle(Color.green)
                    Spacer()
                    Button("Remove", role: .destructive) {
                        app.removeAPIKey()
                        keyDraft = ""
                    }
                    .font(.caption)
                }
            }
        } header: {
            Text("OpenRouter API key")
        } footer: {
            Text("Create a key at openrouter.ai → Keys. It is sent only to OpenRouter. Model usage is billed by OpenRouter.")
        }
    }

    // MARK: - Model

    private var modelSection: some View {
        Section {
            TextField("Model ID", text: $app.model)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            ForEach(suggestedModels, id: \.self) { id in
                Button {
                    app.model = id
                } label: {
                    HStack {
                        Text(id)
                            .font(.callout.monospaced())
                            .foregroundStyle(Color.primary)
                        Spacer()
                        if app.model == id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text("Model")
        } footer: {
            Text("Any tool-calling model on OpenRouter works. Sonnet 4 is a good default; Hermes 4 is popular for agentic tool use. Type any model ID to override.")
        }
    }

    // MARK: - Voice

    private var voiceSection: some View {
        Section {
            Toggle("Speak AI replies aloud", isOn: $app.speakReplies)
            Label("Tap the mic in Chat, speak your command, then tap the mic again to send.", systemImage: "mic.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
        } header: {
            Text("Voice")
        } footer: {
            Text("Voice commands use Apple's Speech framework (on-device when available). Spoken replies use the system voice. Audio never goes to Vesper or OpenRouter for recognition.")
        }
    }

    // MARK: - Safety

    private var safetySection: some View {
        Section("How Vesper stays safe") {
            Label("Low risk reads run automatically.", systemImage: "checkmark.circle")
            Label("Medium risk changes need one approval.", systemImage: "shield.lefthalf.filled")
            Label("High risk actions need a second confirmation.", systemImage: "exclamationmark.shield")
            Label("Only /ext (the SD card) is reachable; internal and system paths are blocked.", systemImage: "lock")
            Text("Risk levels are assigned in code, not by the model. Every tool call is recorded below.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Activity

    private var activitySection: some View {
        Section("Recent activity") {
            if app.audit.isEmpty {
                Text("No tool calls yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(app.audit.prefix(12))) { entry in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(entry.tool)
                                .font(.caption.monospaced().weight(.semibold))
                            Text(entry.risk.label)
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(riskColor(entry.risk).opacity(0.16))
                                .clipShape(Capsule())
                            Spacer()
                            Text(entry.outcome)
                                .font(.caption)
                                .foregroundStyle(entry.outcome == "OK" ? Color.secondary : Color.red)
                        }
                        Text(entry.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func riskColor(_ risk: RiskLevel) -> Color {
        switch risk {
        case .low: return .secondary
        case .medium: return .orange
        case .high: return .red
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section {
            LabeledContent("App", value: "Vesper 1.0.0")
            if let url = URL(string: "https://github.com/chasewyrick/V3SP3R") {
                Link(destination: url) {
                    Label("V3SP3R on GitHub", systemImage: "link")
                }
            }
            Text("Vesper is an independent SwiftUI iOS port of V3SP3R. Bluetooth LE / RPC transport is based on FlipperHero (MIT). Use only on devices you own or are authorized to test.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } header: {
            Text("About")
        }
    }
}
