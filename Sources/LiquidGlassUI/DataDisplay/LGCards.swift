import LiquidGlassCore
import SwiftUI

/// Pure progress calculations shared by `LGTaskProgressCard` and tests.
public enum LGTaskProgressMath: Sendable {
    public static func fraction(current: Int, total: Int) -> Double {
        guard total > 0 else { return 0 }
        let ratio = Double(max(0, current)) / Double(total)
        return min(max(ratio, 0), 1)
    }

    public static func percentage(current: Int, total: Int) -> Int {
        Int((fraction(current: current, total: total) * 100).rounded())
    }

    /// Resolves card radius once (explicit > override > scaled default) without double-scaling.
    static func resolvedCardRadius(
        explicit: CGFloat?,
        override: CGFloat?,
        base: CGFloat = LG.Radius.md,
        config: LGComponentConfig
    ) -> (effectiveRadius: CGFloat, explicitOverride: CGFloat?) {
        if let raw = explicit ?? override {
            let clamped = max(0, raw)
            return (clamped, clamped)
        }
        return (config.customCardRadius ?? config.scaledRadius(base), nil)
    }
}

/// Interactive summary card with icon slot, title, optional status pill, meta line, tag pill, and chevron.
///
/// Designed for plugin/module/service directories or any navigable list item inside a glass surface.
public struct LGActionCard<Icon: View>: View {
    public let title: String
    public var subtitle: String?
    public var tagText: String?
    public var statusText: String?
    public var statusTint: Color?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var showsChevron: Bool
    public var accessibilityHint: String?
    public let action: () -> Void
    @ViewBuilder public var icon: () -> Icon

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        title: String,
        subtitle: String? = nil,
        tagText: String? = nil,
        statusText: String? = nil,
        statusTint: Color? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        showsChevron: Bool = true,
        accessibilityHint: String? = nil,
        action: @escaping () -> Void,
        @ViewBuilder icon: @escaping () -> Icon
    ) {
        self.title = title
        self.subtitle = subtitle
        self.tagText = tagText
        self.statusText = statusText
        self.statusTint = statusTint
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.showsChevron = showsChevron
        self.accessibilityHint = accessibilityHint
        self.action = action
        self.icon = icon
    }

    public var body: some View {
        let radiusResolution = LGTaskProgressMath.resolvedCardRadius(
            explicit: cornerRadius,
            override: overrides.cornerRadius,
            base: LG.Radius.md,
            config: config
        )
        let effectiveRadius = radiusResolution.effectiveRadius
        let cardConfig: LGComponentConfig = {
            guard let custom = radiusResolution.explicitOverride else { return config }
            var next = config
            next.customCardRadius = custom
            return next
        }()
        let resolvedStatusColor = statusTint ?? overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let resolvedTint = tint ?? overrides.tint
        let pad = config.scaledSpace(LG.Space.md)
        let insets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))

        LGFocusButton(
            cornerRadius: effectiveRadius,
            accessibilityText: title,
            interaction: .card,
            kind: .plain,
            scalesCornerRadius: false,
            action: action
        ) { _ in
            HStack(alignment: .center, spacing: LG.Space.sm) {
                icon()

                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    HStack(alignment: .center, spacing: LG.Space.xs) {
                        Text(title)
                            .font(.system(size: config.scaledFont(13), weight: .semibold, design: config.fontDesign))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: LG.Space.xs)
                        if let statusText, !statusText.isEmpty {
                            Text(statusText)
                                .font(.system(size: config.scaledFont(10), weight: .semibold, design: config.fontDesign))
                                .foregroundStyle(resolvedStatusColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(resolvedStatusColor.opacity(0.11), in: Capsule())
                        }
                    }

                    HStack(spacing: LG.Space.xs) {
                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                        if let tagText, !tagText.isEmpty {
                            Text(tagText)
                                .font(.system(size: config.scaledFont(10), weight: .semibold, design: config.fontDesign))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.primary.opacity(0.06), in: Capsule())
                        }
                        Spacer(minLength: LG.Space.xs)
                        if showsChevron {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(insets)
            .lgCard(radius: LG.Radius.md, tint: resolvedTint)
            .environment(\.lgComponentConfig, cardConfig)
            .contentShape(RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous))
        }
        .accessibilityValue(statusText ?? "")
        .accessibilityHint(accessibilityHint ?? "")
    }
}

