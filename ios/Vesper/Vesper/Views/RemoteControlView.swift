import SwiftUI
import FlipperKit

/// Renders the Flipper's 128×64 monochrome display frame.
struct FlipperScreenView: View {
    let frame: FlipperScreenFrame?
    let isLive: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.06, green: 0.07, blue: 0.10))
            if let frame {
                Canvas { context, size in
                    let display = frame.displaySize
                    let width = display.width
                    let height = display.height
                    let cell = min(size.width / CGFloat(width), size.height / CGFloat(height))
                    let originX = (size.width - cell * CGFloat(width)) / 2
                    let originY = (size.height - cell * CGFloat(height)) / 2
                    let screenRect = CGRect(x: originX, y: originY, width: cell * CGFloat(width), height: cell * CGFloat(height))
                    context.fill(Path(screenRect), with: .color(Color(red: 0.03, green: 0.04, blue: 0.06)))
                    let pixels = frame.pixels()
                    for y in 0..<height {
                        for x in 0..<width where pixels[y * width + x] {
                            let rect = CGRect(
                                x: originX + CGFloat(x) * cell,
                                y: originY + CGFloat(y) * cell,
                                width: cell + 0.35,
                                height: cell + 0.35
                            )
                            context.fill(Path(rect), with: .color(Color(red: 1.0, green: 0.55, blue: 0.10)))
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding(14)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: isLive ? "rectangle.dashed" : "rectangle.on.rectangle.slash")
                        .font(.title2)
                        .foregroundStyle(Color.secondary)
                    Text(isLive ? "Waiting for screen…" : "Start mirror to see the Flipper screen")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(14)
            }
        }
        .aspectRatio(2.12, contentMode: .fit)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Flipper screen mirror")
    }
}

/// Direction pad plus Back, matching the Flipper's physical buttons.
struct RemotePad: View {
    let onPress: (FlipperKey, Bool) -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Spacer()
                RemoteKeyButton(symbol: "chevron.up", label: "Up") { onPress(.up, $0) }
                Spacer()
            }
            HStack(spacing: 8) {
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
            Circle().fill(filled ? Color.accentColor : Color(.tertiarySystemBackground))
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
        .frame(width: filled ? 72 : 54, height: filled ? 72 : 54)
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
