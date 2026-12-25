import SwiftUI

/// Full-featured underline/card tabs supporting horizontal scrolling, closable items, and add button
/// (complementing pill-styled `LGSegmentedTabs`).
public struct LGTabs: View {
    public enum Style: Sendable {
        case underline
        case card
    }

    public let items: [LGTabItem]
    @Binding public var selection: String
    public var style: Style
    public var closable: Bool
    public var onClose: ((String) -> Void)?
    public var onAdd: (() -> Void)?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var height: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var underlineNS

    public init(
        items: [LGTabItem],
        selection: Binding<String>,
        style: Style = .underline,
        closable: Bool = false,
        onClose: ((String) -> Void)? = nil,
        onAdd: (() -> Void)? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        height: CGFloat? = nil
    ) {
        self.items = items
        _selection = selection
        self.style = style
        self.closable = closable
        self.onClose = onClose
        self.onAdd = onAdd
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.height = height
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var resolvedCardRadius: CGFloat {
        overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
    }

    private var resolvedTabHeight: CGFloat? {
        guard height != nil || overrides.controlHeight != nil else { return nil }
        return overrides.resolvedControlHeight(explicit: height, fallback: 30)
    }

    private var selectionAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return scale == 1 ? LG.Motion.selection : LG.Motion.selection.speed(1 / scale)
    }

