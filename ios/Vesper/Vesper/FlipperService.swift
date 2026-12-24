import Foundation
import FlipperKit

/// Owns the Bluetooth link to the Flipper and publishes connection/device state to SwiftUI.
@MainActor
final class FlipperService: ObservableObject {
    @Published var bluetoothState: BLEStatus = .unknown
    @Published var devices: [DiscoveredFlipper] = []
    @Published var isScanning = false
    @Published var isConnecting = false
    @Published var isConnected = false
    @Published var connectedName: String?
    @Published var statusMessage: String?
    @Published var lastError: String?
    @Published var deviceInfo: [String: String] = [:]
    @Published var powerInfo: [String: String] = [:]
    @Published var storageSummary: String?
    @Published var screenFrame: FlipperScreenFrame?
    @Published var isScreenLive = false
    @Published var screenError: String?

    private var ble: FlipperBLE?
    private var rpc: FlipperRPCClient?
    private var devicesTask: Task<Void, Never>?
    private var statusTask: Task<Void, Never>?
    private var closedTask: Task<Void, Never>?
    private var scanTimeoutTask: Task<Void, Never>?
    private var screenTask: Task<Void, Never>?

    /// The active RPC client, used by the tool executor in `AppState`.
    var activeClient: FlipperRPCClient? { rpc }

    // MARK: - Setup / scanning

    /// Creates the CoreBluetooth manager early so we know the Bluetooth authorization state.
    func prepare() {
        _ = ensureBLE()
    }

    @discardableResult
    private func ensureBLE() -> FlipperBLE {
        if let ble { return ble }
        let manager = FlipperBLE()
        ble = manager
        devicesTask = Task { @MainActor [weak self] in
            for await list in manager.devices {
                guard let self else { break }
                self.devices = list
            }
        }
        statusTask = Task { @MainActor [weak self] in
            for await status in manager.status {
                guard let self else { break }
                self.bluetoothState = status
                if status == .ready {
                    self.lastError = nil
                } else {
                    if self.isScanning {
                        self.scanTimeoutTask?.cancel()
                        self.scanTimeoutTask = nil
                        manager.stopScan()
                        self.isScanning = false
                    }
                    if self.statusMessage?.hasPrefix("Scanning") == true {
                        self.statusMessage = nil
                    }
                }
            }
        }
        return manager
    }

