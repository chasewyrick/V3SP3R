import SwiftUI
import FlipperKit

struct DeviceView: View {
    @EnvironmentObject private var flipper: FlipperService

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                connectionCard
                if !flipper.isConnected && !flipper.devices.isEmpty {
                    nearbyCard
                }
                if flipper.isConnected {
                    deviceInfoCard
                    remoteCard
                } else {
                    setupCard
                }
                Color.clear.frame(height: 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(VesperTheme.background.ignoresSafeArea())
        .navigationTitle("Device")
        .navigationBarTitleDisplayMode(.large)
        .vesperOrangeNavigation()
        .onAppear { flipper.prepare() }
        .onDisappear { flipper.stopScreenStream() }
        .refreshable { await flipper.refreshIfConnected() }
    }

    // MARK: - Connection

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.14))
                        .frame(width: 46, height: 46)
                    Image(systemName: statusIcon)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(statusColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle)
                        .font(.headline)
                    Text(statusDetail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            if let error = flipper.lastError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(VesperTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let hint = bluetoothHint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            connectionButton
        }
        .vesperCard(padding: 16)
    }

    @ViewBuilder
    private var connectionButton: some View {
        if flipper.isConnected {
            Button(role: .destructive) {
                Task { await flipper.disconnect() }
            } label: {
                Label("Disconnect", systemImage: "xmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(VesperTheme.danger)
            .controlSize(.large)
        } else if flipper.isScanning {
            Button {
                flipper.stopScan()
            } label: {
                Label("Stop scanning", systemImage: "stop.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(VesperTheme.accentDeep)
            .controlSize(.large)
        } else {
            Button {
                flipper.startScan()
            } label: {
                Label(flipper.isConnecting ? "Connecting…" : "Scan for Flipper", systemImage: "dot.radiowaves.left.and.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(VesperTheme.accent)
            .controlSize(.large)
            .disabled(flipper.isConnecting)
        }
    }

    private var bluetoothHint: String? {
        switch flipper.bluetoothState {
        case .poweredOff:
            return "Turn Bluetooth on in iPhone Settings, then come back here."
        case .unauthorized:
            return "Allow Bluetooth for Vesper in Settings → Privacy & Security → Bluetooth."
        case .unsupported:
            return "Bluetooth LE isn't available on this device. The Simulator can't connect to a Flipper."
        default:
            return nil
        }
    }

    private var statusIcon: String {
        if flipper.isConnected { return "checkmark.circle.fill" }
        if flipper.isConnecting { return "arrow.triangle.2.circlepath" }
        if flipper.isScanning { return "dot.radiowaves.left.and.right" }
        return "circle.dashed"
    }

    private var statusColor: Color {
        if flipper.isConnected { return VesperTheme.success }
        if flipper.isConnecting || flipper.isScanning { return VesperTheme.accent }
        return Color.secondary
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

    private var nearbyCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            VesperCardHeader(
                icon: "antenna.radiowaves.left.and.right",
                title: "Nearby Flippers",
                subtitle: "Tap your Flipper to connect"
            )
            .padding(.bottom, 6)

            if flipper.devices.isEmpty {
                Text("Looking for nearby devices…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(flipper.devices) { device in
                    Button {
                        Task { await flipper.connect(to: device) }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "dot.radiowaves.left.and.right")
                                .foregroundStyle(VesperTheme.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(device.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.primary)
                                Text("Signal \(device.rssi) dBm")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(flipper.isConnecting)

                    if device.id != flipper.devices.last?.id {
                        Divider().overlay(VesperTheme.stroke)
                    }
                }
            }
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Connected device info

    private var deviceInfoCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VesperCardHeader(
                    icon: "info.circle.fill",
                    title: "Flipper status",
                    subtitle: flipper.connectedName ?? "Connected"
                )
                Button {
                    Task { await flipper.refreshInfo() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .tint(VesperTheme.accent)
                .controlSize(.small)
                .accessibilityLabel("Refresh Flipper info")
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DeviceStatTile(icon: "cpu", label: "Firmware", value: flipper.firmwareText ?? "—")
                DeviceStatTile(icon: "battery.75percent", label: "Battery", value: flipper.batteryText ?? "—")
                DeviceStatTile(icon: "externaldrive.fill", label: "SD card", value: flipper.storageSummary ?? "—")
                DeviceStatTile(icon: "square.stack.3d.up.fill", label: "Hardware", value: flipper.hardwareText ?? "—")
            }
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Screen mirror + remote

    private var remoteCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VesperCardHeader(
                icon: "av.remote.fill",
                title: "Live screen & remote",
                subtitle: "Mirror the display and press the real buttons"
            )

            FlipperScreenView(frame: flipper.screenFrame, isLive: flipper.isScreenLive)

            HStack(spacing: 8) {
                Circle()
                    .fill(flipper.isScreenLive ? VesperTheme.success : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                Text(flipper.isScreenLive ? (flipper.screenFrame == nil ? "Starting mirror…" : "Live") : "Mirror off")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(flipper.isScreenLive ? "Stop mirror" : "Start mirror") {
                    if flipper.isScreenLive {
                        flipper.stopScreenStream()
                    } else {
                        flipper.startScreenStream()
                    }
                }
                .buttonStyle(.bordered)
                .tint(VesperTheme.accent)
                .controlSize(.small)
            }

            if let error = flipper.screenError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(VesperTheme.danger)
            }

            Divider().overlay(VesperTheme.stroke)

            HStack {
                Spacer()
                RemotePad { key, long in
                    Task { await flipper.press(key: key, long: long) }
                }
                Spacer()
            }

            Text("Tap for a short press, hold for a long press. Hold Back to leave an app.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
        }
        .vesperCard(padding: 16)
    }

    // MARK: - Setup help

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VesperCardHeader(
                icon: "sparkles",
                title: "Connect your Flipper",
                subtitle: "Three quick steps"
            )
            DeviceSetupRow(number: "1", icon: "gearshape.fill", title: "Turn Bluetooth on", detail: "On the Flipper: Main Menu → Settings → Bluetooth → ON.")
            DeviceSetupRow(number: "2", icon: "link", title: "Scan & pair", detail: "Tap Scan above, choose your Flipper and confirm the PIN on both screens.")
            DeviceSetupRow(number: "3", icon: "bubble.left.and.bubble.right.fill", title: "Talk to Vesper", detail: "Open Chat and ask for something real on your Flipper.")
            Text("No Android needed — Vesper uses the stock Flipper Bluetooth LE RPC service.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .vesperCard(padding: 16)
    }
}

private struct DeviceStatTile: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(VesperTheme.accent)
            Text(label.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.footnote.weight(.medium))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(11)
        .background(VesperTheme.mutedFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct DeviceSetupRow: View {
    let number: String
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.white)
                .frame(width: 24, height: 24)
                .background(VesperTheme.accent, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Label(title, systemImage: icon)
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
