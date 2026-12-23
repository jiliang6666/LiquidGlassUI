import SwiftUI

/// Circular floating glass action button (e.g., compose, scroll-to-top, quick add).
public struct LGFloatingActionButton: View {
    public let systemImage: String
    public let label: String
    public var size: CGFloat
    public var tone: LGFloatingGlassTone
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public let action: () -> Void

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        systemImage: String,
        label: String,
        size: CGFloat = 44,
        tone: LGFloatingGlassTone = .chrome,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.label = label
        self.size = size
        self.tone = tone
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.action = action
    }

    public var body: some View {
        let effectiveTint = tint ?? overrides.tint
        let effectiveRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let iconFontSize = min(size * 0.68, config.scaledFont(size * 0.42))
        let shadowColor = Color.black.opacity((theme.isDark ? 0.34 : 0.14) * config.shadowIntensity)

        return LGFocusButton(
            cornerRadius: effectiveRadius ?? (size / 2),
            accessibilityText: label,
            interaction: .card,
            scalesCornerRadius: false,
            action: action
        ) { _ in
            let icon = Image(systemName: systemImage)
                .font(.system(size: iconFontSize, weight: .semibold))
                .foregroundStyle(tone == .darkOverlay ? .white : (effectiveTint ?? theme.accent))
                .frame(width: size, height: size)
            if let r = effectiveRadius {
                let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                icon
                    .lgFloatingGlass(in: shape, tone: tone, tint: effectiveTint, interactive: true)
                    .shadow(color: shadowColor, radius: 12, y: 5)
                    .contentShape(shape)
            } else {
                icon
                    .lgFloatingGlass(in: Circle(), tone: tone, tint: effectiveTint, interactive: true)
                    .shadow(color: shadowColor, radius: 12, y: 5)
                    .contentShape(Circle())
            }
        }
        .lgTooltip(label)
    }
}
