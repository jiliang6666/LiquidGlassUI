import LiquidGlassCore
import SwiftUI

/// Visual appearance kind for `LGFocusButton`.
public enum LGButtonKind: Sendable {
    case plain
    case borderless
    case bordered
    case prominent
}

/// Shared control size scale for buttons and switches.
public enum LGButtonSize: Sendable {
    case small
    case regular
    case large

    public var horizontalPadding: CGFloat {
        switch self {
        case .small: 9
        case .regular: 12
        case .large: 16
        }
    }

    public var verticalPadding: CGFloat {
        switch self {
        case .small: 3
        case .regular: 5
        case .large: 7
        }
    }

    public var fontSize: CGFloat {
        switch self {
        case .small: 11
        case .regular: 12
        case .large: 13
        }
    }
}

/// Shared frosted glass surface for `.bordered` and `.prominent` buttons (and settings previews).
public struct LGButtonGlassSurface: View {
    public let kind: LGButtonKind
    public var cornerRadius: CGFloat
    public var tint: Color?
    public let theme: LGThemeTokens
    public let isDark: Bool
    public let reduceTransparency: Bool
    public var isHovered: Bool
    public var isPressed: Bool
    public var borderWidthScale: CGFloat
    public var shadowIntensity: Double

    public init(
        kind: LGButtonKind,
        cornerRadius: CGFloat = LG.Radius.sm,
        tint: Color? = nil,
        theme: LGThemeTokens,
        isDark: Bool,
        reduceTransparency: Bool,
        isHovered: Bool = false,
        isPressed: Bool = false,
        borderWidthScale: CGFloat = 1.0,
        shadowIntensity: Double = 1.0
    ) {
        self.kind = kind
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.theme = theme
        self.isDark = isDark
        self.reduceTransparency = reduceTransparency
        self.isHovered = isHovered
        self.isPressed = isPressed
        self.borderWidthScale = borderWidthScale
        self.shadowIntensity = shadowIntensity
    }

    /// Computes readable foreground styling for `.prominent` buttons across glass and fallback modes.
    public static func prominentForeground(
        tint: Color?,
        theme: LGThemeTokens,
        isDark: Bool,
        reduceTransparency: Bool
    ) -> AnyShapeStyle {
        guard theme.usesDynamicGlass(reduceTransparency: reduceTransparency) else {
            return AnyShapeStyle(
                Self.prominentFallbackForegroundColor(
                    tint: tint,
                    theme: theme,
                    reduceTransparency: reduceTransparency
                ).color
            )
        }
        if let tint, let lgTint = LGColor(color: tint) {
            let backdrop = lgTint.mixed(with: theme.resolved.windowBase, amount: isDark ? 0.65 : 0.72)
            let darkText = LGColor(red: 0.08, green: 0.10, blue: 0.14)
            let whiteText = LGColor(red: 1, green: 1, blue: 1)
            if isDark {
                return AnyShapeStyle(whiteText.contrastRatio(with: backdrop) >= 4.5 ? Color.primary : tint)
            }
            let preferred = tint == theme.accent ? theme.resolved.focusRing : lgTint.adjustedForContrast(against: backdrop, minimum: 4.5, target: darkText)
            return AnyShapeStyle(preferred.color)
        }
        if isDark {
            return AnyShapeStyle(Color.primary)
        }
        return AnyShapeStyle(theme.focusRing)
    }

    /// Chooses white or deep ink text for `.prominent` fallback buttons based on contrast against the solid accent fill.
    public static func prominentFallbackForegroundColor(
        tint: Color?,
        theme: LGThemeTokens,
        reduceTransparency: Bool
    ) -> LGColor {
        let resolvedAccent = tint.flatMap(LGColor.init(color:)) ?? theme.resolved.accent
        let backdrop = resolvedAccent.mixed(with: theme.resolved.windowBase, amount: reduceTransparency ? 0.0 : 0.06)
        let whiteText = LGColor(red: 1, green: 1, blue: 1)
        let darkText = LGColor(red: 0.05, green: 0.06, blue: 0.09)
        return whiteText.contrastRatio(with: backdrop) >= darkText.contrastRatio(with: backdrop)
            ? whiteText
            : darkText
    }

