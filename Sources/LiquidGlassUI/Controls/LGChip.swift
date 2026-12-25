import SwiftUI

/// Compact non-interactive status badge chip with tinted background and hairline border.
public struct LGStatusChip: View {
    public let text: String
    public let tint: Color
    public var systemImage: String?
    public var compact: Bool
    public var height: CGFloat?
    public var cornerRadius: CGFloat?

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        text: String,
        tint: Color,
        systemImage: String? = nil,
        compact: Bool = false,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.text = text
        self.tint = tint
        self.systemImage = systemImage
        self.compact = compact
        self.height = height
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let effectiveCornerRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveHeight: CGFloat? = (height ?? overrides.controlHeight).map {
            overrides.resolvedControlHeight(explicit: $0, fallback: compact ? 18 : 22)
        }
        let verticalPadding = effectiveHeight == nil ? config.scaledSpace(compact ? 2 : 3) : 0
        let defaultInsets = EdgeInsets(
            top: verticalPadding,
            leading: config.scaledSpace(compact ? 6 : 7),
            bottom: verticalPadding,
            trailing: config.scaledSpace(compact ? 6 : 7)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: config.scaledFont(compact ? 9 : 10), weight: .semibold))
            }
            Text(text).lineLimit(1)
        }
        .font(.system(size: config.scaledFont(compact ? 10 : 11), weight: .medium, design: config.fontDesign))
        .foregroundStyle(tint)
        .padding(insets)
        .frame(minHeight: effectiveHeight)
        .background {
            if let r = effectiveCornerRadius {
                let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                shape
                    .fill(tint.opacity(0.12))
                    .overlay {
                        shape.strokeBorder(tint.opacity(0.18), lineWidth: config.borderWidth(0.5))
                    }
            } else {
                Capsule()
                    .fill(tint.opacity(0.12))
                    .overlay {
                        Capsule().strokeBorder(tint.opacity(0.18), lineWidth: config.borderWidth(0.5))
                    }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

/// Interactive filter/selection chip unifying desktop `FilterChip` and iOS `GlassChip`.
public struct LGFilterChip: View {
    public let title: String
    public var count: Int?
    public var systemImage: String?
    public let selected: Bool
    public var tint: Color?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public let action: () -> Void

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        title: String,
        count: Int? = nil,
        systemImage: String? = nil,
        selected: Bool,
        tint: Color? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.count = count
        self.systemImage = systemImage
        self.selected = selected
        self.tint = tint
        self.height = height
        self.cornerRadius = cornerRadius
        self.action = action
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let effectiveCornerRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveHeight = overrides.resolvedControlHeight(explicit: height, fallback: config.scaledSpace(26))
        let defaultInsets = EdgeInsets(
            top: 0,
            leading: config.scaledSpace(10),
            bottom: 0,
            trailing: config.scaledSpace(10)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return LGFocusButton(
            cornerRadius: effectiveCornerRadius ?? 999,
            accessibilityText: title,
            interaction: .tab,
            selected: selected,
            liftsOnHover: false,
            tint: tint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: {
                #if os(iOS)
                guard !LGSwipeInteractionGuard.isTapSuppressed else { return }
                #endif
                action()
            }
        ) { hovered in
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            let fill: AnyShapeStyle = selected
                ? AnyShapeStyle(resolvedTint.opacity(theme.isDark ? (hovered ? 0.30 : 0.24) : (hovered ? 0.19 : 0.14)))
                : (usesGlass
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: theme.isDark
                                ? [Color.white.opacity(hovered ? 0.16 : 0.10), Color.white.opacity(hovered ? 0.09 : 0.05)]
                                : [Color.white.opacity(hovered ? 0.66 : 0.48), theme.windowBase.opacity(hovered ? 0.36 : 0.24)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    : AnyShapeStyle(hovered ? theme.selectionFill.opacity(0.58) : theme.windowBase.opacity(theme.isDark ? 0.48 : 0.58)))
            let stroke: Color = selected
                ? resolvedTint.opacity(usesGlass ? (hovered ? 0.46 : 0.34) : (hovered ? 0.50 : 0.36))
                : (usesGlass
                    ? Color.white.opacity(theme.isDark ? (hovered ? 0.30 : 0.20) : (hovered ? 0.82 : 0.65))
                    : (hovered ? theme.selectionStroke : theme.border.opacity(0.75)))
            let base = HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(11), weight: .semibold))
                }
                Text(title).lineLimit(1)
                if let count {
                    Text(count.formatted())
                        .monospacedDigit()
                        .foregroundStyle(selected ? resolvedTint : .secondary)
                }
            }
            .font(.system(size: config.scaledFont(11.5), weight: selected ? .semibold : .medium, design: config.fontDesign))
            .foregroundStyle(selected ? resolvedTint : (hovered ? Color.primary : .secondary))
            .padding(insets)
            .frame(height: effectiveHeight)
            .background {
                if let r = effectiveCornerRadius {
                    let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                    shape
                        .fill(fill)
                        .overlay {
                            shape.strokeBorder(stroke, lineWidth: config.borderWidth(0.55))
                        }
                } else {
                    Capsule()
                        .fill(fill)
                        .overlay {
                            Capsule().strokeBorder(stroke, lineWidth: config.borderWidth(0.55))
                        }
                }
            }
            if let r = effectiveCornerRadius {
                base.contentShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            } else {
                base.contentShape(Capsule())
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Tag chip supporting optional close/remove button for token lists and filters.
public struct LGTag: View {
    public let title: String
    public var systemImage: String?
    public var tint: Color?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var onRemove: (() -> Void)?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        _ title: String,
        systemImage: String? = nil,
        tint: Color? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        onRemove: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.height = height
        self.cornerRadius = cornerRadius
        self.onRemove = onRemove
    }

    public var body: some View {
        let color = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let effectiveCornerRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveHeight: CGFloat? = (height ?? overrides.controlHeight).map {
            overrides.resolvedControlHeight(explicit: $0, fallback: 22)
        }
        let verticalPadding = effectiveHeight == nil ? config.scaledSpace(4) : 0
        let defaultInsets = EdgeInsets(
            top: verticalPadding,
            leading: config.scaledSpace(9),
            bottom: verticalPadding,
            trailing: onRemove == nil ? config.scaledSpace(9) : config.scaledSpace(5)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: config.scaledFont(10), weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(title)
                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                .foregroundStyle(.primary)
                .lineLimit(1)
            if let onRemove {
                let removeLabel = LGStrings.formatted("lg.tag.remove", defaultValue: "移除 %@", title)
                LGFocusButton(
                    cornerRadius: 999,
                    accessibilityText: removeLabel,
                    liftsOnHover: false,
                    action: onRemove
                ) { hovered in
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(hovered ? .primary : .secondary)
                        .frame(width: 15, height: 15)
                        .contentShape(Circle())
                }
            }
        }
        .padding(insets)
        .frame(minHeight: effectiveHeight)
        .background {
            if let r = effectiveCornerRadius {
                let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
                shape
                    .fill(color.opacity(theme.isDark ? 0.16 : 0.10))
                    .overlay {
                        shape.strokeBorder(color.opacity(0.24), lineWidth: config.borderWidth(0.55))
                    }
            } else {
                Capsule()
                    .fill(color.opacity(theme.isDark ? 0.16 : 0.10))
                    .overlay {
                        Capsule().strokeBorder(color.opacity(0.24), lineWidth: config.borderWidth(0.55))
                    }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}
