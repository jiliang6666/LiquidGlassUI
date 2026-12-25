import LiquidGlassCore
import SwiftUI

/// Airy translucent inner well designed to sit inside a Liquid Glass popover or window
/// without double-glass nesting or opaque white glare.
private struct LGPanelGlassModifier: ViewModifier {
    var radius: CGFloat
    var tint: Color?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    @ViewBuilder
    func body(content: Content) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let effectiveRadius = config.customCardRadius.map { max(0, $0) }
            ?? overrides.resolvedCornerRadius(base: radius, config: config)
        let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)

        if usesGlass {
            let isDark = scheme == .dark
            content.background {
                shape
                    .fill(
                        LinearGradient(
                            colors: isDark
                                ? [Color.white.opacity(0.08), Color.white.opacity(0.03)]
                                : [Color.white.opacity(0.28), Color.white.opacity(0.10)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay {
                        if let tint {
                            shape.fill(tint.opacity(isDark ? 0.14 : 0.09))
                        }
                    }
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [.white.opacity(isDark ? 0.08 : 0.30), .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .allowsHitTesting(false)
                    }
                    .overlay {
                        shape.strokeBorder(
                            isDark
                                ? LinearGradient(colors: [.white.opacity(0.20), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [.white.opacity(0.68), .white.opacity(0.22), .black.opacity(0.04)], startPoint: .top, endPoint: .bottom),
                            lineWidth: config.borderWidth(0.65)
                        )
                        .allowsHitTesting(false)
                    }
            }
        } else {
            content.lgCard(radius: radius, tint: tint)
        }
    }
}

/// Floating popover/drawer shell using ultra-light neutral Liquid Glass on OS 26+
/// for silky Gaussian blur and maximum clarity.
private struct LGPopoverGlassModifier: ViewModifier {
    var radius: CGFloat

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config

    @ViewBuilder
    func body(content: Content) -> some View {
        let isDark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: config.scaledRadius(radius), style: .continuous)

        if #available(macOS 26.0, iOS 26.0, *), theme.usesDynamicGlass(reduceTransparency: reduceTransparency) {
            let neutralTint = isDark
                ? Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.14)
                : Color(red: 0.94, green: 0.94, blue: 0.95).opacity(0.05)
            content.glassEffect(.regular.tint(neutralTint), in: shape)
        } else {
            content.background {
                shape
                    .fill(theme.windowBase.opacity(reduceTransparency ? 1.0 : 0.96))
                    .overlay {
                        shape.strokeBorder(theme.border.opacity(0.85), lineWidth: config.borderWidth(0.6))
                            .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity((isDark ? 0.42 : 0.16) * config.shadowIntensity), radius: 20, y: 8)
            }
        }
    }
}

/// Hairline vertical divider matching `LGSoftDivider`.
public struct LGSoftVerticalDivider: View {
    public init() {}

    public var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.10))
            .frame(width: 0.5)
    }
}

public extension View {
    /// Airy frosted inner panel well meant for nesting inside Liquid Glass popovers/windows.
    func lgPanelGlass(radius: CGFloat = LG.Radius.lg, tint: Color? = nil) -> some View {
        modifier(LGPanelGlassModifier(radius: radius, tint: tint))
    }

    /// Content styling for views hosted inside a system `.popover { }`.
    ///
    /// The system popover already supplies its own rounded, arrowed glass shell. Drawing a second
    /// rounded shape inside it produces mismatched double corners, so this intentionally adds no
    /// background or clipping of its own.
    @ViewBuilder
    func lgPopoverBody() -> some View {
        #if os(iOS)
        // Keep a real popover on iPad/large phones instead of silently becoming a full sheet.
        presentationCompactAdaptation(.popover)
        #else
        self
        #endif
    }

    /// Ultra-clear floating popover/drawer glass shell (for custom overlays and panels, not system popovers).
    func lgPopoverGlass(radius: CGFloat = LG.Radius.xl) -> some View {
        modifier(LGPopoverGlassModifier(radius: radius))
    }
}
