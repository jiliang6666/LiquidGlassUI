import LiquidGlassCore
import SwiftUI

// MARK: - Floating Liquid Glass Toolbar

/// Placement style for `LGToolbar`.
public enum LGToolbarPlacement: String, CaseIterable, Sendable {
    case top
    case bottom
    case floating
}

/// Consistent presentation style enforced across every button inside an `LGToolbarGroup`.
///
/// Prevents visually noisy mixed icon-only and text-only buttons within the same shared glass pill.
public enum LGToolbarItemStyle: String, CaseIterable, Sendable {
    case iconOnly
    case labelOnly
}

private struct LGToolbarItemStyleKey: EnvironmentKey {
    static let defaultValue: LGToolbarItemStyle = .iconOnly
}

public extension EnvironmentValues {
    var lgToolbarItemStyle: LGToolbarItemStyle {
        get { self[LGToolbarItemStyleKey.self] }
        set { self[LGToolbarItemStyleKey.self] = newValue }
    }
}

/// Floating Liquid Glass toolbar container organizing related actions into batched pill clusters.
public struct LGToolbar<Content: View>: View {
    public var placement: LGToolbarPlacement
    public var spacing: CGFloat
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        placement: LGToolbarPlacement = .floating,
        spacing: CGFloat = LG.Space.sm,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.placement = placement
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        LGGlassEffectContainer(spacing: config.scaledSpace(spacing)) {
            HStack(spacing: config.scaledSpace(spacing)) {
                content()
            }
            .padding(.horizontal, placement == .floating ? LG.Space.md : LG.Space.lg)
            .padding(.vertical, LG.Space.xs)
        }
        .zIndex(LGLayer.shell)
        .accessibilityElement(children: .contain)
    }
}

/// Grouped Liquid Glass pill cluster enforcing a single button style (`iconOnly` or `labelOnly`).
public struct LGToolbarGroup<Content: View>: View {
    public var style: LGToolbarItemStyle
    public var glassVariant: LGGlassVariant
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        style: LGToolbarItemStyle = .iconOnly,
        glassVariant: LGGlassVariant = .regular,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.style = style
        self.glassVariant = glassVariant
        self.content = content
    }

    public var body: some View {
        HStack(spacing: config.scaledSpace(4)) {
            content()
        }
        .environment(\.lgToolbarItemStyle, style)
        .padding(.horizontal, config.scaledSpace(6))
        .padding(.vertical, config.scaledSpace(4))
        .lgGlass(glassVariant, cornerRadius: 999)
    }
}

/// Flexible or fixed separator between `LGToolbarGroup` clusters.
public struct LGToolbarSpacer: View {
    public var fixedWidth: CGFloat?

    public init(width: CGFloat? = nil) {
        self.fixedWidth = width
    }

    public static var flexible: LGToolbarSpacer { LGToolbarSpacer(width: nil) }
    public static func fixed(_ width: CGFloat = 12) -> LGToolbarSpacer { LGToolbarSpacer(width: width) }

    public var body: some View {
        if let fixedWidth {
            Color.clear
                .frame(width: max(0, fixedWidth), height: 1)
                .accessibilityHidden(true)
        } else {
            Spacer(minLength: LG.Space.sm)
        }
    }
}

/// Toolbar action button adapting automatically to its parent `LGToolbarGroup` style
/// and collapsing completely when `isVisible == false` so hidden items leave zero empty holes.
public struct LGToolbarButton: View {
    public let title: String
    public let systemImage: String
    public var isVisible: Bool
    public var isActive: Bool
    public var isDisabled: Bool
    public var tint: Color?
    public let action: () -> Void

