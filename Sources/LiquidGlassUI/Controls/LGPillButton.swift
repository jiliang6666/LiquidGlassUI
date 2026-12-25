import LiquidGlassCore
import SwiftUI

/// Visual tone for translucent capsule pill buttons.
public enum LGPillTone: Sendable {
    case accent
    case positive
    case warning
    case danger
    case neutral
}

/// Compact capsule pill button with translucent tint and luminous hover feedback.
public struct LGPillButton: View {
    public let title: String
    public var systemImage: String?
    public var tone: LGPillTone
    public var tint: Color?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public let action: () -> Void

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        systemImage: String? = nil,
        tone: LGPillTone = .neutral,
        tint: Color? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
        self.tint = tint
        self.height = height
        self.cornerRadius = cornerRadius
        self.action = action
    }

    public var body: some View {
        let isDark = scheme == .dark
        let fg: Color = {
            if let tint { return tint }
            switch tone {
            case .accent: return overrides.resolvedTint(fallback: theme.accent)
            case .positive: return theme.success
            case .warning: return theme.warning
            case .danger: return theme.danger
            case .neutral: return .primary
            }
        }()
        let usesNeutralFill = tone == .neutral && tint == nil
        let effectiveCornerRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveHeight: CGFloat? = (height ?? overrides.controlHeight).map {
            overrides.resolvedControlHeight(explicit: $0, fallback: 24)
        }
        let verticalPadding = effectiveHeight == nil ? config.scaledSpace(5) : 0
        let defaultInsets = EdgeInsets(
            top: verticalPadding,
            leading: config.scaledSpace(11),
            bottom: verticalPadding,
            trailing: config.scaledSpace(11)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return LGFocusButton(
            cornerRadius: effectiveCornerRadius ?? 999,
            liftsOnHover: false,
            tint: tint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: action
        ) { hovered in
            let fill: Color = usesNeutralFill
                ? (isDark
                    ? Color.white.opacity(hovered ? 0.16 : 0.10)
                    : Color.white.opacity(hovered ? 0.72 : 0.48))
                : fg.opacity(isDark ? (hovered ? 0.28 : 0.19) : (hovered ? 0.18 : 0.12))
            let base = HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(10.5), weight: .semibold))
                }
                Text(title)
                    .font(.system(size: config.scaledFont(11.5), weight: .semibold, design: config.fontDesign))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(fg)
            .padding(insets)
            .frame(minHeight: effectiveHeight)
            .background {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                let strokeStyle: AnyShapeStyle = (usesNeutralFill && usesGlass)
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [
                                .white.opacity(isDark ? (hovered ? 0.34 : 0.24) : (hovered ? 0.90 : 0.76)),
                                .white.opacity(isDark ? 0.08 : 0.24),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    : AnyShapeStyle(fg.opacity(hovered ? 0.30 : 0.14))
                if let r = effectiveCornerRadius {
                    let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                    shape
                        .fill(fill)
                        .overlay {
                            shape.strokeBorder(strokeStyle, lineWidth: config.borderWidth(0.55))
                        }
                } else {
                    Capsule()
                        .fill(fill)
                        .overlay {
                            Capsule().strokeBorder(strokeStyle, lineWidth: config.borderWidth(0.55))
                        }
                }
            }
            if let r = effectiveCornerRadius {
                base.contentShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            } else {
                base.contentShape(Capsule())
            }
        }
    }
}

/// Compact circular icon button with soft hover wash, full hit target, and instant tooltip.
public struct LGIconButton: View {
    public let systemImage: String
    public let label: String
    public var tooltip: String?
    public var tint: Color?
    public var size: CGFloat
    public var isActive: Bool
    public var cornerRadius: CGFloat?
    public let action: () -> Void

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        systemImage: String,
        label: String,
        tooltip: String? = nil,
        tint: Color? = nil,
        size: CGFloat = 28,
        isActive: Bool = false,
        cornerRadius: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.label = label
        self.tooltip = tooltip ?? label
        self.tint = tint
        self.size = size
        self.isActive = isActive
        self.cornerRadius = cornerRadius
        self.action = action
    }

    public var body: some View {
        let isDark = scheme == .dark
        let explicitOrOverrideTint = tint ?? overrides.tint
        let resolvedTint = explicitOrOverrideTint ?? (isActive ? theme.accent : Color.secondary)
        let effectiveCornerRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let iconFontSize = min(size * 0.72, config.scaledFont(max(11, size * 0.44)))
        let animatesHover = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0

        return LGFocusButton(
            cornerRadius: effectiveCornerRadius ?? (size / 2),
            accessibilityText: label,
            interaction: .row,
            selected: isActive,
            liftsOnHover: false,
            tint: explicitOrOverrideTint,
            scalesCornerRadius: false,
            action: action
        ) { hovered in
            let activeFill = explicitOrOverrideTint?.opacity(isDark ? 0.24 : 0.16) ?? theme.selectionFill
            let hoverFill = theme.selectionFill.opacity(isDark ? 0.65 : 0.55)
            let base = Image(systemName: systemImage)
                .font(.system(size: iconFontSize, weight: .medium))
                .foregroundStyle(hovered && explicitOrOverrideTint == nil ? .primary : resolvedTint)
                .frame(width: size, height: size)
                .background {
                    if let r = effectiveCornerRadius {
                        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                        if isActive {
                            shape.fill(activeFill)
                        } else if hovered {
                            shape.fill(hoverFill)
                        }
                    } else {
                        if isActive {
                            Circle().fill(activeFill)
                        } else if hovered {
                            Circle().fill(hoverFill)
                        }
                    }
                }
                .animation(animatesHover ? LG.Motion.hover : nil, value: hovered)
            if let r = effectiveCornerRadius {
                base.contentShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            } else {
                base.contentShape(Circle())
            }
        }
        .lgTooltip(tooltip ?? "")
    }
}