public extension LGActionCard where Icon == LGIconBadge {
    /// Convenience initializer rendering an `LGIconBadge` from optional raw image data and SF Symbol fallback.
    init(
        title: String,
        subtitle: String? = nil,
        tagText: String? = nil,
        statusText: String? = nil,
        statusTint: Color? = nil,
        iconData: Data? = nil,
        systemImage: String = "square.grid.2x2",
        iconSize: CGFloat = 32,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        showsChevron: Bool = true,
        accessibilityHint: String? = nil,
        action: @escaping () -> Void
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            tagText: tagText,
            statusText: statusText,
            statusTint: statusTint,
            tint: tint,
            cornerRadius: cornerRadius,
            showsChevron: showsChevron,
            accessibilityHint: accessibilityHint,
            action: action,
            icon: {
                LGIconBadge(imageData: iconData, fallbackSymbol: systemImage, size: iconSize)
            }
        )
    }
}

/// Task progress card with header, tabular percentage, gradient progress bar, active item line, and optional footer pills.
public struct LGTaskProgressCard<Footer: View>: View {
    public let title: String
    public var systemImage: String?
    public var isActive: Bool
    public var statusText: String?
    public let current: Int
    public let total: Int
    public var activeItemName: String?
    public var detail: String?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var footer: () -> Footer

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        title: String,
        systemImage: String? = nil,
        isActive: Bool = false,
        statusText: String? = nil,
        current: Int,
        total: Int,
        activeItemName: String? = nil,
        detail: String? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder footer: @escaping () -> Footer
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isActive = isActive
        self.statusText = statusText
        self.current = current
        self.total = total
        self.activeItemName = activeItemName
        self.detail = detail
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.footer = footer
    }

    public var body: some View {
        let fraction = LGTaskProgressMath.fraction(current: current, total: total)
        let percentage = LGTaskProgressMath.percentage(current: current, total: total)
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let radiusResolution = LGTaskProgressMath.resolvedCardRadius(
            explicit: cornerRadius,
            override: overrides.cornerRadius,
            base: LG.Radius.md,
            config: config
        )
        let cardConfig: LGComponentConfig = {
            guard let custom = radiusResolution.explicitOverride else { return config }
            var next = config
            next.customCardRadius = custom
            return next
        }()
        let padH = config.scaledSpace(LG.Space.md)
        let padV = config.scaledSpace(LG.Space.sm + 2)
        let insets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: padV, leading: padH, bottom: padV, trailing: padH))
        let scale = overrides.resolvedAnimationScale()
        let anim: Animation? = (reduceMotion || config.motion == .instant || scale == 0)
            ? nil
            : (scale == 1 ? LG.Motion.content : LG.Motion.content.speed(1 / scale))

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack(alignment: .center, spacing: LG.Space.sm) {
                LGSectionHeader(
                    title: title,
                    systemImage: systemImage ?? (isActive ? "bolt.horizontal.circle" : "chart.line.uptrend.xyaxis")
                )
                if let statusText, !statusText.isEmpty {
                    Text(statusText)
                        .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                        .foregroundStyle(isActive ? resolvedTint : .secondary)
                }
                Spacer(minLength: LG.Space.sm)
                Text("\(percentage)%")
                    .font(.system(size: config.scaledFont(24), weight: .light, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText(value: Double(percentage)))
                    .animation(anim, value: percentage)
                    .accessibilityLabel("\(title) \(percentage)%")
            }

            LGGradientProgressBar(fraction: fraction, glow: isActive, tint: resolvedTint)
                .accessibilityElement()
                .accessibilityLabel(title)
                .accessibilityValue("\(percentage)%")

            HStack(alignment: .firstTextBaseline, spacing: LG.Space.sm) {
                Text("\(max(0, current)) / \(max(0, total))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if let activeItemName, !activeItemName.isEmpty {
                    Spacer(minLength: LG.Space.xs)
                    Text(activeItemName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.tertiary)
                        .lgTooltip(activeItemName)
                }
                Spacer(minLength: 0)
            }
            .font(.system(size: config.scaledFont(11), design: config.fontDesign))

            if let detail, !detail.isEmpty {
                HStack(spacing: LG.Space.xs) {
                    Image(systemName: "arrow.left.arrow.right.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(resolvedTint)
                        .accessibilityHidden(true)
                    Text(detail)
                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 0)
                }
                .transition(.opacity)
            }

            footer()
        }
        .padding(insets)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lgCard(radius: LG.Radius.md, tint: isActive ? resolvedTint : nil)
        .environment(\.lgComponentConfig, cardConfig)
    }
}

public extension LGTaskProgressCard where Footer == EmptyView {
    init(
        title: String,
        systemImage: String? = nil,
        isActive: Bool = false,
        statusText: String? = nil,
        current: Int,
        total: Int,
        activeItemName: String? = nil,
        detail: String? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.init(
            title: title,
            systemImage: systemImage,
            isActive: isActive,
            statusText: statusText,
            current: current,
            total: total,
            activeItemName: activeItemName,
            detail: detail,
            tint: tint,
            cornerRadius: cornerRadius,
            footer: { EmptyView() }
        )
    }
}
