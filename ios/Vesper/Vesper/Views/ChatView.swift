import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var flipper: FlipperService
    @FocusState private var inputFocused: Bool

    private let suggestions = [
        "What's my battery level?",
        "List my Sub-GHz captures",
        "What firmware is running?",
        "List files in /ext",
        "Show my NFC files",
    ]

    var body: some View {
        VStack(spacing: 0) {
            transcript

            if let pending = app.pendingApproval {
                ApprovalCard(
                    pending: pending,
                    onApprove: { app.approvePending() },
                    onDeny: { app.denyPending() }
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if app.chat.count <= 1 && !app.isSending && !app.isListening {
                suggestionBar
            }

            if app.isListening {
                listeningBar
            }

            composer
        }
        .background(VesperTheme.background.ignoresSafeArea())
        .navigationTitle("Vesper")
        .navigationBarTitleDisplayMode(.inline)
        .vesperOrangeNavigation()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { connectionBadge }
            ToolbarItem(placement: .topBarTrailing) {
                if app.isSending {
                    Button("Stop") { app.cancelRun() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.white)
                } else {
                    Button { app.startNewChat() } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    .foregroundStyle(Color.white)
                    .accessibilityLabel("New chat")
                }
            }
        }
        .alert("Add an OpenRouter API key", isPresented: $app.needsAPIKeyAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Open the Settings tab, paste your OpenRouter API key and tap Save.")
        }
    }

    // MARK: - Transcript

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(app.chat) { entry in
                        ChatRow(entry: entry)
                            .id(entry.id)
                    }
                    if app.isSending {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small).tint(VesperTheme.accent)
                            Text(app.pendingApproval == nil ? "Vesper is thinking…" : "Waiting for your approval…")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                        .id("typing-indicator")
                    }
                    Color.clear.frame(height: 1).id("bottom-anchor")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: app.chat.count) { _, _ in scrollToBottom(proxy) }
            .onChange(of: app.isSending) { _, _ in scrollToBottom(proxy) }
            .onChange(of: app.pendingApproval?.id) { _, _ in scrollToBottom(proxy) }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo("bottom-anchor", anchor: .bottom)
        }
    }

    // MARK: - Suggestions / voice status

    private var suggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { prompt in
                    Button {
                        inputFocused = false
                        app.ask(prompt)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(VesperTheme.accent)
                            Text(prompt)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color.primary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(VesperTheme.card, in: Capsule())
                        .overlay(Capsule().stroke(VesperTheme.stroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
        .padding(.vertical, 8)
    }

    private var listeningBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform")
                .foregroundStyle(VesperTheme.accent)
            Text("Listening… speak your command, then tap the mic to finish")
                .font(.caption.weight(.medium))
                .foregroundStyle(VesperTheme.accentDeep)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(VesperTheme.accentSoft)
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                inputFocused = false
                app.toggleVoiceInput()
            } label: {
                Image(systemName: app.isListening ? "mic.fill" : "mic")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(app.isListening ? Color.white : VesperTheme.accent)
                    .frame(width: 40, height: 40)
                    .background(app.isListening ? VesperTheme.danger : VesperTheme.accentSoft, in: Circle())
            }
            .disabled(app.isSending)
            .accessibilityLabel(app.isListening ? "Stop listening" : "Voice command")

            TextField("Ask Vesper… or tap the mic", text: $app.input, axis: .vertical)
                .lineLimit(1...5)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(VesperTheme.mutedFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(VesperTheme.stroke, lineWidth: 1)
                )
                .focused($inputFocused)
                .disabled(app.isSending || app.isListening)

            Button {
                inputFocused = false
                app.send()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 40, height: 40)
                    .background(
                        app.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || app.isSending
                            ? Color.secondary.opacity(0.4)
                            : VesperTheme.accent,
                        in: Circle()
                    )
            }
            .disabled(app.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || app.isSending)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            VesperTheme.card
                .overlay(alignment: .top) {
                    Rectangle().fill(VesperTheme.stroke).frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var connectionBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(flipper.isConnected ? Color(red: 0.42, green: 0.92, blue: 0.55) : Color.white.opacity(0.55))
                .frame(width: 8, height: 8)
            Text(flipper.isConnected ? (flipper.connectedName ?? "Connected") : "Offline")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.black.opacity(0.16), in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(flipper.isConnected ? "Flipper connected" : "Flipper offline")
    }
}

