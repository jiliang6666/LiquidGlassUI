import LiquidGlassCore
import SwiftUI

/// Subtle translucent surface for secondary rows, input wells, and metric blocks.
private struct LGSubtleFillModifier: ViewModifier {
    var radius: CGFloat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
        content.background {
            let shape = RoundedRectangle(cornerRadius: config.scaledRadius(radius), style: .continuous)
            if usesGlass {
                shape
                    .fill(
                        scheme == .dark
                            ? AnyShapeStyle(Color.white.opacity(0.11 - 0.06 * t))
                            : AnyShapeStyle(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.38 - 0.22 * t),
                                        theme.windowBase.opacity(0.26 - 0.16 * t),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [.white.opacity(scheme == .dark ? 0.07 : 0.28), .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .allowsHitTesting(false)
                    }
                    .overlay {
                        shape.strokeBorder(
                            scheme == .dark
                                ? AnyShapeStyle(
                                    LinearGradient(
                                        colors: [.white.opacity(0.18), .white.opacity(0.06)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                : AnyShapeStyle(
                                    LinearGradient(
                                        colors: [.white.opacity(0.68), .white.opacity(0.22), .black.opacity(0.05)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                ),
                            lineWidth: config.borderWidth(0.6)
                        )
                    }
            } else {
                shape
                    .fill(theme.windowBase.opacity(reduceTransparency ? 1 : (0.62 - 0.36 * t)))
                    .overlay { shape.strokeBorder(theme.border.opacity(0.3), lineWidth: config.borderWidth(0.5)) }
            }
        }
    }
}

public extension View {
    func lgSubtleFill(radius: CGFloat = LG.Radius.sm) -> some View {
        modifier(LGSubtleFillModifier(radius: radius))
    }
}
