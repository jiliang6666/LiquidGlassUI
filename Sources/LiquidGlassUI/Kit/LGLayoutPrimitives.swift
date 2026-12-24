import LiquidGlassCore
import SwiftUI

// MARK: - Spacing Scale

/// Token-aligned spacing values shared by layout primitives.
public enum LGLayoutSpace: Equatable, Sendable {
    case none
    case xxs
    case xs
    case sm
    case md
    case lg
    case xl
    case xxl
    case custom(CGFloat)

    public var points: CGFloat {
        switch self {
        case .none: 0
        case .xxs: LG.Space.xxs
        case .xs: LG.Space.xs
        case .sm: LG.Space.sm
        case .md: LG.Space.md
        case .lg: LG.Space.lg
        case .xl: LG.Space.xl
        case .xxl: LG.Space.xxl
        case .custom(let value): max(0, value)
        }
    }
}

// MARK: - Container

/// Centered reading-width container keeping content comfortably bounded with balanced side margins.
public struct LGContainer<Content: View>: View {
    public enum MaxWidth: Equatable, Sendable {
        case narrow
        case reading
        case wide
        case full
        case custom(CGFloat)

        public var points: CGFloat {
            switch self {
            case .narrow: 520
            case .reading: 680
            case .wide: 960
            case .full: .infinity
            case .custom(let width): max(120, width)
            }
        }
    }

    public var maxWidth: MaxWidth
    public var horizontalPadding: LGLayoutSpace
    public var alignment: Alignment
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        maxWidth: MaxWidth = .reading,
        horizontalPadding: LGLayoutSpace = .lg,
        alignment: Alignment = .topLeading,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.maxWidth = maxWidth
        self.horizontalPadding = horizontalPadding
        self.alignment = alignment
        self.content = content
    }

    public var body: some View {
        let pad = config.scaledSpace(horizontalPadding.points)
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            content()
                .frame(maxWidth: maxWidth.points, alignment: alignment)
                .padding(.horizontal, pad)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Simple Grid

/// Responsive auto-fitting or fixed-column grid layout.
public struct LGSimpleGrid<Content: View>: View {
    public enum Columns: Equatable, Sendable {
        case fixed(Int)
        case adaptive(minItemWidth: CGFloat)
    }

    public var columns: Columns
    public var spacing: LGLayoutSpace
    public var verticalSpacing: LGLayoutSpace?
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        columns: Columns = .adaptive(minItemWidth: 220),
        spacing: LGLayoutSpace = .md,
        verticalSpacing: LGLayoutSpace? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.columns = columns
        self.spacing = spacing
        self.verticalSpacing = verticalSpacing
        self.content = content
    }

    public init(
        columns count: Int,
        spacing: LGLayoutSpace = .md,
        verticalSpacing: LGLayoutSpace? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(
            columns: .fixed(max(1, count)),
            spacing: spacing,
            verticalSpacing: verticalSpacing,
            content: content
        )
    }

    public init(
        minItemWidth: CGFloat,
        spacing: LGLayoutSpace = .md,
        verticalSpacing: LGLayoutSpace? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(
            columns: .adaptive(minItemWidth: max(60, minItemWidth)),
            spacing: spacing,
            verticalSpacing: verticalSpacing,
            content: content
        )
    }

    public var body: some View {
        let hSpacing = config.scaledSpace(spacing.points)
        let vSpacing = config.scaledSpace((verticalSpacing ?? spacing).points)
        let items: [GridItem] = switch columns {
        case .fixed(let count):
            Array(repeating: GridItem(.flexible(), spacing: hSpacing, alignment: .top), count: max(1, count))
        case .adaptive(let minWidth):
            [GridItem(.adaptive(minimum: max(60, minWidth)), spacing: hSpacing, alignment: .top)]
        }

        LazyVGrid(columns: items, alignment: .leading, spacing: vSpacing) {
            content()
        }
    }
}

// MARK: - Center, Stack, Group, Spacer

/// Minimal container centering its child horizontally and vertically.
public struct LGCenter<Content: View>: View {
    public var fillsAvailableSpace: Bool
    @ViewBuilder public let content: () -> Content

    public init(fillsAvailableSpace: Bool = true, @ViewBuilder content: @escaping () -> Content) {
        self.fillsAvailableSpace = fillsAvailableSpace
        self.content = content
    }

    public var body: some View {
        content()
            .frame(
                maxWidth: fillsAvailableSpace ? .infinity : nil,
                maxHeight: fillsAvailableSpace ? .infinity : nil,
                alignment: .center
            )
    }
}

