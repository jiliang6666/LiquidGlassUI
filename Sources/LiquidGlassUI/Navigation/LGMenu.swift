import SwiftUI

/// Descriptor for an entry inside `LGMenu`.
public struct LGMenuItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var systemImage: String?
    public var badge: Int?
    public var isDisabled: Bool
    public var children: [LGMenuItem]

    public var hasChildren: Bool { !children.isEmpty }

    public init(
        id: String,
        title: String,
        systemImage: String? = nil,
        badge: Int? = nil,
        isDisabled: Bool = false,
        children: [LGMenuItem] = []
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.badge = badge
        self.isDisabled = isDisabled
        self.children = children
    }
}

/// Standalone horizontal or vertical themed glass navigation menu supporting nested submenus,
/// badges, active indicator transitions, and collapsible vertical mode.
public struct LGMenu: View {
    public enum Axis: Sendable {
        case horizontal
        case vertical
    }

    public let items: [LGMenuItem]
    @Binding public var activeID: String
    public var axis: Axis
    public var isCollapsed: Bool
    public var onSelect: ((String) -> Void)?

    @State private var expandedGroups: Set<String> = []
    @State private var openHorizontalSubmenuID: String?
    @Namespace private var menuIndicatorNS

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        items: [LGMenuItem],
        activeID: Binding<String>,
        axis: Axis = .vertical,
        isCollapsed: Bool = false,
        onSelect: ((String) -> Void)? = nil
    ) {
        self.items = items
        _activeID = activeID
        self.axis = axis
        self.isCollapsed = isCollapsed
        self.onSelect = onSelect
    }

    public var body: some View {
        Group {
            switch axis {
            case .horizontal:
                horizontalMenu
            case .vertical:
                verticalMenu
            }
        }
        .onAppear { expandActiveParents() }
        .onChange(of: activeID) { _, _ in expandActiveParents() }
    }

    private func expandActiveParents() {
        for item in items where containsActiveChild(item) {
            expandedGroups.insert(item.id)
        }
    }

    private func containsActiveChild(_ item: LGMenuItem) -> Bool {
        item.children.contains { $0.id == activeID || containsActiveChild($0) }
    }

    private func select(_ item: LGMenuItem) {
        guard !item.isDisabled else { return }
        withAnimation(reduceMotion || config.motion == .instant ? nil : config.motion.animation) {
            activeID = item.id
        }
        onSelect?(item.id)
    }

    // MARK: - Horizontal

    private var horizontalMenu: some View {
        HStack(spacing: config.scaledSpace(4)) {
            ForEach(items) { item in
                let isSelected = activeID == item.id || containsActiveChild(item)
                if item.hasChildren {
                    Button {
                        openHorizontalSubmenuID = openHorizontalSubmenuID == item.id ? nil : item.id
                    } label: {
                        horizontalLabel(item, isSelected: isSelected, hasChevron: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(item.isDisabled)
                    .popover(
                        isPresented: Binding(
                            get: { openHorizontalSubmenuID == item.id },
                            set: { if !$0 && openHorizontalSubmenuID == item.id { openHorizontalSubmenuID = nil } }
                        ),
                        arrowEdge: .bottom
                    ) {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(item.children) { child in
                                submenuRow(child)
                            }
                        }
                        .padding(6)
                        .frame(minWidth: 170)
                        .lgPopoverBody()
                    }
                } else {
                    LGFocusButton(
                        cornerRadius: config.scaledRadius(LG.Radius.sm),
                        isEnabled: !item.isDisabled,
                        accessibilityText: item.title,
                        interaction: .row,
                        selected: isSelected,
                        liftsOnHover: false,
                        scalesCornerRadius: false,
                        action: { select(item) }
                    ) { hovered in
                        horizontalLabel(item, isSelected: isSelected, hasChevron: false, hovered: hovered)
                    }
                }
            }
        }
        .padding(4)
        .lgPanelGlass(radius: config.scaledRadius(LG.Radius.md))
    }

    private func horizontalLabel(_ item: LGMenuItem, isSelected: Bool, hasChevron: Bool, hovered: Bool = false) -> some View {
        HStack(spacing: 6) {
            if let icon = item.systemImage {
                Image(systemName: icon)
                    .font(.system(size: config.scaledFont(12), weight: .medium))
            }
            Text(item.title)
                .font(.system(size: config.scaledFont(12), weight: isSelected ? .semibold : .medium, design: config.fontDesign))
                .lineLimit(1)
            if let badge = item.badge, badge > 0 {
                LGBadge(count: badge, style: .soft)
            }
            if hasChevron {
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(isSelected ? theme.accent : (item.isDisabled ? Color.primary.opacity(0.35) : (hovered ? Color.primary : .secondary)))
        .padding(.horizontal, config.scaledSpace(12))
        .padding(.vertical, config.scaledSpace(7))
        .background {
            let radius = config.scaledRadius(LG.Radius.sm)
            if isSelected {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(theme.selectionFill)
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(theme.accent.opacity(0.28), lineWidth: config.borderWidth(0.6))
                    }
                    .matchedGeometryEffect(id: "lg.menu.horiz.active", in: menuIndicatorNS)
            } else if hovered && !item.isDisabled {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(theme.selectionFill.opacity(0.58))
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: config.scaledRadius(LG.Radius.sm), style: .continuous))
    }

    // MARK: - Vertical

    private var verticalMenu: some View {
        VStack(alignment: .leading, spacing: config.scaledSpace(2)) {
            ForEach(items) { item in
                verticalNode(item, depth: 0)
            }
        }
        .padding(config.scaledSpace(6))
        .lgPanelGlass(radius: config.scaledRadius(LG.Radius.md))
    }

    private func verticalNode(_ item: LGMenuItem, depth: Int) -> AnyView {
        let isSelected = activeID == item.id
        let isExpanded = expandedGroups.contains(item.id)
        let groupActive = item.hasChildren && containsActiveChild(item)
        let radius = config.scaledRadius(LG.Radius.sm)

        return AnyView(
            VStack(alignment: .leading, spacing: 2) {
                LGFocusButton(
                    cornerRadius: radius,
                    isEnabled: !item.isDisabled,
                    accessibilityText: item.title,
                    interaction: .row,
                    selected: isSelected,
                    liftsOnHover: false,
                    scalesCornerRadius: false,
                    action: {
                        if item.hasChildren && !isCollapsed {
                            withAnimation(reduceMotion || config.motion == .instant ? nil : config.motion.animation) {
                                if isExpanded {
                                    expandedGroups.remove(item.id)
                                } else {
                                    expandedGroups.insert(item.id)
                                }
                            }
                        } else {
                            select(item)
                        }
                    }
                ) { hovered in
                    HStack(spacing: config.scaledSpace(8)) {
                        if depth > 0 && !isCollapsed {
                            Spacer().frame(width: CGFloat(depth) * 14)
                        }
                        if let icon = item.systemImage {
                            Image(systemName: icon)
                                .font(.system(size: config.scaledFont(13), weight: .medium))
                                .frame(width: 18)
                        }
                        if !isCollapsed {
                            Text(item.title)
                                .font(.system(size: config.scaledFont(12.5), weight: (isSelected || groupActive) ? .semibold : .regular, design: config.fontDesign))
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            if let badge = item.badge, badge > 0 {
                                LGBadge(count: badge, style: .soft)
                            }
                            if item.hasChildren {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            }
                        }
                    }
                    .foregroundStyle(
                        (isSelected || groupActive)
                            ? theme.accent
                            : (item.isDisabled ? Color.primary.opacity(0.35) : (hovered ? Color.primary : .secondary))
                    )
                    .padding(.horizontal, config.scaledSpace(isCollapsed ? 8 : 10))
                    .padding(.vertical, config.scaledSpace(7))
                    .frame(maxWidth: isCollapsed ? nil : .infinity, alignment: isCollapsed ? .center : .leading)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: radius, style: .continuous)
                                .fill(theme.selectionFill)
                                .overlay {
                                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                                        .strokeBorder(theme.accent.opacity(0.28), lineWidth: config.borderWidth(0.6))
                                }
                                .matchedGeometryEffect(id: "lg.menu.vert.active", in: menuIndicatorNS)
                        } else if hovered && !item.isDisabled {
                            RoundedRectangle(cornerRadius: radius, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                }
                .lgTooltip(isCollapsed ? item.title : "")

                if item.hasChildren && isExpanded && !isCollapsed {
                    ForEach(item.children) { child in
                        verticalNode(child, depth: depth + 1)
                    }
                }
            }
        )
    }

    private func submenuRow(_ item: LGMenuItem) -> some View {
        let isSelected = activeID == item.id
        let radius = config.scaledRadius(LG.Radius.sm)
        return LGFocusButton(
            cornerRadius: radius,
            isEnabled: !item.isDisabled,
            accessibilityText: item.title,
            interaction: .row,
            selected: isSelected,
            liftsOnHover: false,
            scalesCornerRadius: false,
            action: {
                openHorizontalSubmenuID = nil
                select(item)
            }
        ) { hovered in
            HStack(spacing: LG.Space.sm) {
                if let icon = item.systemImage {
                    Image(systemName: icon)
                        .font(.system(size: config.scaledFont(12), weight: .medium))
                        .foregroundStyle(isSelected ? theme.accent : theme.icon)
                        .frame(width: 16)
                }
                Text(item.title)
                    .font(.system(size: config.scaledFont(12), weight: isSelected ? .semibold : .regular, design: config.fontDesign))
                    .foregroundStyle(isSelected ? theme.accent : (item.isDisabled ? Color.primary.opacity(0.35) : .primary))
                Spacer(minLength: 10)
                if let badge = item.badge, badge > 0 {
                    LGBadge(count: badge, style: .soft)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                !item.isDisabled
                    ? (isSelected ? theme.selectionFill : (hovered ? theme.selectionFill.opacity(0.58) : .clear))
                    : .clear,
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }
}
