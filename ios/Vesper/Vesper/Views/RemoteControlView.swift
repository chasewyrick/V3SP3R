import SwiftUI
import CoreGraphics
import FlipperKit

/// Converts a raw 128×64 Flipper frame into a crisp CGImage for fast, smooth mirroring.
private enum FlipperScreenRenderer {
    static func image(from frame: FlipperScreenFrame) -> CGImage? {
        let display = frame.displaySize
        let width = display.width
        let height = display.height
        let pixels = frame.pixels()
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for index in 0..<(width * height) {
            let offset = index * 4
            if pixels[index] {
                bytes[offset] = 255
                bytes[offset + 1] = 142
                bytes[offset + 2] = 36
            } else {
                bytes[offset] = 8
                bytes[offset + 1] = 10
                bytes[offset + 2] = 15
            }
            bytes[offset + 3] = 255
        }
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

/// Renders the Flipper's 128×64 monochrome display frame.
struct FlipperScreenView: View {
    let frame: FlipperScreenFrame?
    let isLive: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.04, green: 0.05, blue: 0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )

            if let frame, let image = FlipperScreenRenderer.image(from: frame) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .aspectRatio(
                        CGFloat(frame.displaySize.width) / CGFloat(max(1, frame.displaySize.height)),
                        contentMode: .fit
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .padding(14)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: isLive ? "rectangle.dashed" : "rectangle.on.rectangle.slash")
                        .font(.title2)
                        .foregroundStyle(Color.white.opacity(0.55))
                    Text(isLive ? "Waiting for screen…" : "Start mirror to see the Flipper screen")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .padding(14)
            }
        }
        .aspectRatio(2.12, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Flipper screen mirror")
    }
}

/// Direction pad plus Back, matching the Flipper's physical buttons.
struct RemotePad: View {
    let onPress: (FlipperKey, Bool) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Spacer()
                RemoteKeyButton(symbol: "chevron.up", label: "Up") { onPress(.up, $0) }
                Spacer()
            }
            HStack(spacing: 10) {
                RemoteKeyButton(symbol: "chevron.left", label: "Left") { onPress(.left, $0) }
                RemoteKeyButton(label: "OK", filled: true) { onPress(.ok, $0) }
                RemoteKeyButton(symbol: "chevron.right", label: "Right") { onPress(.right, $0) }
            }
            HStack {
                Spacer()
                RemoteKeyButton(symbol: "chevron.down", label: "Down") { onPress(.down, $0) }
                Spacer()
            }
            HStack {
                Spacer()
                RemoteKeyButton(symbol: "arrow.uturn.backward", label: "Back") { onPress(.back, $0) }
                Spacer()
            }
        }
    }
}

private struct RemoteKeyButton: View {
    let symbol: String?
    let label: String
    var filled: Bool = false
    let action: (Bool) -> Void

    @State private var downAt: Date?
    private static let longPressThreshold: TimeInterval = 0.45

    init(symbol: String? = nil, label: String, filled: Bool = false, action: @escaping (Bool) -> Void) {
        self.symbol = symbol
        self.label = label
        self.filled = filled
        self.action = action
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(filled ? VesperTheme.accent : VesperTheme.mutedFill)
                .overlay(
                    Circle()
                        .stroke(filled ? Color.clear : VesperTheme.stroke, lineWidth: 1)
                )
                .shadow(color: filled ? VesperTheme.accent.opacity(0.35) : .clear, radius: 8, x: 0, y: 3)
            if let symbol {
                Image(systemName: symbol)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(filled ? Color.white : Color.primary)
            } else {
                Text(label)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.white)
            }
        }
        .frame(width: filled ? 72 : 56, height: filled ? 72 : 56)
        .scaleEffect(downAt != nil ? 0.9 : 1)
        .animation(.snappy(duration: 0.15), value: downAt != nil)
        .contentShape(Circle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if downAt == nil { downAt = .now }
                }
                .onEnded { _ in
                    let held = downAt.map { Date.now.timeIntervalSince($0) } ?? 0
                    downAt = nil
                    action(held >= Self.longPressThreshold)
                }
        )
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action(false) }
    }
}