    func startScan() {
        switch bluetoothState {
        case .poweredOff:
            lastError = "Bluetooth is off. Turn it on in iPhone Settings."
            return
        case .unauthorized:
            lastError = "Bluetooth permission is denied. Allow Vesper in Settings → Privacy & Security → Bluetooth."
            return
        case .unsupported:
            lastError = "Bluetooth LE is not available on this device."
            return
        default:
            break
        }
        let manager = ensureBLE()
        guard !isConnecting, !isConnected else { return }
        lastError = nil
        devices = []
        isScanning = true
        statusMessage = "Scanning for Flipper Zero…"
        manager.startScan()
        scanTimeoutTask?.cancel()
        scanTimeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled, let self, self.isScanning else { return }
            self.stopScan()
        }
    }

    func stopScan() {
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        ble?.stopScan()
        isScanning = false
        if !isConnected && !isConnecting { statusMessage = nil }
    }

    // MARK: - Connect / disconnect

    func connect(to device: DiscoveredFlipper) async {
        guard !isConnecting, !isConnected else { return }
        let manager = ensureBLE()
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        manager.stopScan()
        isScanning = false
        isConnecting = true
        lastError = nil
        screenFrame = nil
        screenError = nil
        isScreenLive = false
        statusMessage = "Connecting to \(device.name)…"
        do {
            let transport = try await manager.connect(to: device.id)
            let client = FlipperRPCClient(transport: transport)
            await client.start()
            try await client.ping()
            rpc = client
            connectedName = device.name
            isConnected = true
            isConnecting = false
            statusMessage = "Connected to \(device.name)"
            closedTask?.cancel()
            closedTask = Task { @MainActor [weak self] in
                for await _ in client.closed {
                    guard let self else { break }
                    if self.rpc === client { self.connectionLost() }
                    break
                }
            }
            await refreshInfo()
        } catch {
            isConnecting = false
            isConnected = false
            rpc = nil
            connectedName = nil
            lastError = describeError(error)
            statusMessage = "Could not connect"
            manager.disconnect()
        }
    }

    func disconnect() async {
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        closedTask?.cancel()
        closedTask = nil
        stopScreenStream()
        let client = rpc
        rpc = nil
        if let client { await client.stop() }
        ble?.disconnect()
        isConnected = false
        isConnecting = false
        isScanning = false
        connectedName = nil
        deviceInfo = [:]
        powerInfo = [:]
        storageSummary = nil
        statusMessage = "Disconnected"
        lastError = nil
    }

    private func connectionLost() {
        closedTask = nil
        stopScreenStream()
        rpc = nil
        isConnected = false
        isConnecting = false
        connectedName = nil
        deviceInfo = [:]
        powerInfo = [:]
        storageSummary = nil
        statusMessage = "Flipper disconnected"
        ble?.disconnect()
    }

    /// Async-safe wrapper for SwiftUI's `.refreshable` action.
    func refreshIfConnected() async {
        if isConnected { await refreshInfo() }
    }

    // MARK: - Screen mirror and remote buttons

    /// Starts streaming the Flipper's display frames until stopped or disconnected.
    func startScreenStream() {
        guard isConnected, let rpc, screenTask == nil else { return }
        screenFrame = nil
        screenError = nil
        screenTask = Task { @MainActor [weak self] in
            let frames = await rpc.screenFrames()
            do {
                try await rpc.acquireScreenStream()
            } catch {
                self?.screenError = "Screen mirror failed: \(describeError(error))"
                self?.isScreenLive = false
                self?.screenTask = nil
                return
            }
            self?.isScreenLive = true
            for await frame in frames {
                if Task.isCancelled { break }
                self?.screenFrame = frame
            }
            await rpc.releaseScreenStream()
            self?.isScreenLive = false
            self?.screenTask = nil
        }
    }

    func stopScreenStream() {
        screenTask?.cancel()
        screenTask = nil
        isScreenLive = false
        screenFrame = nil
        screenError = nil
    }

    func press(_ key: FlipperKey, long: Bool = false) async {
        guard isConnected, let rpc else { return }
        do {
            try await rpc.press(key, long: long)
            screenError = nil
        } catch {
            screenError = describeError(error)
        }
    }

    // MARK: - Device info

    func refreshInfo() async {
        guard let rpc else { return }
        lastError = nil
        do {
            deviceInfo = try await rpc.deviceInfo()
        } catch {
            lastError = describeError(error)
        }
        if let power = try? await rpc.powerInfo() {
            powerInfo = power
        }
        if let storage = try? await rpc.storageInfo(path: "/ext") {
            storageSummary = "\(Self.formatBytes(storage.freeSpace)) free of \(Self.formatBytes(storage.totalSpace))"
        }
    }

    var batteryText: String? {
        let level = powerInfo["charge_level"] ?? powerInfo["charge.level"]
        guard let level, !level.isEmpty else { return nil }
        let state = powerInfo["charge_state"] ?? powerInfo["charge.state"]
        if let state, !state.isEmpty, state != "discharging" {
            return "\(level)% (\(state))"
        }
        return "\(level)%"
    }

    var firmwareText: String? {
        for key in ["firmware.version", "firmware_version", "firmware"] {
            if let value = deviceInfo[key], !value.isEmpty { return value }
        }
        return nil
    }

    var hardwareText: String? {
        for key in ["hardware.model", "hardware_model", "hardware"] {
            if let value = deviceInfo[key], !value.isEmpty { return value }
        }
        return nil
    }

    static func formatBytes(_ bytes: UInt64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(clamping: bytes))
    }
}