/// Token-aligned vertical stack primitive.
public struct LGStack<Content: View>: View {
    public var spacing: LGLayoutSpace
    public var alignment: HorizontalAlignment
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        spacing: LGLayoutSpace = .md,
        alignment: HorizontalAlignment = .leading,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.spacing = spacing
        self.alignment = alignment
        self.content = content
    }

    public var body: some View {
        VStack(alignment: alignment, spacing: config.scaledSpace(spacing.points)) {
            content()
        }
    }
}

/// Token-aligned horizontal group supporting optional wrapping and equal-width child growth.
public struct LGGroup<Content: View>: View {
    public var spacing: LGLayoutSpace
    public var alignment: VerticalAlignment
    public var wrap: Bool
    public var grow: Bool
    @ViewBuilder public let content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        spacing: LGLayoutSpace = .sm,
        alignment: VerticalAlignment = .center,
        wrap: Bool = false,
        grow: Bool = false,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.spacing = spacing
        self.alignment = alignment
        self.wrap = wrap
        self.grow = grow
        self.content = content
    }

    public var body: some View {
        let gap = config.scaledSpace(spacing.points)
        if wrap {
            LGFlowLayout(horizontalSpacing: gap, verticalSpacing: gap) {
                content()
            }
        } else if grow {
            LGEqualWidthRowLayout(spacing: gap) {
                content()
            }
        } else {
            HStack(alignment: alignment, spacing: gap) {
                content()
            }
        }
    }
}

private struct LGEqualWidthRowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let count = CGFloat(subviews.count)
        let totalSpacing = spacing * CGFloat(max(0, subviews.count - 1))
        let childWidth: CGFloat? = proposal.width.map { max(0, ($0 - totalSpacing) / count) }
        var maxHeight: CGFloat = 0
        var maxNaturalWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: childWidth, height: proposal.height))
            maxHeight = max(maxHeight, size.height)
            maxNaturalWidth = max(maxNaturalWidth, size.width)
        }
        let resolvedWidth = proposal.width ?? (maxNaturalWidth * count + totalSpacing)
        return CGSize(width: resolvedWidth, height: maxHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let count = CGFloat(subviews.count)
        let totalSpacing = spacing * CGFloat(max(0, subviews.count - 1))
        let itemWidth = max(0, (bounds.width - totalSpacing) / count)
        var x = bounds.minX
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: itemWidth, height: bounds.height))
            let y = bounds.midY - size.height / 2
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: itemWidth, height: size.height))
            x += itemWidth + spacing
        }
    }
}

/// Token-sized fixed spacer for layout rhythm inside stacks and groups.
public struct LGSpacer: View {
    public var size: LGLayoutSpace
    public var axis: Axis?

    @Environment(\.lgComponentConfig) private var config

    public init(size: LGLayoutSpace = .md, axis: Axis? = nil) {
        self.size = size
        self.axis = axis
    }

    public var body: some View {
        let length = config.scaledSpace(size.points)
        switch axis {
        case .horizontal:
            Color.clear.frame(width: length, height: 0).accessibilityHidden(true)
        case .vertical:
            Color.clear.frame(width: 0, height: length).accessibilityHidden(true)
        case nil:
            Color.clear.frame(width: length, height: length).accessibilityHidden(true)
        }
    }
}

// MARK: - Responsive 3-Column App Shell

