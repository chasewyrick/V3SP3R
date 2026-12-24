import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @State private var keyDraft = ""
    @State private var showSaved = false
    @FocusState private var keyFocused: Bool

    private let suggestedModels = [
        "nvidia/nemotron-3.5-super-vl:free",
        "scaledown/toolcall:free",
        "anthropic/claude-sonnet-4",
        "anthropic/claude-opus-4.6",
        "anthropic/claude-haiku-4",
        "nousresearch/hermes-4",
        "openai/gpt-4o",
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                apiKeyCard
                modelCard
                voiceCard
                safetyCard
                activityCard
                aboutCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(VesperTheme.background.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .vesperOrangeNavigation()
        .scrollDismissesKeyboard(.interactively)
        .onAppear { keyDraft = app.apiKey }
        .alert("API key saved", isPresented: $showSaved) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your OpenRouter key is stored in the iOS Keychain.")
        }
    }

    // MARK: - API key

    private var apiKeyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "key.fill",
                title: "OpenRouter API key",
                subtitle: app.apiKey.isEmpty ? "Required for AI chat" : "Saved in the iOS Keychain"
            )

            SecureField("sk-or-v1-…", text: $keyDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($keyFocused)
                .padding(11)
                .background(VesperTheme.mutedFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 10) {
                Button {
                    keyFocused = false
                    app.saveAPIKey(keyDraft)
                    keyDraft = app.apiKey
                    showSaved = true
                } label: {
                    Label("Save API key", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(VesperTheme.accent)
                .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if !app.apiKey.isEmpty {
                    Button(role: .destructive) {
                        app.removeAPIKey()
                        keyDraft = ""
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                    .tint(VesperTheme.danger)
                    .accessibilityLabel("Remove API key")
                }
            }

            if !app.apiKey.isEmpty {
                Label("Key active", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(VesperTheme.success)
            }

            Text("Create a key at openrouter.ai → Keys. It is sent only to OpenRouter; model usage is billed by OpenRouter.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Model

    private var modelCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "cpu",
                title: "Model",
                subtitle: "Any tool-calling model on OpenRouter"
            )

            TextField("Model ID", text: $app.model)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.subheadline.monospaced())
                .padding(11)
                .background(VesperTheme.mutedFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(spacing: 0) {
                ForEach(suggestedModels, id: \.self) { id in
                    Button {
                        app.model = id
                    } label: {
                        HStack(spacing: 8) {
                            Text(id)
                                .font(.caption.monospaced())
                                .foregroundStyle(Color.primary)
                            Spacer()
                            if app.model == id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(VesperTheme.accent)
                            }
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if id != suggestedModels.last {
                        Divider().overlay(VesperTheme.stroke)
                    }
                }
            }

            Text("Free default: Nemotron 3.5 Super VL (tools). Paid options like Claude Sonnet 4 / Opus 4.6 unlock with OpenRouter credits.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Voice

    private var voiceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "waveform",
                title: "Voice",
                subtitle: "Speak commands, hear replies"
            )

            Toggle(isOn: $app.speakReplies) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Speak AI replies aloud")
                        .font(.subheadline.weight(.medium))
                    Text("Uses the iPhone's system voice")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(VesperTheme.accent)

            Divider().overlay(VesperTheme.stroke)

            Label("Tap the mic in Chat, speak your command, then tap the mic again to send.", systemImage: "mic.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Recognition uses Apple's Speech framework (on-device when available). Audio is never sent to Vesper or OpenRouter for recognition.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Safety

    private var safetyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "lock.shield.fill",
                title: "Safety & approvals",
                subtitle: "Risk is enforced in code, not by the model"
            )

            SettingsInfoRow(icon: "checkmark.circle.fill", tint: VesperTheme.success, title: "Low risk", detail: "Reads run automatically.")
            SettingsInfoRow(icon: "shield.lefthalf.filled", tint: VesperTheme.warning, title: "Medium risk", detail: "Writes, folder creation and app launches need one approval.")
            SettingsInfoRow(icon: "exclamationmark.shield.fill", tint: VesperTheme.danger, title: "High risk", detail: "Transmit, emulate, delete, rename, BadUSB and reboot need a second confirmation.")
            SettingsInfoRow(icon: "folder.fill", tint: VesperTheme.accent, title: "SD-card only", detail: "The AI can only touch /ext/...; /int, /any and .. are blocked.")
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Activity

    private var activityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "list.bullet.rectangle",
                title: "Recent activity",
                subtitle: "Last tool calls from your Flipper"
            )

            if app.audit.isEmpty {
                Text("No tool calls yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                let recent = Array(app.audit.prefix(12))
                VStack(spacing: 0) {
                    ForEach(recent) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(entry.tool)
                                    .font(.caption.monospaced().weight(.semibold))
                                SettingsRiskBadge(risk: entry.risk)
                                Spacer()
                                Text(entry.outcome)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(entry.outcome == "OK" ? VesperTheme.success : VesperTheme.danger)
                            }
                            Text(entry.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 8)

                        if entry.id != recent.last?.id {
                            Divider().overlay(VesperTheme.stroke)
                        }
                    }
                }
            }
        }
        .vesperCard(padding: 16)
    }

    // MARK: - About

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VesperCardHeader(
                icon: "info.circle.fill",
                title: "About Vesper",
                subtitle: "Version 1.0.0 · iOS 17+"
            )

            Text("A native SwiftUI iPhone app for controlling your Flipper Zero with an AI agent over Bluetooth LE. Built for learning and authorized testing.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let url = URL(string: "https://github.com/chasewyrick/V3SP3R") {
                Link(destination: url) {
                    SettingsLinkRow(icon: "chevron.left.forwardslash.chevron.right", title: "V3SP3R on GitHub", subtitle: "Source, issues and releases")
                }
                .buttonStyle(.plain)
            }

            Text("Bluetooth LE / RPC transport is based on FlipperHero (MIT). Use Vesper only on devices you own or are explicitly authorized to test.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .vesperCard(padding: 16)
    }
}

private struct SettingsInfoRow: View {
    let icon: String
    let tint: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

private struct SettingsRiskBadge: View {
    let risk: RiskLevel

    var body: some View {
        Text(risk.label)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.16))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private var color: Color {
        switch risk {
        case .low: return Color.secondary
        case .medium: return VesperTheme.warning
        case .high: return VesperTheme.danger
        }
    }
}

private struct SettingsLinkRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(VesperTheme.accent)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
