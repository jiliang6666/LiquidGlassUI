import SwiftUI

/// Descriptor for a sidebar navigation item or tool entry.
public struct LGSidebarItem: Identifiable {
    public let id: String
    public let title: String
    public let systemImage: String
    public var badge: Int
    public var isBusy: Bool
    public var isEnabled: Bool
    public var isSelected: Bool
    public let action: () -> Void

    public init(
        id: String,
        title: String,
        systemImage: String,
        badge: Int = 0,
        isBusy: Bool = false,
        isEnabled: Bool = true,
        isSelected: Bool = false,
        action: @escaping () -> Void
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.badge = badge
        self.isBusy = isBusy
        self.isEnabled = isEnabled
        self.isSelected = isSelected
        self.action = action
    }
}

/// Generic collapsible sidebar supporting primary navigation, scrollable tools section, and footer items.
public struct LGSidebar<BrandIcon: View>: View {
    public let primaryItems: [LGSidebarItem]
    public var secondarySectionTitle: String?
    public var secondaryItems: [LGSidebarItem]
    public var footerItems: [LGSidebarItem]
    @Binding public var isCollapsed: Bool
    public var expandedWidth: CGFloat
    public var collapsedWidth: CGFloat
    public var topSafeInset: CGFloat
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var rowHeight: CGFloat?
    @ViewBuilder public var brandIcon: () -> BrandIcon

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        primaryItems: [LGSidebarItem],
        secondarySectionTitle: String? = nil,
        secondaryItems: [LGSidebarItem] = [],
        footerItems: [LGSidebarItem] = [],
        isCollapsed: Binding<Bool>,
        expandedWidth: CGFloat = LG.Layout.sidebarWidth,
        collapsedWidth: CGFloat = LG.Layout.sidebarCollapsedWidth,
        topSafeInset: CGFloat = 44,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        rowHeight: CGFloat? = nil,
        @ViewBuilder brandIcon: @escaping () -> BrandIcon
    ) {
        self.primaryItems = primaryItems
        self.secondarySectionTitle = secondarySectionTitle
        self.secondaryItems = secondaryItems
        self.footerItems = footerItems
        _isCollapsed = isCollapsed
        self.expandedWidth = expandedWidth
        self.collapsedWidth = collapsedWidth
        self.topSafeInset = topSafeInset
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.rowHeight = rowHeight
        self.brandIcon = brandIcon
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var hasTintOverride: Bool {
        tint != nil || overrides.tint != nil
    }

    private var resolvedRadius: CGFloat {
        overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
    }

    private var hasRadiusOverride: Bool {
        cornerRadius != nil || overrides.cornerRadius != nil
    }

    private var resolvedRowHeight: CGFloat {
        overrides.resolvedControlHeight(explicit: rowHeight, fallback: max(28, config.scaledSpace(32)))
    }

    private var panelAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, scale > 0 else { return nil }
        return scale == 1 ? LG.Motion.panel : LG.Motion.panel.speed(1 / scale)
    }

    private var contentInsets: EdgeInsets {
        overrides.resolvedContentInsets(
            fallback: EdgeInsets(
                top: topSafeInset,
                leading: isCollapsed ? LG.Space.md : LG.Space.sm,
                bottom: LG.Space.md,
                trailing: isCollapsed ? LG.Space.md : LG.Space.sm
            )
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brandHeader
                .padding(.bottom, LG.Space.lg)

            VStack(spacing: LG.Space.xxs) {
                ForEach(primaryItems) { item in
                    row(item, identifierPrefix: "lg.sidebar.primary")
                }
            }

            if !secondaryItems.isEmpty {
                Group {
                    if isCollapsed {
                        Rectangle()
                            .fill(theme.border)
                            .frame(height: config.borderWidth(0.5))
                            .padding(.horizontal, LG.Space.sm)
                    } else if let secondarySectionTitle {
                        Text(secondarySectionTitle)
                            .font(.system(size: config.scaledFont(11), weight: .semibold, design: config.fontDesign))
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, LG.Space.sm)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                .padding(.top, LG.Space.xl)
                .padding(.bottom, LG.Space.xs)

                ScrollView {
                    VStack(spacing: LG.Space.xxs) {
                        ForEach(secondaryItems) { item in
                            row(item, identifierPrefix: "lg.sidebar.secondary")
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }

            Spacer(minLength: LG.Space.md)

            if !footerItems.isEmpty {
                VStack(spacing: LG.Space.xxs) {
                    ForEach(footerItems) { item in
                        row(item, identifierPrefix: "lg.sidebar.footer")
                    }
                }
            }
        }
        .padding(contentInsets)
        .frame(width: isCollapsed ? collapsedWidth : expandedWidth)
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(LGStrings.text("lg.sidebar.nav", defaultValue: "主导航"))
    }

    private var brandHeader: some View {
        let toggleLabel = isCollapsed
            ? LGStrings.text("lg.sidebar.expand", defaultValue: "展开侧边栏")
            : LGStrings.text("lg.sidebar.collapse", defaultValue: "收起侧边栏")
        let buttonRadius = hasRadiusOverride ? resolvedRadius : LG.Radius.sm
        return HStack(spacing: LG.Space.sm) {
            if !isCollapsed {
                brandIcon()
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
            }
            LGFocusButton(
                cornerRadius: buttonRadius,
                accessibilityText: toggleLabel,
                chrome: LGFocusChrome(cornerRadius: buttonRadius, minWidth: 28, minHeight: 28),
                scalesCornerRadius: !hasRadiusOverride,
                action: {
                    withAnimation(panelAnimation) {
                        isCollapsed.toggle()
                    }
                }
            ) { _ in
                Image(systemName: "sidebar.leading")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .lgTooltip(toggleLabel)
            .accessibilityIdentifier("lg.sidebar.toggle")
        }
        .frame(maxWidth: .infinity, alignment: isCollapsed ? .center : .leading)
        .padding(.horizontal, isCollapsed ? 0 : LG.Space.xs)
    }

    private func row(_ item: LGSidebarItem, identifierPrefix: String) -> some View {
        let rowRadius = hasRadiusOverride ? resolvedRadius : LG.Radius.sm
        let useCustomSelectedFill = item.isSelected && hasTintOverride
        let useCustomShape = hasRadiusOverride && (config.corners != .standard || resolvedRadius < 2)
        return LGFocusButton(
            cornerRadius: rowRadius,
            isEnabled: item.isEnabled,
            accessibilityText: item.title,
            interaction: .feature,
            selected: item.isSelected,
            liftsOnHover: false,
            chrome: LGFocusChrome(
                selected: (useCustomSelectedFill || useCustomShape) ? false : item.isSelected,
                cornerRadius: rowRadius,
                minWidth: 0,
                minHeight: resolvedRowHeight
            ),
            scalesCornerRadius: !hasRadiusOverride,
            action: item.action
        ) { _ in
            HStack(spacing: LG.Space.sm) {
                ZStack {
                    Image(systemName: item.systemImage).opacity(item.isBusy ? 0 : 1)
                    if item.isBusy { ProgressView().controlSize(.small) }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(item.isSelected ? AnyShapeStyle(resolvedTint) : AnyShapeStyle(.secondary))
                .frame(width: 18)
                .overlay(alignment: .topTrailing) {
                    if item.badge > 0 && isCollapsed {
                        Circle().fill(theme.danger).frame(width: 8, height: 8).offset(x: 4, y: -3)
                    }
                }
                if !isCollapsed {
                    Text(item.title)
                        .font(.system(size: config.scaledFont(13), weight: item.isSelected ? .semibold : .regular, design: config.fontDesign))
                        .foregroundStyle(item.isSelected ? .primary : .secondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                if item.badge > 0 && !isCollapsed {
                    LGBadge(count: item.badge, tint: theme.danger)
                }
            }
            .padding(.horizontal, LG.Space.sm)
            .frame(maxWidth: .infinity, minHeight: resolvedRowHeight, alignment: isCollapsed ? .center : .leading)
            .background {
                if item.isSelected && (useCustomSelectedFill || useCustomShape) {
                    RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
                        .fill(useCustomSelectedFill ? resolvedTint.opacity(theme.isDark ? 0.22 : 0.14) : theme.selectionFill)
                }
            }
            .contentShape(Rectangle())
        }
        .lgTooltip(isCollapsed ? item.title : "")
        .accessibilityIdentifier("\(identifierPrefix).\(item.id)")
        .accessibilityAddTraits(item.isSelected ? .isSelected : [])
    }
}

public extension LGSidebar where BrandIcon == AnyView {
    init(
        brandSymbol: String = "sparkles",
        primaryItems: [LGSidebarItem],
        secondarySectionTitle: String? = nil,
        secondaryItems: [LGSidebarItem] = [],
        footerItems: [LGSidebarItem] = [],
        isCollapsed: Binding<Bool>,
        expandedWidth: CGFloat = LG.Layout.sidebarWidth,
        collapsedWidth: CGFloat = LG.Layout.sidebarCollapsedWidth,
        topSafeInset: CGFloat = 44,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        rowHeight: CGFloat? = nil
    ) {
        self.init(
            primaryItems: primaryItems,
            secondarySectionTitle: secondarySectionTitle,
            secondaryItems: secondaryItems,
            footerItems: footerItems,
            isCollapsed: isCollapsed,
            expandedWidth: expandedWidth,
            collapsedWidth: collapsedWidth,
            topSafeInset: topSafeInset,
            tint: tint,
            cornerRadius: cornerRadius,
            rowHeight: rowHeight
        ) {
            AnyView(LGDefaultBrandIcon(symbol: brandSymbol, tint: tint, cornerRadius: cornerRadius))
        }
    }
}

private struct LGDefaultBrandIcon: View {
    let symbol: String
    var tint: Color? = nil
    var cornerRadius: CGFloat? = nil
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    var body: some View {
        let explicitTint = tint ?? overrides.tint
        let resolvedAccent = explicitTint ?? theme.accent
        let radius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Image(systemName: symbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(explicitTint.map { AnyShapeStyle($0) } ?? AnyShapeStyle(theme.accentGradient))
            .frame(width: 28, height: 28)
            .background(resolvedAccent.opacity(0.12), in: shape)
            .overlay {
                shape.strokeBorder(resolvedAccent.opacity(0.22), lineWidth: config.borderWidth(0.8))
            }
    }
}