    public var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        switch kind {
        case .bordered:
            borderedBackground(shape: shape, usesGlass: usesGlass, transparency: t)
        case .prominent:
            prominentBackground(shape: shape, accent: tint ?? theme.accent, usesGlass: usesGlass, transparency: t)
        case .plain, .borderless:
            EmptyView()
        }
    }

    @ViewBuilder
    private func borderedBackground(shape: RoundedRectangle, usesGlass: Bool, transparency t: Double) -> some View {
        let hoverBoost = isHovered ? 0.06 : 0
        if usesGlass {
            if let tint {
                shape
                    .fill(isDark ? theme.windowBase.opacity(0.24) : Color.white.opacity(0.24 - 0.10 * t))
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [tint.opacity(0.20 - 0.06 * t + hoverBoost), tint.opacity(0.11 - 0.04 * t + hoverBoost * 0.6)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                    .overlay {
                        shape.fill(LinearGradient(colors: [.white.opacity(isDark ? 0.08 : 0.34), .clear], startPoint: .top, endPoint: .center))
                            .allowsHitTesting(false)
                    }
                    .overlay {
                        shape.strokeBorder(LinearGradient(colors: [tint.opacity(0.50), tint.opacity(0.24)], startPoint: .top, endPoint: .bottom), lineWidth: 0.65 * borderWidthScale)
                            .allowsHitTesting(false)
                    }
                    .shadow(color: tint.opacity((isDark ? 0.18 : 0.08) * shadowIntensity), radius: 4, y: 1.5)
            } else {
                shape
                    .fill(
                        isDark
                            ? LinearGradient(
                                colors: [theme.windowBase.opacity(0.42 - 0.18 * t + hoverBoost), theme.windowBase.opacity(0.24 - 0.12 * t + hoverBoost * 0.6)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            : LinearGradient(
                                colors: [Color.white.opacity(0.44 - 0.22 * t + hoverBoost), theme.windowBase.opacity(0.24 - 0.14 * t + hoverBoost * 0.6)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                    )
                    .overlay {
                        shape.fill(LinearGradient(colors: [.white.opacity(isDark ? 0.12 : 0.46), .clear], startPoint: .top, endPoint: .center))
                            .allowsHitTesting(false)
                    }
                    .overlay {
                        shape.strokeBorder(
                            isDark
                                ? LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [.white.opacity(0.88), .white.opacity(0.30), .black.opacity(0.08)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 0.65 * borderWidthScale
                        )
                        .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity((isDark ? 0.22 : 0.06) * shadowIntensity), radius: 5, y: 1.5)
            }
        } else {
            let borderColor = tint ?? theme.border
            let fillColor: Color = {
                if let tint {
                    return tint.opacity(
                        reduceTransparency
                            ? (isHovered ? 0.22 : 0.16)
                            : (isHovered ? 0.19 : 0.13)
                    )
                }
                return theme.windowBase.opacity(reduceTransparency ? 1 : (0.82 - 0.42 * t))
            }()
            let strokeColor: Color = isHovered
                ? (tint?.opacity(0.78) ?? theme.selectionStroke)
                : borderColor.opacity(reduceTransparency ? 0.75 : 0.58)
            shape
                .fill(fillColor)
                .overlay {
                    if isHovered && tint == nil {
                        shape
                            .fill(theme.selectionFill.opacity(reduceTransparency ? 0.55 : 0.48))
                            .allowsHitTesting(false)
                    }
                }
                .overlay {
                    shape.strokeBorder(strokeColor, lineWidth: 0.7 * borderWidthScale)
                        .allowsHitTesting(false)
                }
        }
    }

    @ViewBuilder
    private func prominentBackground(shape: RoundedRectangle, accent: Color, usesGlass: Bool, transparency t: Double) -> some View {
        let hoverBoost = isHovered ? 0.07 : 0
        if usesGlass {
            shape
                .fill(isDark ? theme.windowBase.opacity(0.22) : Color.white.opacity(0.32 - 0.14 * t))
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [
                                accent.opacity((isDark ? 0.36 : 0.28) - (isDark ? 0.10 : 0.08) * t + hoverBoost),
                                accent.opacity((isDark ? 0.22 : 0.18) - 0.06 * t + hoverBoost * 0.6),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                .overlay {
                    shape.fill(LinearGradient(colors: [.white.opacity(isDark ? 0.18 : 0.42), .clear], startPoint: .top, endPoint: .center))
                        .allowsHitTesting(false)
                }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(isDark ? 0.34 : 0.72), accent.opacity(isDark ? 0.58 : 0.46)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.75 * borderWidthScale
                    )
                    .allowsHitTesting(false)
                }
                .shadow(color: accent.opacity((isDark ? 0.26 : 0.16) * shadowIntensity), radius: isHovered ? 10 : 8, y: 2.5)
        } else if reduceTransparency {
            shape.fill(accent.opacity(isPressed ? 0.85 : 1))
        } else {
            shape
                .fill(
                    LinearGradient(
                        colors: [
                            accent.opacity(isPressed ? 0.88 : (isHovered ? 0.98 : 0.94)),
                            accent.opacity(isPressed ? 0.92 : 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    shape.fill(LinearGradient(colors: [.white.opacity(0.18), .clear], startPoint: .top, endPoint: .center))
                        .allowsHitTesting(false)
                }
                .overlay {
                    shape.strokeBorder(.white.opacity(0.24), lineWidth: 0.65)
                        .allowsHitTesting(false)
                }
        }
    }
}