    @Environment(\.lgToolbarItemStyle) private var itemStyle
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.colorScheme) private var scheme

    public init(
        _ title: String,
        systemImage: String,
        isVisible: Bool = true,
        isActive: Bool = false,
        isDisabled: Bool = false,
        tint: Color? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isVisible = isVisible
        self.isActive = isActive
        self.isDisabled = isDisabled
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        if isVisible {
            let fg: Color = if let tint {
                tint
            } else if isActive {
                theme.accent
            } else {
                .primary
            }

            LGFocusButton(
                cornerRadius: 999,
                isEnabled: !isDisabled,
                accessibilityText: title,
                interaction: .button,
                selected: isActive,
                liftsOnHover: false,
                tint: tint,
                showsHoverFill: false,
                action: action
            ) { hovered in
                Group {
                    switch itemStyle {
                    case .iconOnly:
                        Image(systemName: systemImage)
                            .font(.system(size: config.scaledFont(13.5), weight: isActive ? .semibold : .medium))
                            .frame(width: 30, height: 30)
                    case .labelOnly:
                        Text(title)
                            .font(.system(size: config.scaledFont(12.5), weight: isActive ? .semibold : .medium, design: config.fontDesign))
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, config.scaledSpace(10))
                            .frame(height: 30)
                    }
                }
                .foregroundStyle(fg)
                .background {
                    if isActive {
                        Capsule().fill((tint ?? theme.accent).opacity(scheme == .dark ? 0.24 : 0.15))
                    } else if hovered {
                        Capsule().fill(theme.selectionFill.opacity(0.58))
                    }
                }
                .contentShape(Capsule())
            }
            .lgTooltip(itemStyle == .iconOnly ? title : "")
        }
    }
}

// MARK: - Scroll Edge Fade Mask

private struct LGScrollEdgeFadeModifier: ViewModifier {
    let edges: Edge.Set
    let length: CGFloat

    func body(content: Content) -> some View {
        let clampedLength = max(0, length)
        let hasVertical = edges.contains(.top) || edges.contains(.bottom)
        let hasHorizontal = edges.contains(.leading) || edges.contains(.trailing)
        if clampedLength == 0 || (!hasVertical && !hasHorizontal) {
            content
        } else {
            content
                .mask {
                    GeometryReader { proxy in
                        if hasVertical && hasHorizontal {
                            verticalMask(height: max(1, proxy.size.height), fade: clampedLength)
                                .mask(horizontalMask(width: max(1, proxy.size.width), fade: clampedLength))
                        } else if hasVertical {
                            verticalMask(height: max(1, proxy.size.height), fade: clampedLength)
                        } else {
                            horizontalMask(width: max(1, proxy.size.width), fade: clampedLength)
                        }
                    }
                }
        }
    }