// MARK: - Chat rows

private struct ChatRow: View {
    let entry: ChatEntry

    var body: some View {
        switch entry.kind {
        case .user(let text):
            HStack {
                Spacer(minLength: 48)
                Text(text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(VesperTheme.headerGradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .foregroundStyle(Color.white)
                    .shadow(color: VesperTheme.accent.opacity(0.25), radius: 6, x: 0, y: 3)
                    .textSelection(.enabled)
            }

        case .assistant(let text):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VesperTheme.accent)
                    .frame(width: 26, height: 26)
                    .background(VesperTheme.accentSoft, in: Circle())
                Text(text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(VesperTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(VesperTheme.stroke, lineWidth: 1)
                    )
                    .shadow(color: VesperTheme.shadow, radius: 8, x: 0, y: 3)
                    .textSelection(.enabled)
                Spacer(minLength: 18)
            }

        case .tool(let name, let detail, let success):
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: success ? "wrench.and.screwdriver.fill" : "xmark.octagon.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(success ? VesperTheme.accent : VesperTheme.danger)
                    .frame(width: 26, height: 26)
                    .background((success ? VesperTheme.accent : VesperTheme.danger).opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.caption.monospaced().weight(.semibold))
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 18)
            }
            .padding(10)
            .background(VesperTheme.cardSecondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(VesperTheme.stroke, lineWidth: 1)
            )

        case .notice(let text):
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)

        case .error(let text):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(VesperTheme.danger)
                Text(text).textSelection(.enabled)
            }
            .font(.footnote)
            .foregroundStyle(VesperTheme.danger)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VesperTheme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(VesperTheme.danger.opacity(0.25), lineWidth: 1)
            )
        }
    }
}

// MARK: - Approval card

private struct ApprovalCard: View {
    let pending: PendingApproval
    let onApprove: () -> Void
    let onDeny: () -> Void

    @State private var confirmHighRisk = false

    private var riskColor: Color {
        switch pending.risk {
        case .low: return VesperTheme.success
        case .medium: return VesperTheme.warning
        case .high: return VesperTheme.danger
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: pending.risk == .high ? "exclamationmark.shield.fill" : "shield.lefthalf.filled")
                    .foregroundStyle(riskColor)
                Text("\(pending.risk.label) risk action")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(riskColor)
                Spacer()
                Text(pending.toolName)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(pending.summary)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            if !pending.arguments.isEmpty && pending.arguments != "{}" {
                ScrollView {
                    Text(pending.arguments)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 96)
                .padding(9)
                .background(VesperTheme.mutedFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if pending.risk == .high {
                Text("This can transmit, overwrite or delete on your Flipper. Approve only if you asked for it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                Button("Deny") { onDeny() }
                    .buttonStyle(.bordered)
                    .tint(Color.secondary)
                    .frame(maxWidth: .infinity)
                Button {
                    if pending.risk == .high {
                        confirmHighRisk = true
                    } else {
                        onApprove()
                    }
                } label: {
                    Text("Approve")
                        .fontWeight(.semibold)
                }
                .buttonStyle(.borderedProminent)
                .tint(riskColor)
                .frame(maxWidth: .infinity)
            }
        }
        .vesperCard(padding: 14)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(riskColor.opacity(0.45), lineWidth: 1.5)
        )
        .alert("Confirm high-risk action", isPresented: $confirmHighRisk) {
            Button("Approve", role: .destructive) { onApprove() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(pending.summary)\n\nThis action can transmit, overwrite or delete on your Flipper.")
        }
    }
}