/// Three-column responsive workspace shell: glass sidebar chrome, calm L0 content canvas,
/// and optional collapsible inspector that automatically adapts into slide-over drawers on compact widths.
public struct LGAppShell<Sidebar: View, Content: View, Inspector: View>: View {
    @Binding public var isSidebarPresented: Bool
    @Binding public var isInspectorPresented: Bool
    public var sidebarWidth: CGFloat
    public var inspectorWidth: CGFloat
    public var compactBreakpoint: CGFloat
    public var showsInspector: Bool
    public var embedded: Bool
    @ViewBuilder public let sidebar: () -> Sidebar
    @ViewBuilder public let content: () -> Content
    @ViewBuilder public let inspector: () -> Inspector

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        isSidebarPresented: Binding<Bool>,
        isInspectorPresented: Binding<Bool>,
        sidebarWidth: CGFloat = LG.Layout.sidebarWidth,
        inspectorWidth: CGFloat = LG.Layout.trailingPanelWidth,
        compactBreakpoint: CGFloat = 760,
        embedded: Bool = false,
        @ViewBuilder sidebar: @escaping () -> Sidebar,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder inspector: @escaping () -> Inspector
    ) {
        _isSidebarPresented = isSidebarPresented
        _isInspectorPresented = isInspectorPresented
        self.sidebarWidth = max(160, sidebarWidth)
        self.inspectorWidth = max(180, inspectorWidth)
        self.compactBreakpoint = max(480, compactBreakpoint)
        self.showsInspector = true
        self.embedded = embedded
        self.sidebar = sidebar
        self.content = content
        self.inspector = inspector
    }

    private var shellAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return LGMotion.drawerCurve(0.26 * scale)
    }

    public var body: some View {
        let radius = overrides.resolvedCornerRadius(fallback: LG.Radius.lg)

        GeometryReader { geo in
            let isCompact = geo.size.width < compactBreakpoint
            let effectiveSidebarW = min(sidebarWidth, max(200, geo.size.width * 0.72))
            let effectiveInspectorW = min(inspectorWidth, max(210, geo.size.width * 0.72))

            ZStack(alignment: .leading) {
                if isCompact {
                    contentCanvas
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if isSidebarPresented || (showsInspector && isInspectorPresented) {
                        Color.black.opacity(0.28)
                            .ignoresSafeArea(embedded ? [] : .all)
                            .onTapGesture {
                                withAnimation(shellAnimation) {
                                    isSidebarPresented = false
                                    isInspectorPresented = false
                                }
                            }
                            .transition(.opacity)
                            .zIndex(LGLayer.shell)
                    }

                    if isSidebarPresented {
                        sidebarChrome
                            .frame(width: effectiveSidebarW)
                            .frame(maxHeight: .infinity)
                            .lgPopoverGlass(radius: embedded ? LG.Radius.md : LG.Radius.lg)
                            .padding(embedded ? LG.Space.xs : LG.Space.sm)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                            .zIndex(LGLayer.floating)
                    }

                    if showsInspector && isInspectorPresented {
                        HStack(spacing: 0) {
                            Spacer(minLength: 0)
                            inspectorChrome
                                .frame(width: effectiveInspectorW)
                                .frame(maxHeight: .infinity)
                                .lgPopoverGlass(radius: embedded ? LG.Radius.md : LG.Radius.lg)
                                .padding(embedded ? LG.Space.xs : LG.Space.sm)
                        }
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        .zIndex(LGLayer.floating)
                    }
                } else {
                    HStack(spacing: 0) {
                        if isSidebarPresented {
                            sidebarChrome
                                .frame(width: sidebarWidth)
                                .frame(maxHeight: .infinity)
                                .transition(.move(edge: .leading).combined(with: .opacity))
                            LGSoftVerticalDivider()
                        }

                        contentCanvas
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if showsInspector && isInspectorPresented {
                            LGSoftVerticalDivider()
                            inspectorChrome
                                .frame(width: inspectorWidth)
                                .frame(maxHeight: .infinity)
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                }
            }
            .animation(shellAnimation, value: isSidebarPresented)
            .animation(shellAnimation, value: isInspectorPresented)
        }
        .clipShape(RoundedRectangle(cornerRadius: embedded ? radius : 0, style: .continuous))
        .overlay {
            if embedded {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: false)
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        usesGlass
                            ? Color.white.opacity(theme.isDark ? 0.16 : 0.58)
                            : theme.border.opacity(0.65),
                        lineWidth: config.borderWidth(0.7)
                    )
                    .allowsHitTesting(false)
            }
        }
    }

    private var sidebarChrome: some View {
        sidebar()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                Rectangle()
                    .fill(theme.windowBase.opacity(theme.isDark ? 0.56 : 0.72))
                    .overlay {
                        Rectangle().fill(theme.selectionFill.opacity(theme.isDark ? 0.22 : 0.16))
                    }
            }
    }

    private var contentCanvas: some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(theme.windowBase)
    }

    private var inspectorChrome: some View {
        inspector()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                Rectangle()
                    .fill(theme.windowBase.opacity(theme.isDark ? 0.64 : 0.80))
                    .overlay {
                        Rectangle().fill(Color.primary.opacity(theme.isDark ? 0.03 : 0.02))
                    }
            }
    }
}

public extension LGAppShell where Inspector == EmptyView {
    /// Two-column responsive app shell (sidebar + content canvas) without a trailing inspector.
    init(
        isSidebarPresented: Binding<Bool>,
        sidebarWidth: CGFloat = LG.Layout.sidebarWidth,
        compactBreakpoint: CGFloat = 760,
        embedded: Bool = false,
        @ViewBuilder sidebar: @escaping () -> Sidebar,
        @ViewBuilder content: @escaping () -> Content
    ) {
        _isSidebarPresented = isSidebarPresented
        _isInspectorPresented = .constant(false)
        self.sidebarWidth = max(160, sidebarWidth)
        self.inspectorWidth = LG.Layout.trailingPanelWidth
        self.compactBreakpoint = max(480, compactBreakpoint)
        self.showsInspector = false
        self.embedded = embedded
        self.sidebar = sidebar
        self.content = content
        self.inspector = { EmptyView() }
    }
}
