import SwiftUI
import FlipperKit

struct DeviceView: View {
    @EnvironmentObject private var flipper: FlipperService

    var body: some View {
        List {
            connectionSection
            if !flipper.isConnected && !flipper.devices.isEmpty {
                nearbySection
            }
            if flipper.isConnected {
                deviceSection
                remoteSection
            } else {
                setupSection
            }
        }
        .navigationTitle("Device")
        .onAppear { flipper.prepare() }
        .onDisappear { flipper.stopScreenStream() }
        .refreshable { await flipper.refreshIfConnected() }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: statusIcon)
                    .font(.title2)
                    .foregroundStyle(statusColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle)
                        .font(.headline)
                    Text(statusDetail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                connectionButton
            }

            if let error = flipper.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.red)
            }

            bluetoothHint
        } header: {
            Text("Connection")
        }
    }

    @ViewBuilder
    private var connectionButton: some View {
        if flipper.isConnected {
            Button("Disconnect", role: .destructive) {
                Task { await flipper.disconnect() }
            }
            .buttonStyle(.bordered)
        } else if flipper.isScanning {
            Button("Stop") { flipper.stopScan() }
                .buttonStyle(.bordered)
        } else {
            Button("Scan") { flipper.startScan() }
                .buttonStyle(.borderedProminent)
                .disabled(flipper.isConnecting)
        }
    }

    @ViewBuilder
    private var bluetoothHint: some View {
        if flipper.bluetoothState == .poweredOff {
            Text("Turn Bluetooth on in iPhone Settings, then come back here.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if flipper.bluetoothState == .unauthorized {
            Text("Allow Bluetooth for Vesper in iPhone Settings → Privacy & Security → Bluetooth.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if flipper.bluetoothState == .unsupported {
            Text("This device has no Bluetooth LE. The iOS Simulator cannot connect to a Flipper — use a real iPhone.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var statusIcon: String {
        if flipper.isConnected { return "checkmark.circle.fill" }
        if flipper.isConnecting { return "arrow.triangle.2.circlepath" }
        if flipper.isScanning { return "dot.radiowaves.left.and.right" }
        return "circle.dashed"
    }

    private var statusColor: Color {
        if flipper.isConnected { return .green }
        if flipper.isConnecting || flipper.isScanning { return .orange }
        return .secondary
    }

    private var statusTitle: String {
        if flipper.isConnected { return flipper.connectedName ?? "Flipper Zero" }
        if flipper.isConnecting { return "Connecting…" }
        if flipper.isScanning { return "Scanning…" }
        return "Not connected"
    }

    private var statusDetail: String {
        if flipper.isConnected { return "Bluetooth LE connected" }
        if flipper.isConnecting { return "Confirm the PIN shown on the Flipper if asked" }
        if flipper.isScanning { return "Looking for nearby Flipper Zero devices" }
        if let message = flipper.statusMessage, !message.isEmpty { return message }
        switch flipper.bluetoothState {
        case .ready: return "Bluetooth ready"
        case .poweredOff: return "Bluetooth is turned off"
        case .unauthorized: return "Bluetooth permission denied"
        case .unsupported: return "Bluetooth LE unsupported"
        case .unknown: return "Waiting for Bluetooth…"
        }
    }

    // MARK: - Nearby devices

    private var nearbySection: some View {
        Section {
            ForEach(flipper.devices) { device in
                Button {
                    Task { await flipper.connect(to: device) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(device.name)
                                .font(.body.weight(.medium))
                                .foregroundStyle(Color.primary)
                            Text("Signal \(device.rssi) dBm")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.secondary.opacity(0.6))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(flipper.isConnecting)
            }
        } header: {
            Text("Nearby Flippers")
        } footer: {
            Text("Tap your Flipper to connect. The first pairing may show a PIN on the Flipper; enter it on the iPhone when prompted.")
        }
    }

    // MARK: - Connected device

    private var deviceSection: some View {
        Group {
            Section("Flipper") {
                LabeledContent("Firmware") { Text(flipper.firmwareText ?? "—") }
                LabeledContent("Hardware") { Text(flipper.hardwareText ?? "—") }
                LabeledContent("Battery") { Text(flipper.batteryText ?? "—") }
                LabeledContent("SD card (/ext)") { Text(flipper.storageSummary ?? "—") }
                Button {
                    Task { await flipper.refreshInfo() }
                } label: {
                    Label("Refresh info", systemImage: "arrow.clockwise")
                }
            }

            Section {
                Text("The AI can read and write files under /ext and run Flipper apps. Transmitting, emulating, deleting, renaming, overwriting files, BadUSB and rebooting all wait for your approval in Chat.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Screen mirror + remote

    private var remoteSection: some View {
        Group {
            Section {
                FlipperScreenView(frame: flipper.screenFrame, isLive: flipper.isScreenLive)
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))

                HStack(spacing: 8) {
                    Circle()
                        .fill(flipper.isScreenLive ? Color.green : Color.secondary.opacity(0.5))
                        .frame(width: 8, height: 8)
                    Text(flipper.isScreenLive ? (flipper.screenFrame == nil ? "Starting mirror…" : "Live screen mirror") : "Screen mirror off")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(flipper.isScreenLive ? "Stop" : "Start mirror") {
                        if flipper.isScreenLive {
                            flipper.stopScreenStream()
                        } else {
                            flipper.startScreenStream()
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                if let error = flipper.screenError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                }
            } header: {
                Text("Flipper screen")
            } footer: {
                Text("Mirrors the Flipper's 128 × 64 display while connected. Mirroring stops when you leave this tab.")
            }

            Section {
                HStack {
                    Spacer()
                    RemotePad { key, long in
                        Task { await flipper.press(key, long: long) }
                    }
                    Spacer()
                }
                .padding(.vertical, 8)

                Text("Tap for a short press, hold for a long press. Hold Back to leave an app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Remote buttons")
            }
        }
    }

    // MARK: - Setup help

    private var setupSection: some View {
        Section("Setup") {
            Label("On the Flipper: Settings → Bluetooth → ON.", systemImage: "1.circle")
            Label("Keep the Flipper within about a meter of your iPhone.", systemImage: "2.circle")
            Label("Tap Scan above, pick your Flipper and confirm the pairing PIN.", systemImage: "3.circle")
            Text("No Android phone needed — Vesper talks to your Flipper over Bluetooth LE.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
