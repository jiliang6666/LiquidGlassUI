import SwiftUI

public enum LGPageHeaderPresentation: Equatable, Sendable {
    case prominent
    case compact
}

/// Consistent page header with icon well, title, optional subtitle, count badge, and trailing slot.
public struct LGPageHeader<Trailing: View>: View {
    public let systemImage: String
    public var tint: Color?
    public let title: String
    public var subtitle: String?
    public var badge: Int?
    public var badgeTint: Color?
    public var presentation: LGPageHeaderPresentation
    public var cornerRadius: CGFloat?
    public var height: CGFloat?
    @ViewBuilder public var trailing: () -> Trailing

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        systemImage: String,
        tint: Color? = nil,
        title: String,
        subtitle: String? = nil,
        badge: Int? = nil,
        badgeTint: Color? = nil,
        presentation: LGPageHeaderPresentation = .prominent,
        cornerRadius: CGFloat? = nil,
        height: CGFloat? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.systemImage = systemImage
        self.tint = tint
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
        self.badgeTint = badgeTint
        self.presentation = presentation
        self.cornerRadius = cornerRadius
        self.height = height
        self.trailing = trailing
    }

    public var body: some View {
        let explicitTint = tint ?? overrides.tint
        let resolvedTint = explicitTint ?? theme.accent
        let resolvedBadgeTint = badgeTint ?? theme.warning
        let iconRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.md, config: config)
        let contentInsets = overrides.resolvedContentInsets(
            fallback: EdgeInsets(
                top: presentation == .compact ? 10 : 12,
                leading: 20,
                bottom: presentation == .compact ? 10 : 12,
                trailing: 20
            )
        )
        HStack(spacing: presentation == .compact ? LG.Space.sm : LG.Space.md) {
            if presentation == .prominent {
                Image(systemName: systemImage)
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(explicitTint == nil ? AnyShapeStyle(theme.accentGradient) : AnyShapeStyle(resolvedTint))
                    .frame(width: 40, height: 40)
                    .background(resolvedTint.opacity(0.10), in: RoundedRectangle(cornerRadius: iconRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: iconRadius, style: .continuous)
                            .strokeBorder(
                                explicitTint.map { $0.opacity(0.38) } ?? theme.selectionStroke.opacity(0.38),
                                lineWidth: config.borderWidth(0.75)
                            )
                    }
                    .accessibilityHidden(true)
            } else {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(resolvedTint)
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: config.scaledFont(presentation == .compact ? 17 : 20), weight: .semibold, design: config.fontDesign))
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            if let badge {
                LGBadge(count: badge, tint: resolvedBadgeTint, style: .soft)
            }

            Spacer(minLength: LG.Space.md)
            trailing()
                .controlSize(presentation == .compact ? .regular : .large)
        }
        .padding(contentInsets)
        .frame(maxWidth: .infinity, minHeight: height.map { max(16, $0) }, alignment: .leading)
        .background(
            theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                ? theme.windowBase.opacity(0.24)
                : theme.windowBase.opacity(0.96)
        )
    }
}