    public var body: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: style == .card ? 6 : 14) {
                    ForEach(items) { item in
                        tabCell(item)
                    }
                }
                .padding(.horizontal, 2)
            }
            if let onAdd {
                LGIconButton(systemImage: "plus", label: LGStrings.text("lg.tabs.add", defaultValue: "新增标签页"), size: 26, action: onAdd)
            }
        }
        .overlay(alignment: .bottom) {
            if style == .underline {
                Rectangle().fill(theme.border.opacity(0.55)).frame(height: config.borderWidth(0.75))
            }
        }
        .animation(selectionAnimation, value: selection)
    }

    private func tabCell(_ item: LGTabItem) -> some View {
        let selected = selection == item.id
        let cardRadius = resolvedCardRadius
        let focusRadius = style == .card ? (cornerRadius != nil || overrides.cornerRadius != nil ? cardRadius : LG.Radius.sm) : 4
        return HStack(spacing: 6) {
            LGFocusButton(
                cornerRadius: focusRadius,
                accessibilityText: item.title,
                interaction: .tab,
                selected: selected,
                liftsOnHover: false,
                scalesCornerRadius: !(cornerRadius != nil || overrides.cornerRadius != nil),
                action: {
                    withAnimation(selectionAnimation) {
                        selection = item.id
                    }
                }
            ) { hovered in
                HStack(spacing: 5) {
                    if let icon = item.systemImage {
                        Image(systemName: icon)
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    Text(item.title)
                        .font(.system(size: config.scaledFont(12), weight: selected ? .semibold : .medium, design: config.fontDesign))
                        .lineLimit(1)
                }
                .foregroundStyle(selected ? resolvedTint : (hovered ? Color.primary : .secondary))
                .padding(.horizontal, style == .card ? 10 : 4)
                .padding(.vertical, resolvedTabHeight == nil ? 7 : 0)
                .frame(minHeight: resolvedTabHeight)
                .contentShape(Rectangle())
            }
            if closable, let onClose {
                LGIconButton(systemImage: "xmark", label: LGStrings.formatted("lg.tabs.close", defaultValue: "关闭 %@", item.title), tooltip: "", size: 18) {
                    onClose(item.id)
                }
                .padding(.trailing, style == .card ? 4 : 0)
            }
        }
        .background {
            if style == .card {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: false)
                RoundedRectangle(cornerRadius: cardRadius, style: .continuous)
                    .fill(
                        selected
                            ? (usesGlass
                                ? AnyShapeStyle(
                                    LinearGradient(
                                        colors: theme.isDark
                                            ? [Color.white.opacity(0.16), Color.white.opacity(0.08)]
                                            : [Color.white.opacity(0.76), theme.windowBase.opacity(0.46)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                : AnyShapeStyle(theme.windowBase.opacity(theme.isDark ? 0.56 : 0.78)))
                            : AnyShapeStyle(usesGlass ? Color.white.opacity(theme.isDark ? 0.04 : 0.18) : Color.primary.opacity(0.03))
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: cardRadius, style: .continuous)
                            .strokeBorder(
                                selected
                                    ? resolvedTint.opacity(usesGlass ? 0.34 : 0.45)
                                    : (usesGlass ? Color.white.opacity(theme.isDark ? 0.14 : 0.52) : theme.border.opacity(0.4)),
                                lineWidth: config.borderWidth(0.65)
                            )
                    }
            }
        }
        .overlay(alignment: .bottom) {
            if style == .underline && selected {
                Capsule()
                    .fill(resolvedTint)
                    .frame(height: 2)
                    .matchedGeometryEffect(id: "lg.tabs.underline", in: underlineNS)
            }
        }
    }
}

/// Action descriptor for `LGDropdown`.
public struct LGDropdownItem: Identifiable {
    public let id: String
    public let title: String
    public var systemImage: String?
    public var shortcut: String?
    public var isDestructive: Bool
    public var isDisabled: Bool
    public var showsDividerAfter: Bool
    public let action: () -> Void

    public init(
        id: String? = nil,
        title: String,
        systemImage: String? = nil,
        shortcut: String? = nil,
        isDestructive: Bool = false,
        isDisabled: Bool = false,
        showsDividerAfter: Bool = false,
        action: @escaping () -> Void
    ) {
        // Stable identity: a fresh UUID per body pass would rebuild rows and drop hover state.
        self.id = id ?? title
        self.title = title
        self.systemImage = systemImage
        self.shortcut = shortcut
        self.isDestructive = isDestructive
        self.isDisabled = isDisabled
        self.showsDividerAfter = showsDividerAfter
        self.action = action
    }
}

/// Fully custom glass dropdown menu avoiding default opaque white system popups.
public struct LGDropdown<Trigger: View>: View {
    public let items: [LGDropdownItem]
    public var arrowEdge: Edge
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var trigger: () -> Trigger

    @State private var isOpen = false
    @State private var measuredListHeight: CGFloat = 0
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        items: [LGDropdownItem],
        arrowEdge: Edge = .bottom,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder trigger: @escaping () -> Trigger
    ) {
        self.items = items
        self.arrowEdge = arrowEdge
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.trigger = trigger
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint
        let rowRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let hoverFill = resolvedTint.map { $0.opacity(theme.isDark ? 0.16 : 0.10) } ?? theme.selectionFill.opacity(0.58)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6))
        Button { isOpen.toggle() } label: {
            trigger()
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isOpen, arrowEdge: arrowEdge) {
            let maxPopoverHeight: CGFloat = 280
            let estimatedHeight = min(maxPopoverHeight, CGFloat(max(1, items.count)) * 32 + contentInsets.top + contentInsets.bottom)
            let resolvedHeight = measuredListHeight > 0 ? min(measuredListHeight, maxPopoverHeight) : estimatedHeight
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(items) { item in
                        LGFocusButton(
                            cornerRadius: (cornerRadius != nil || overrides.cornerRadius != nil) ? rowRadius : LG.Radius.sm,
                            isEnabled: !item.isDisabled,
                            accessibilityText: item.title,
                            interaction: .row,
                            liftsOnHover: false,
                            scalesCornerRadius: !(cornerRadius != nil || overrides.cornerRadius != nil),
                            action: {
                                isOpen = false
                                item.action()
                            }
                        ) { hovered in
                            HStack(spacing: LG.Space.sm) {
                                if let icon = item.systemImage {
                                    Image(systemName: icon)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(item.isDestructive ? theme.danger : theme.icon)
                                        .frame(width: 16)
                                }
                                Text(item.title)
                                    .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                                    .foregroundStyle(item.isDestructive ? theme.danger : (item.isDisabled ? Color.primary.opacity(0.38) : .primary))
                                Spacer(minLength: 16)
                                if let shortcut = item.shortcut {
                                    Text(shortcut)
                                        .font(.system(size: config.scaledFont(10.5)).monospaced())
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                hovered && !item.isDisabled ? hoverFill : .clear,
                                in: RoundedRectangle(cornerRadius: rowRadius, style: .continuous)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: rowRadius, style: .continuous))
                        }
                        if item.showsDividerAfter {
                            LGSoftDivider().padding(.vertical, 3)
                        }
                    }
                }
                .padding(contentInsets)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    if abs(measuredListHeight - height) > 0.5 {
                        measuredListHeight = height
                    }
                }
            }
            .frame(minWidth: 180, idealHeight: resolvedHeight, maxHeight: maxPopoverHeight)
            .fixedSize(horizontal: false, vertical: measuredListHeight > 0 && measuredListHeight <= maxPopoverHeight)
            .lgPopoverBody()
        }
    }
}

