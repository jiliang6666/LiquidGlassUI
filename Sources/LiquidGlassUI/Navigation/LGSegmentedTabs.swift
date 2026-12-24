import SwiftUI

/// Descriptor for an item inside `LGSegmentedTabs`.
public struct LGTabItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var systemImage: String?

    public init(id: String, title: String, systemImage: String? = nil) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
    }
}

/// Sizing mode for `LGSegmentedTabs` items.
public enum LGTabSizing: Sendable {
    case fixed(CGFloat)
    case intrinsic(horizontalPadding: CGFloat = 13)
}

/// Capsule segmented tabs with decoupled selection animation and single-glass-layer rules.
public struct LGSegmentedTabs: View {
    public let items: [LGTabItem]
    public let selectedID: String
    public var sizing: LGTabSizing
    public var height: CGFloat {
        didSet { explicitHeight = height }
    }
    public var accent: Color?
    public var accessibilityIdentifier: String
    /// Disable when mounted inside an outer Liquid Glass container to prevent double-glass nesting.
    public var usesOuterGlassShell: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public let onSelect: (String) -> Void
    private var explicitHeight: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgFocusVisible) private var focusVisible
    @Namespace private var selection
    @State private var focusedID: String?
    @State private var animatedSelectedID: String?

    public init(
        items: [LGTabItem],
        selectedID: String,
        sizing: LGTabSizing = .fixed(112),
        height: CGFloat? = nil,
        accent: Color? = nil,
        accessibilityIdentifier: String = "lg.tabs",
        usesOuterGlassShell: Bool = true,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        onSelect: @escaping (String) -> Void
    ) {
        self.items = items
        self.selectedID = selectedID
        self.sizing = sizing
        self.height = height ?? 32
        self.explicitHeight = height
        self.accent = accent
        self.accessibilityIdentifier = accessibilityIdentifier
        self.usesOuterGlassShell = usesOuterGlassShell
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.onSelect = onSelect
    }

    private var selectedTint: Color {
        overrides.resolvedTint(explicit: tint ?? accent, fallback: theme.accent)
    }
    private var effectiveHeight: CGFloat {
        overrides.resolvedControlHeight(explicit: explicitHeight, fallback: height)
    }
    private var explicitRadius: CGFloat? {
        (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
    }
    private var selectionAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return scale == 1 ? config.motion.animation : config.motion.animation.speed(1 / scale)
    }
    private var visualSelectedID: String { animatedSelectedID ?? selectedID }
    private var usesGlassChrome: Bool {
        theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
    }

    public var body: some View {
        Group {
            if let radius = explicitRadius {
                let shell = RoundedRectangle(cornerRadius: radius, style: .continuous)
                if usesGlassChrome && usesOuterGlassShell {
                    tabsRow
                        .padding(3)
                        .lgFloatingGlass(in: shell, tone: .chrome)
                } else if usesGlassChrome {
                    tabsRow
                        .padding(3)
                        .background(scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.24), in: shell)
                        .overlay {
                            shell.strokeBorder(Color.white.opacity(scheme == .dark ? 0.16 : 0.52), lineWidth: config.borderWidth(0.55))
                        }
                } else {
                    tabsRow
                        .padding(3)
                        .background(theme.selectionFill.opacity(0.62), in: shell)
                        .overlay {
                            shell.strokeBorder(theme.border, lineWidth: config.borderWidth(0.5))
                        }
                }
            } else if usesGlassChrome && usesOuterGlassShell {
                tabsRow
                    .padding(3)
                    .lgFloatingGlass(in: Capsule(), tone: .chrome)
            } else if usesGlassChrome {
                tabsRow
                    .padding(3)
                    .background(scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.24), in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(Color.white.opacity(scheme == .dark ? 0.16 : 0.52), lineWidth: config.borderWidth(0.55))
                    }
            } else {
                let fallbackRadius = config.scaledRadius(LG.Radius.md)
                tabsRow
                    .padding(3)
                    .background(
                        theme.selectionFill.opacity(0.62),
                        in: RoundedRectangle(cornerRadius: fallbackRadius, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: fallbackRadius, style: .continuous)
                            .strokeBorder(theme.border, lineWidth: config.borderWidth(0.5))
                    }
            }
        }
        .fixedSize()
        .onAppear { animatedSelectedID = selectedID }
        .onChange(of: selectedID) { _, next in
            withAnimation(selectionAnimation) {
                animatedSelectedID = next
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(accessibilityIdentifier)
    }

    private var tabsRow: some View {
        let thumbHeight = effectiveHeight
        let thumbRadius = explicitRadius.map { max(0, $0 - 2) } ?? (usesGlassChrome ? thumbHeight / 2 : LG.Radius.sm)
        return HStack(spacing: 3) {
            ForEach(items) { item in
                let selected = selectedID == item.id
                let thumbSelected = visualSelectedID == item.id
                LGFocusButton(
                    cornerRadius: thumbRadius,
                    lineWidth: 1,
                    interaction: .tab,
                    selected: selected,
                    liftsOnHover: false,
                    onFocusChange: { focused in
                        focusedID = focused ? item.id : (focusedID == item.id ? nil : focusedID)
                    },
                    scalesCornerRadius: explicitRadius == nil && !usesGlassChrome,
                    action: {
                        guard !selected else { return }
                        onSelect(item.id)
                    }
                ) { hovered in
                    let highlighted = selected || hovered
                    let keyboardFocused = focusedID == item.id && focusVisible
                    let unselectedForeground = (highlighted || keyboardFocused)
                        ? selectedTint
                        : (usesGlassChrome ? Color.primary.opacity(0.80) : Color.secondary)

                    HStack(spacing: 6) {
                        if let systemImage = item.systemImage {
                            Image(systemName: systemImage)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(selected ? selectedTint : unselectedForeground)
                        }
                        Text(item.title)
                            .font(.system(size: config.scaledFont(12), weight: (selected || keyboardFocused) ? .semibold : .medium, design: config.fontDesign))
                            .foregroundStyle(selected ? Color.primary : unselectedForeground)
                            .lineLimit(1)
                    }
                    .modifier(LGTabWidthModifier(sizing: sizing, height: thumbHeight))
                    .contentShape(RoundedRectangle(cornerRadius: thumbRadius, style: .continuous))
                    .background {
                        if thumbSelected {
                            selectedThumb(radius: thumbRadius)
                                .matchedGeometryEffect(id: "lg.selected-tab", in: selection)
                        }
                    }
                }
                .zIndex(focusedID == item.id ? 1 : 0)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("\(accessibilityIdentifier).\(item.id)")
            }
        }
    }

    @ViewBuilder
    private func selectedThumb(radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if usesGlassChrome {
            shape
                .fill(selectedTint.opacity(scheme == .dark ? 0.28 : 0.14))
                .overlay {
                    shape.strokeBorder(selectedTint.opacity(scheme == .dark ? 0.42 : 0.28), lineWidth: config.borderWidth(0.8))
                }
                .shadow(color: selectedTint.opacity((scheme == .dark ? 0.18 : 0.10) * config.shadowIntensity), radius: 4, y: 1)
        } else {
            shape
                .fill(theme.windowBase)
                .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
        }
    }
}

private struct LGTabWidthModifier: ViewModifier {
    let sizing: LGTabSizing
    let height: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        switch sizing {
        case .fixed(let width):
            content.frame(width: width, height: height)
        case .intrinsic(let horizontalPadding):
            content
                .padding(.horizontal, horizontalPadding)
                .frame(height: height)
        }
    }
}
