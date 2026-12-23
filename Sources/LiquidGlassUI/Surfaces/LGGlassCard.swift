import LiquidGlassCore
import SwiftUI

/// Optical glass card surface using controlled theme gradients, top specular sheen, and hairline borders.
///
/// Intentionally avoids system material blur on primary content cards so backgrounds remain clean and tinted.
private struct LGGlassCardModifier: ViewModifier {
    var radius: CGFloat
    var tint: Color?
    var elevated: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.colorSchemeContrast) private var contrast

    private var usesGlass: Bool { theme.usesDynamicGlass(reduceTransparency: reduceTransparency) }

    func body(content: Content) -> some View {
        content.background {
            let effectiveRadius = config.customCardRadius ?? config.scaledRadius(radius)
            let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            shape
                .fill(fillStyle)
                .overlay {
                    if let tint {
                        shape.fill(tint.opacity(scheme == .dark ? 0.13 : 0.08))
                    }
                }
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(usesGlass ? (scheme == .dark ? 0.06 : 0.42) : (scheme == .dark ? 0.05 : 0.34)),
                                .clear,
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .allowsHitTesting(false)
                }
                .overlay {
                    shape.strokeBorder(strokeStyle, lineWidth: config.borderWidth(contrast == .increased ? 1.2 : (usesGlass ? 0.6 : 0.5)))
                        .opacity(contrast == .increased ? 1 : (usesGlass ? (scheme == .dark ? 0.72 : 0.85) : 0.45))
                        .allowsHitTesting(false)
                }
                .shadow(
                    color: .black.opacity(
                        (elevated
                            ? (scheme == .dark ? 0.38 : 0.14)
                            : (scheme == .dark ? 0.20 : (usesGlass ? 0.06 : 0.08))) * config.shadowIntensity
                    ),
                    radius: elevated ? 20 : 6,
                    y: elevated ? 10 : 2
                )
        }
    }

    private var fillStyle: AnyShapeStyle {
        if reduceTransparency {
            return AnyShapeStyle(theme.cardTint)
        }
        let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
        if usesGlass {
            if scheme == .dark {
                return AnyShapeStyle(
                    LinearGradient(
                        colors: [
                            theme.cardTint.opacity(0.48 - 0.22 * t),
                            theme.windowBase.opacity(0.30 - 0.16 * t),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        theme.cardTint.opacity(0.56 - 0.26 * t),
                        theme.windowBase.opacity(0.30 - 0.16 * t),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        return AnyShapeStyle(
            LinearGradient(
                colors: [
                    theme.cardTint.opacity(0.92 - 0.50 * t),
                    theme.windowBase.opacity(0.84 - 0.50 * t),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var strokeStyle: LinearGradient {
        if usesGlass {
            return scheme == .dark
                ? LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                : LinearGradient(
                    colors: [.white.opacity(0.82), .white.opacity(0.28), .black.opacity(0.06)],
                    startPoint: .top,
                    endPoint: .bottom
                )
        }
        return scheme == .dark
            ? LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [.black.opacity(0.10), .black.opacity(0.025)], startPoint: .top, endPoint: .bottom)
    }
}

public extension View {
    /// Applies the LiquidGlassUI optical card surface.
    func lgCard(
        radius: CGFloat = LG.Radius.lg,
        tint: Color? = nil,
        elevated: Bool = false
    ) -> some View {
        modifier(LGGlassCardModifier(radius: radius, tint: tint, elevated: elevated))
    }

    /// Standard sheet background matching the main window's flowing canvas.
    func lgSheetBackground() -> some View {
        background { LGPigmentBackground() }
    }

    /// Glass sheet content panel with standard horizontal and vertical margins.
    func lgSheetPanel(radius: CGFloat = LG.Radius.md) -> some View {
        lgCard(radius: radius)
            .padding(.horizontal, LG.Space.lg)
            .padding(.vertical, LG.Space.sm)
    }
}
