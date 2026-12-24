import LiquidGlassCore
import SwiftUI

private struct LGControlSurfaceModifier: ViewModifier {
    var active: Bool
    var cornerRadius: CGFloat
    var cornerRadiusOverride: CGFloat?
    var tint: Color?
    @State private var hovered = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadiusOverride, base: cornerRadius, config: config)
        let resolvedAccent = tint ?? overrides.tint
        let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
        content
            .background(
                usesGlass
                    ? (scheme == .dark
                        ? theme.windowBase.opacity(0.44 - 0.22 * t)
                        : Color.white.opacity(0.46 - 0.24 * t))
                    : theme.windowBase.opacity(reduceTransparency ? 1 : (0.90 - 0.40 * t)),
                in: shape
            )
            .background(
                hovered && enabled
                    ? (resolvedAccent?.opacity(scheme == .dark ? 0.16 : 0.10) ?? theme.selectionFill)
                    : .clear,
                in: shape
            )
            .overlay {
                shape
                    .strokeBorder(
                        hovered && enabled
                            ? (usesGlass
                                ? (resolvedAccent ?? theme.accent).opacity(scheme == .dark ? 0.36 : 0.24)
                                : (resolvedAccent?.opacity(0.60) ?? theme.selectionStroke))
                            : (usesGlass ? (scheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.58)) : theme.border),
                        lineWidth: config.borderWidth(usesGlass ? 0.65 : 0.75)
                    )
                    .allowsHitTesting(false)
            }
            .lgInputFocusRing(
                cornerRadius: effectiveRadius,
                lineWidth: config.borderWidth(1),
                isFocused: active,
                tint: resolvedAccent
            )
            .onHover { hovered = $0 }
    }
}

public extension View {
    func lgControlSurface(
        active: Bool = false,
        cornerRadius: CGFloat = LG.Radius.sm,
        cornerRadiusOverride: CGFloat? = nil,
        tint: Color? = nil
    ) -> some View {
        modifier(
            LGControlSurfaceModifier(
                active: active,
                cornerRadius: cornerRadius,
                cornerRadiusOverride: cornerRadiusOverride,
                tint: tint
            )
        )
    }

    func lgSearchWidth() -> some View {
        frame(
            minWidth: LG.Layout.searchMinWidth,
            idealWidth: LG.Layout.searchIdealWidth,
            maxWidth: LG.Layout.searchMaxWidth
        )
    }
}