/// Floating glass back-to-top button appearing automatically once `scrollOffset >= threshold`.
public struct LGBacktop: View {
    public let scrollOffset: CGFloat
    public var threshold: CGFloat
    public var tint: Color?
    public let onTap: () -> Void

    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(scrollOffset: CGFloat, threshold: CGFloat = 180, tint: Color? = nil, onTap: @escaping () -> Void) {
        self.scrollOffset = scrollOffset
        self.threshold = threshold
        self.tint = tint
        self.onTap = onTap
    }

    public var body: some View {
        let scale = overrides.resolvedAnimationScale()
        let anim: Animation? = (reduceMotion || scale == 0) ? nil : (scale == 1 ? LG.Motion.panel : LG.Motion.panel.speed(1 / scale))
        Group {
            if scrollOffset >= threshold {
                LGFloatingActionButton(
                    systemImage: "arrow.up",
                    label: LGStrings.text("lg.backtop", defaultValue: "回到顶部"),
                    size: 40,
                    tone: .chrome,
                    tint: tint ?? overrides.tint,
                    action: onTap
                )
                .transition(reduceMotion || scale == 0 ? .opacity : LGMotion.scaleFadeTransition)
            }
        }
        .animation(anim, value: scrollOffset >= threshold)
    }
}

/// Anchor section-index strip highlighting the currently active section.
public struct LGAnchor: View {
    public let sections: [LGTabItem]
    @Binding public var activeID: String
    public var tint: Color?
    public let onSelect: (String) -> Void

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Namespace private var anchorNS

    public init(
        sections: [LGTabItem],
        activeID: Binding<String>,
        tint: Color? = nil,
        onSelect: @escaping (String) -> Void
    ) {
        self.sections = sections
        _activeID = activeID
        self.tint = tint
        self.onSelect = onSelect
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        VStack(alignment: .leading, spacing: 2) {
            ForEach(sections) { section in
                let isActive = activeID == section.id
                HStack(spacing: LG.Space.sm) {
                    ZStack {
                        Rectangle()
                            .fill(theme.border.opacity(0.45))
                            .frame(width: 1.5, height: 22)
                        if isActive {
                            Capsule()
                                .fill(resolvedTint)
                                .frame(width: 2.5, height: 18)
                                .matchedGeometryEffect(id: "lg.anchor.bar", in: anchorNS)
                        }
                    }
                    LGFocusButton(
                        cornerRadius: 6,
                        accessibilityText: section.title,
                        liftsOnHover: false,
                        action: {
                            activeID = section.id
                            onSelect(section.id)
                        }
                    ) { hovered in
                        Text(section.title)
                            .font(.system(size: config.scaledFont(11), weight: isActive ? .semibold : .regular, design: config.fontDesign))
                            .foregroundStyle(isActive ? resolvedTint : (hovered ? Color.primary : .secondary))
                            .padding(.vertical, 3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }
}

/// Sticky header/footer helper matching `LGAffix` semantics inside `LazyVStack(pinnedViews:)`.
public struct LGAffixContainer<Header: View, Content: View>: View {
    public var cornerRadius: CGFloat?
    @ViewBuilder public var header: () -> Header
    @ViewBuilder public var content: () -> Content

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        cornerRadius: CGFloat? = nil,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.header = header
        self.content = content
    }

    public var body: some View {
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let panelConfig: LGComponentConfig = {
            var next = config
            next.corners = .standard
            next.customCardRadius = explicitRadius
            return next
        }()
        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
            Section {
                content()
            } header: {
                if let explicitRadius {
                    header()
                        .background {
                            if explicitRadius >= 2 {
                                Color.clear.lgPanelGlass(radius: explicitRadius)
                                    .environment(\.lgComponentConfig, panelConfig)
                            } else {
                                RoundedRectangle(cornerRadius: explicitRadius, style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            }
                        }
                } else {
                    header()
                        .lgPanelGlass(radius: LG.Radius.md)
                }
            }
        }
    }
}
