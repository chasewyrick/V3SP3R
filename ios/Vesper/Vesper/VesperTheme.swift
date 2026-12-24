import SwiftUI
import UIKit

/// Vesper's orange design system. Colours adapt to light and dark mode.
enum VesperTheme {
    static let accent = Color(red: 1.0, green: 0.478, blue: 0.102)       // #FF7A1A
    static let accentDeep = Color(red: 0.85, green: 0.33, blue: 0.04)    // #D9540A
    static let accentSoft = Color.dynamic(light: 0xFFF0E2, dark: 0x3A2414)
    static let background = Color.dynamic(light: 0xFFF8F1, dark: 0x0F0D0B)
    static let card = Color.dynamic(light: 0xFFFFFF, dark: 0x1B1815)
    static let cardSecondary = Color.dynamic(light: 0xFFFBF6, dark: 0x221E1A)
    static let mutedFill = Color.dynamic(light: 0xF7EDE3, dark: 0x2A2520)
    static let stroke = Color.dynamic(light: 0xF0E2D5, dark: 0x342C25)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.34)
    static let warning = Color(red: 0.94, green: 0.60, blue: 0.10)
    static let danger = Color(red: 0.85, green: 0.24, blue: 0.20)
    static let shadow = Color.black.opacity(0.08)
    static let headerGradient = LinearGradient(
        colors: [accent, accentDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}

struct VesperCardHeader: View {
    let icon: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(VesperTheme.accent)
                .frame(width: 34, height: 34)
                .background(VesperTheme.accentSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.headline)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

extension View {
    func vesperPageBackground() -> some View {
        background(VesperTheme.background.ignoresSafeArea())
    }

    /// Rounded card with warm surface, hairline border and soft shadow.
    func vesperCard(
        padding: CGFloat = 14,
        radius: CGFloat = 18,
        fill: Color = VesperTheme.card
    ) -> some View {
        self
            .padding(padding)
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(VesperTheme.stroke, lineWidth: 1)
            )
            .shadow(color: VesperTheme.shadow, radius: 10, x: 0, y: 4)
    }

    /// Rounded surface without changing padding.
    func vesperSurface(radius: CGFloat = 16, fill: Color = VesperTheme.card) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(VesperTheme.stroke, lineWidth: 1)
            )
    }

    func vesperOrangeNavigation() -> some View {
        self
            .toolbarBackground(VesperTheme.accent, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
