import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var flipper: FlipperService
    @FocusState private var inputFocused: Bool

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
        .navigationTitle("Vesper")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { connectionBadge }
            ToolbarItem(placement: .topBarTrailing) {
                if app.isSending {
                    Button("Stop") { app.cancelRun() }
                } else {
                    Button { app.startNewChat() } label: {
                        Image(systemName: "square.and.pencil")
                    }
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
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(app.chat) { entry in
                        ChatRow(entry: entry)
                            .id(entry.id)
                    }
                    if app.isSending {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(app.pendingApproval == nil ? "Vesper is thinking…" : "Waiting for your approval…")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                        .id("typing-indicator")
                    }
                    Color.clear.frame(height: 1).id("bottom-anchor")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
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

    private let suggestions = [
        "What's my battery level?",
        "List my Sub-GHz captures",
        "What firmware is running?",
        "List files in /ext",
        "Show my NFC files",
    ]

    private var suggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { prompt in
                    Button {
                        inputFocused = false
                        app.ask(prompt)
                    } label: {
                        Text(prompt)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.vertical, 6)
    }

    private var listeningBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform")
                .foregroundStyle(Color.red)
            Text("Listening… speak your command, then tap the mic to finish")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color.red.opacity(0.08))
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                inputFocused = false
                app.toggleVoiceInput()
            } label: {
                Image(systemName: app.isListening ? "mic.fill" : "mic")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(app.isListening ? Color.white : Color.accentColor)
                    .frame(width: 38, height: 38)
                    .background(app.isListening ? Color.red : Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
            .disabled(app.isSending)
            .accessibilityLabel(app.isListening ? "Stop listening" : "Voice command")

            TextField("Ask Vesper… or tap the mic", text: $app.input, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.roundedBorder)
                .focused($inputFocused)
                .disabled(app.isSending)

            Button {
                inputFocused = false
                app.send()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
            }
            .disabled(app.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || app.isSending)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var connectionBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(flipper.isConnected ? Color.green : Color.secondary.opacity(0.5))
                .frame(width: 8, height: 8)
            Text(flipper.isConnected ? (flipper.connectedName ?? "Connected") : "Offline")
                .font(.caption.weight(.medium))
                .foregroundStyle(flipper.isConnected ? Color.primary : Color.secondary)
                .lineLimit(1)
        }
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
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.accentColor)
                    .foregroundStyle(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .textSelection(.enabled)
            }

        case .assistant(let text):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.tint)
                    .padding(.top, 4)
                Text(text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .textSelection(.enabled)
                Spacer(minLength: 24)
            }

        case .tool(let name, let detail, let success):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: success ? "wrench.and.screwdriver.fill" : "xmark.octagon.fill")
                    .font(.caption)
                    .foregroundStyle(success ? Color.secondary : Color.red)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.caption.monospaced().weight(.semibold))
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 24)
            }
            .padding(9)
            .background(Color(.tertiarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

        case .notice(let text):
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)

        case .error(let text):
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(text).textSelection(.enabled)
            }
            .font(.footnote)
            .foregroundStyle(Color.red)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}

// MARK: - Approval card

private struct ApprovalCard: View {
    let pending: PendingApproval
    let onApprove: () -> Void
    let onDeny: () -> Void

    @State private var confirmHighRisk = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: pending.risk == .high ? "exclamationmark.shield.fill" : "shield.lefthalf.filled")
                    .foregroundStyle(pending.risk == .high ? Color.red : Color.orange)
                Text("\(pending.risk.label) risk action")
                    .font(.caption.weight(.bold))
                Spacer()
                Text(pending.toolName)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(pending.summary)
                .font(.subheadline.weight(.semibold))

            if !pending.arguments.isEmpty && pending.arguments != "{}" {
                ScrollView {
                    Text(pending.arguments)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 96)
                .padding(8)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if pending.risk == .high {
                Text("This can transmit, overwrite or delete on your Flipper. Approve only if you asked for it.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Button("Deny") { onDeny() }
                    .buttonStyle(.bordered)
                Spacer()
                Button {
                    if pending.risk == .high {
                        confirmHighRisk = true
                    } else {
                        onApprove()
                    }
                } label: {
                    Text("Approve")
                }
                .buttonStyle(.borderedProminent)
                .tint(pending.risk == .high ? Color.red : Color.accentColor)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(pending.risk == .high ? Color.red.opacity(0.45) : Color.orange.opacity(0.45), lineWidth: 1)
        )
        .alert("Confirm high-risk action", isPresented: $confirmHighRisk) {
            Button("Approve", role: .destructive) { onApprove() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(pending.summary)\n\nThis action can transmit, overwrite or delete on your Flipper.")
        }
    }
}