    private func verticalMask(height: CGFloat, fade: CGFloat) -> LinearGradient {
        let topFraction = edges.contains(.top) ? min(0.45, fade / height) : 0
        let bottomFraction = edges.contains(.bottom) ? min(0.45, fade / height) : 0
        var stops: [Gradient.Stop] = []
        if topFraction > 0 {
            stops.append(.init(color: .clear, location: 0))
            stops.append(.init(color: .black.opacity(0.65), location: topFraction * 0.55))
            stops.append(.init(color: .black, location: topFraction))
        } else {
            stops.append(.init(color: .black, location: 0))
        }
        if bottomFraction > 0 {
            stops.append(.init(color: .black, location: 1 - bottomFraction))
            stops.append(.init(color: .black.opacity(0.65), location: 1 - bottomFraction * 0.55))
            stops.append(.init(color: .clear, location: 1))
        } else {
            stops.append(.init(color: .black, location: 1))
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }

    private func horizontalMask(width: CGFloat, fade: CGFloat) -> LinearGradient {
        let leadingFraction = edges.contains(.leading) ? min(0.45, fade / width) : 0
        let trailingFraction = edges.contains(.trailing) ? min(0.45, fade / width) : 0
        var stops: [Gradient.Stop] = []
        if leadingFraction > 0 {
            stops.append(.init(color: .clear, location: 0))
            stops.append(.init(color: .black, location: leadingFraction))
        } else {
            stops.append(.init(color: .black, location: 0))
        }
        if trailingFraction > 0 {
            stops.append(.init(color: .black, location: 1 - trailingFraction))
            stops.append(.init(color: .clear, location: 1))
        } else {
            stops.append(.init(color: .black, location: 1))
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}

public extension View {
    /// Applies a soft gradient edge mask so scrolling content fades gracefully behind floating glass toolbars.
    func lgScrollEdgeFade(edges: Edge.Set = [.top, .bottom], length: CGFloat = 28) -> some View {
        modifier(LGScrollEdgeFadeModifier(edges: edges, length: length))
    }
}

// MARK: - Floating Dock Math & Component

/// Pure cosine magnification and lift calculations for `LGDock`.
public enum LGDockMath {
    /// Computes smooth cosine pointer magnification scale in `1.0...maxScale`.
    public static func magnificationScale(
        distance: CGFloat,
        radius: CGFloat = 148,
        maxScale: CGFloat = 1.52
    ) -> CGFloat {
        guard radius > 0, maxScale > 1.0, distance.isFinite else { return 1.0 }
        let absDist = abs(distance)
        guard absDist < radius else { return 1.0 }
        let normalized = absDist / radius
        let cosineWeight = (cos(normalized * .pi) + 1.0) * 0.5
        return 1.0 + (maxScale - 1.0) * cosineWeight
    }

    /// Computes gentle upward lift so magnified icons rise above the dock baseline.
    public static func liftOffset(
        scale: CGFloat,
        maxScale: CGFloat = 1.52,
        maxLift: CGFloat = 14
    ) -> CGFloat {
        guard maxScale > 1.0, maxLift > 0 else { return 0 }
        let t = min(max((scale - 1.0) / (maxScale - 1.0), 0), 1)
        return -t * maxLift
    }
}

/// Descriptor for an application or tool icon inside `LGDock`.
public struct LGDockItem: Identifiable, Equatable, Sendable {
    public let id: String
    public var title: String
    public var systemImage: String
    public var tint: Color?
    public var isActive: Bool
    public var badgeCount: Int
    public let action: (@MainActor @Sendable () -> Void)?

    public init(
        id: String,
        title: String,
        systemImage: String,
        tint: Color? = nil,
        isActive: Bool = false,
        badgeCount: Int = 0,
        action: (@MainActor @Sendable () -> Void)? = nil
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.isActive = isActive
        self.badgeCount = badgeCount
        self.action = action
    }

    public static func == (lhs: LGDockItem, rhs: LGDockItem) -> Bool {
        lhs.id == rhs.id
            && lhs.title == rhs.title
            && lhs.systemImage == rhs.systemImage
            && lhs.tint == rhs.tint
            && lhs.isActive == rhs.isActive
            && lhs.badgeCount == rhs.badgeCount
    }
}

/// Floating Liquid Glass dock with cosine pointer magnification, tap bounce,
/// active indicator dots, badges, and reduced-motion fallback.
public struct LGDock: View {
    public let items: [LGDockItem]
    public var iconSize: CGFloat
    public var magnification: CGFloat
    public var magnificationRadius: CGFloat
    public var itemSpacing: CGFloat
    public var onSelect: ((LGDockItem) -> Void)?

    @State private var pointerX: CGFloat?
    @State private var bouncingID: String?
    @State private var hoveredID: String?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    public init(
        items: [LGDockItem],
        iconSize: CGFloat = 44,
        magnification: CGFloat = 1.52,
        magnificationRadius: CGFloat = 148,
        itemSpacing: CGFloat = 10,
        onSelect: ((LGDockItem) -> Void)? = nil
    ) {
        self.items = items
        self.iconSize = max(32, iconSize)
        self.magnification = max(1.0, magnification)
        self.magnificationRadius = max(40, magnificationRadius)
        self.itemSpacing = max(4, itemSpacing)
        self.onSelect = onSelect
    }

    public var body: some View {
        let padHorizontal: CGFloat = 14
        let step = iconSize + itemSpacing

        HStack(alignment: .bottom, spacing: itemSpacing) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let centerX = padHorizontal + CGFloat(index) * step + iconSize * 0.5
                let scale: CGFloat = {
                    guard !reduceMotion, let pointerX else { return 1.0 }
                    return LGDockMath.magnificationScale(
                        distance: pointerX - centerX,
                        radius: magnificationRadius,
                        maxScale: magnification
                    )
                }()
                let lift = reduceMotion ? 0 : LGDockMath.liftOffset(scale: scale, maxScale: magnification)
                let bounceY: CGFloat = (!reduceMotion && bouncingID == item.id) ? -10 : 0

                dockItemButton(item: item, scale: scale, offsetY: lift + bounceY)
            }
        }
        .padding(.horizontal, padHorizontal)
        .padding(.vertical, 10)
        .lgGlass(.regular, cornerRadius: 22)
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                if reduceMotion {
                    if pointerX != nil { pointerX = nil }
                } else {
                    let quantized = (location.x * 2).rounded() * 0.5
                    if pointerX != quantized {
                        withAnimation(.interactiveSpring(response: 0.18, dampingFraction: 0.85)) {
                            pointerX = quantized
                        }
                    }
                }
            case .ended:
                if pointerX != nil {
                    withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.gestureSpring) {
                        pointerX = nil
                    }
                }
            }
        }
        .zIndex(LGLayer.shell)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(LGStrings.text("lg.pattern.dock.label", defaultValue: "应用停靠栏"))
    }

    private func dockItemButton(item: LGDockItem, scale: CGFloat, offsetY: CGFloat) -> some View {
        let resolvedTint = item.tint ?? theme.accent
        let cornerRadius = LGConcentric.radius(outer: 16, padding: 3, minimum: 10)
        let isHovered = hoveredID == item.id

        return VStack(spacing: 4) {
            LGFocusButton(
                cornerRadius: cornerRadius,
                accessibilityText: accessibilityDescription(for: item),
                interaction: .button,
                selected: item.isActive,
                liftsOnHover: false,
                tint: resolvedTint,
                scalesCornerRadius: false,
                showsHoverFill: false,
                action: {
                    triggerBounce(id: item.id)
                    item.action?()
                    onSelect?(item)
                }
            ) { _ in
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    resolvedTint.opacity(scheme == .dark ? 0.36 : 0.24),
                                    resolvedTint.opacity(scheme == .dark ? 0.18 : 0.10),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(
                                    Color.white.opacity(isHovered ? 0.55 : (scheme == .dark ? 0.24 : 0.65)),
                                    lineWidth: 0.75
                                )
                        }

                    Image(systemName: item.systemImage)
                        .font(.system(size: iconSize * 0.44, weight: .semibold))
                        .foregroundStyle(resolvedTint)
                }
                .frame(width: iconSize, height: iconSize)
                .lgBadge(count: item.badgeCount, tint: theme.danger)
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
            .scaleEffect(scale, anchor: .bottom)
            .offset(y: offsetY)
            .onHover { hovering in
                hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
            }
            .lgTooltip(item.title, edge: .top)

            Circle()
                .fill(item.isActive ? resolvedTint : .clear)
                .frame(width: 5, height: 5)
                .accessibilityHidden(true)
        }
    }

    private func accessibilityDescription(for item: LGDockItem) -> String {
        if item.badgeCount > 0 {
            return LGStrings.formatted(
                "lg.pattern.dock.itemWithBadge",
                defaultValue: "%@，%d 条未读",
                item.title,
                item.badgeCount
            )
        }
        return item.title
    }

    private func triggerBounce(id: String) {
        guard !reduceMotion else { return }
        withAnimation(LGMotion.springy(0.18)) {
            bouncingID = id
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(190))
            withAnimation(LGMotion.gestureSpring) {
                if bouncingID == id {
                    bouncingID = nil
                }
            }
        }
    }
}
