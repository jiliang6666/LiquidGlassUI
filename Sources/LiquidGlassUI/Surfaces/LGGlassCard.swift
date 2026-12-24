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
                    if usesGlass {
                        // Convex top specular dome + faint bottom bounce light for curved glass volume.
                        shape.fill(
                            LinearGradient(
                                stops: scheme == .dark
                                    ? [
                                        .init(color: .white.opacity(0.14), location: 0),
                                        .init(color: .white.opacity(0.03), location: 0.28),
                                        .init(color: .clear, location: 0.60),
                                        .init(color: .white.opacity(0.05), location: 1.0),
                                    ]
                                    : [
                                        .init(color: .white.opacity(0.54), location: 0),
                                        .init(color: .white.opacity(0.14), location: 0.24),
                                        .init(color: .clear, location: 0.56),
                                        .init(color: .white.opacity(0.18), location: 1.0),
                                    ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .allowsHitTesting(false)
                    } else {
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(scheme == .dark ? 0.05 : 0.34),
                                    .clear,
                                ],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .allowsHitTesting(false)
                    }
                }
                .overlay {
                    if usesGlass && contrast != .increased {
                        // Inner top-arc specular lip that creates a curved refractive bezel.
                        shape
                            .inset(by: 0.75)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(scheme == .dark ? 0.16 : 0.58),
                                        .clear,
                                    ],
                                    startPoint: .top,
                                    endPoint: UnitPoint(x: 0.5, y: 0.36)
                                ),
                                lineWidth: config.borderWidth(0.8)
                            )
                            .allowsHitTesting(false)
                    }
                }
                .overlay {
                    shape.strokeBorder(strokeStyle, lineWidth: config.borderWidth(contrast == .increased ? 1.2 : (usesGlass ? 0.75 : 0.5)))
                        .opacity(contrast == .increased ? 1 : (usesGlass ? (scheme == .dark ? 0.78 : 0.90) : 0.45))
                        .allowsHitTesting(false)
                }
                .shadow(
                    color: .black.opacity(
                        (elevated
                            ? (scheme == .dark ? 0.26 : 0.08)
                            : (scheme == .dark ? 0.16 : (usesGlass ? 0.045 : 0.05))) * config.shadowIntensity
                    ),
                    radius: elevated ? 6 : 2.5,
                    y: elevated ? 3 : 1
                )
                .shadow(
                    color: .black.opacity(
                        (elevated
                            ? (scheme == .dark ? 0.38 : 0.14)
                            : (scheme == .dark ? 0.22 : (usesGlass ? 0.075 : 0.08))) * config.shadowIntensity
                    ),
                    radius: elevated ? 22 : (usesGlass ? 12 : 6),
                    y: elevated ? 10 : (usesGlass ? 4 : 2)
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
                            theme.windowBase.opacity(0.46 - 0.22 * t),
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
                        Color.white.opacity(0.46 - 0.24 * t),
                        theme.windowBase.opacity(0.28 - 0.16 * t),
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
                ? LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                : LinearGradient(
                    colors: [.white.opacity(0.92), .white.opacity(0.36), .black.opacity(0.07)],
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
