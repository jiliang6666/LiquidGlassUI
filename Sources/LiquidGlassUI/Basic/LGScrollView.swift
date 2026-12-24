import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Pure scrollbar thumb and drag-mapping math shared by `LGScrollView` and unit tests.
public enum LGScrollBarMath {
    public struct ThumbMetrics: Equatable, Sendable {
        public let thumbHeight: CGFloat
        public let thumbY: CGFloat
        public let maxScroll: CGFloat
        public let maxThumbTravel: CGFloat
    }

    public static func thumbMetrics(
        viewportHeight: CGFloat,
        contentHeight: CGFloat,
        scrollOffset: CGFloat,
        trackPadding: CGFloat = 4,
        minThumbHeight: CGFloat = 28
    ) -> ThumbMetrics {
        let safeViewport = max(1, viewportHeight)
        let safeContent = max(safeViewport, contentHeight)
        let trackHeight = max(1, safeViewport - trackPadding * 2)
        let ratio = min(1, safeViewport / safeContent)
        let thumbHeight = min(trackHeight, max(minThumbHeight, trackHeight * ratio))
        let maxScroll = max(0, safeContent - safeViewport)
        let maxThumbTravel = max(0, trackHeight - thumbHeight)
        let clampedOffset = min(max(0, scrollOffset), maxScroll)
        let thumbY = maxScroll > 0 ? (clampedOffset / maxScroll) * maxThumbTravel : 0
        return ThumbMetrics(
            thumbHeight: thumbHeight,
            thumbY: thumbY,
            maxScroll: maxScroll,
            maxThumbTravel: maxThumbTravel
        )
    }

    public static func contentOffset(
        forThumbY thumbY: CGFloat,
        metrics: ThumbMetrics
    ) -> CGFloat {
        guard metrics.maxThumbTravel > 0 else { return 0 }
        let clampedThumbY = min(max(0, thumbY), metrics.maxThumbTravel)
        return (clampedThumbY / metrics.maxThumbTravel) * metrics.maxScroll
    }
}

/// Custom glass scroll view featuring an interactive draggable frosted scrollbar overlay,
/// optional top pull-to-refresh header, and programmatic back-to-top tracking.
public struct LGScrollView<Content: View>: View {
    public var showsCustomScrollbar: Bool
    public var scrollbarVisibility: LGComponentConfig.ScrollbarVisibility?
    public var onRefresh: (() async -> Void)?
    public var refreshTitle: String
    public var onScrollOffsetChange: ((CGFloat) -> Void)?
    @ViewBuilder public var content: () -> Content

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    @State private var viewportHeight: CGFloat = 1
    @State private var viewportWidth: CGFloat = 1
    @State private var lastScrollTime = Date.distantPast
    @State private var contentHeight: CGFloat = 1
    @State private var scrollOffset: CGFloat = 0
    @State private var isHoveringTrack = false
    @State private var isDraggingThumb = false
    @State private var dragStartThumbY: CGFloat = 0
    @State private var isActivelyScrolling = false
    @State private var hideBarTask: Task<Void, Never>?
    @State private var isRefreshing = false
    @State private var lastRefreshed: Date?
    @State private var pullTriggered = false
    @State private var scrollBridge = LGScrollController()

    public init(
        showsCustomScrollbar: Bool = true,
        scrollbarVisibility: LGComponentConfig.ScrollbarVisibility? = nil,
        refreshTitle: String? = nil,
        onRefresh: (() async -> Void)? = nil,
        onScrollOffsetChange: ((CGFloat) -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.showsCustomScrollbar = showsCustomScrollbar
        self.scrollbarVisibility = scrollbarVisibility
        self.refreshTitle = refreshTitle ?? LGStrings.text("lg.scroll.pullToRefresh", defaultValue: "下拉刷新")
        self.onRefresh = onRefresh
        self.onScrollOffsetChange = onScrollOffsetChange
        self.content = content
    }

    private var effectiveVisibility: LGComponentConfig.ScrollbarVisibility {
        showsCustomScrollbar ? (scrollbarVisibility ?? config.scrollbarVisibility) : .hidden
    }

    private var hasOverflow: Bool { contentHeight > viewportHeight + 2 }

    private var barVisible: Bool {
        guard hasOverflow else { return false }
        return switch effectiveVisibility {
        case .always: true
        case .hidden: false
        case .auto: isActivelyScrolling || isHoveringTrack || isDraggingThumb
        }
    }

    private var pullProgress: CGFloat {
        guard onRefresh != nil, scrollOffset < 0 else { return 0 }
        return min(1, max(0, (-scrollOffset) / 68))
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                LGScrollViewFinder(controller: scrollBridge)
                    .frame(width: 0, height: 0)

                if onRefresh != nil {
                    LGRefreshHeader(
                        progress: pullProgress,
                        isRefreshing: isRefreshing,
                        prompt: pullProgress >= 1
                            ? LGStrings.text("lg.scroll.releaseToRefresh", defaultValue: "松开立即刷新")
                            : refreshTitle,
                        lastUpdated: lastRefreshed,
                        onManualRefresh: triggerRefresh
                    )
                    .frame(height: isRefreshing ? 48 : (pullProgress > 0.05 ? max(28, 48 * pullProgress) : 0))
                    .opacity(isRefreshing ? 1 : Double(pullProgress))
                    .clipped()
                    .animation(reduceMotion ? nil : LG.Motion.content, value: isRefreshing)
                }

                content()
            }
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .preference(key: LGScrollOffsetKey.self, value: proxy.frame(in: .named("lg.scroll.space")).minY)
                        .preference(key: LGScrollContentHeightKey.self, value: proxy.size.height)
                }
            }
        }
        .coordinateSpace(name: "lg.scroll.space")
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        viewportHeight = max(1, proxy.size.height)
                        viewportWidth = max(1, proxy.size.width)
                    }
                    .onChange(of: proxy.size.height) { _, h in viewportHeight = max(1, h) }
                    .onChange(of: proxy.size.width) { _, w in viewportWidth = max(1, w) }
            }
        }
        .onPreferenceChange(LGScrollContentHeightKey.self) { height in
            contentHeight = max(1, height)
        }
        .onPreferenceChange(LGScrollOffsetKey.self) { offset in
            // Ignore sub-pixel jitter so idle layout passes don't re-render the whole content.
            guard abs(offset - scrollOffset) > 0.5 else { return }
            scrollOffset = offset
            onScrollOffsetChange?(max(0, -offset))
            markScrolling()
            if onRefresh != nil && !isRefreshing && !isDraggingThumb {
                if -offset >= 72 && !pullTriggered {
                    pullTriggered = true
                    triggerRefresh()
                } else if offset >= -6 {
                    pullTriggered = false
                }
            }
        }
        #if os(macOS)
        .onContinuousHover { phase in
            // The scrollbar track only becomes hit-testable (and visible) when the pointer nears the edge,
            // so it never swallows clicks on trailing content.
            switch phase {
            case .active(let location):
                let near = location.x > viewportWidth - 22
                if near != isHoveringTrack { isHoveringTrack = near }
            case .ended:
                isHoveringTrack = false
            }
        }
        #endif
        .overlay(alignment: .trailing) {
            if effectiveVisibility != .hidden && hasOverflow {
                scrollbarOverlay
            }
        }
        .onDisappear {
            hideBarTask?.cancel()
            hideBarTask = nil
        }
    }

    private var scrollbarOverlay: some View {
        let trackPadding: CGFloat = 4
        let metrics = LGScrollBarMath.thumbMetrics(
            viewportHeight: viewportHeight,
            contentHeight: contentHeight,
            scrollOffset: -scrollOffset,
            trackPadding: trackPadding
        )
        let active = isHoveringTrack || isDraggingThumb
        let thumbTint = config.scrollbarTint ?? (isDraggingThumb ? theme.accent : (scheme == .dark ? Color.white : Color.primary))
        let thumbWidth: CGFloat = isDraggingThumb ? 8.5 : (isHoveringTrack ? 7.5 : 5)

        return ZStack(alignment: .topTrailing) {
            // Track hit area allowing click-to-jump
            Color.clear
                .frame(width: 14)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isDraggingThumb {
                                let thumbTop = trackPadding + metrics.thumbY
                                let thumbBottom = thumbTop + metrics.thumbHeight
                                if value.startLocation.y >= thumbTop && value.startLocation.y <= thumbBottom {
                                    dragStartThumbY = metrics.thumbY
                                } else {
                                    // Jump thumb center to click location first
                                    let centered = value.startLocation.y - trackPadding - metrics.thumbHeight / 2
                                    dragStartThumbY = min(max(0, centered), metrics.maxThumbTravel)
                                    let targetOffset = LGScrollBarMath.contentOffset(forThumbY: dragStartThumbY, metrics: metrics)
                                    scrollBridge.scrollTo(y: targetOffset)
                                }
                                isDraggingThumb = true
                                markScrolling()
                            } else {
                                let nextThumbY = dragStartThumbY + value.translation.height
                                let targetOffset = LGScrollBarMath.contentOffset(forThumbY: nextThumbY, metrics: metrics)
                                scrollBridge.scrollTo(y: targetOffset)
                                markScrolling()
                            }
                        }
                        .onEnded { _ in
                            isDraggingThumb = false
                            markScrolling()
                        }
                )

            Capsule()
                .fill(thumbTint.opacity(isDraggingThumb ? 0.68 : (isHoveringTrack ? 0.44 : 0.26)))
                .overlay {
                    Capsule().strokeBorder(.white.opacity(scheme == .dark ? 0.24 : 0.58), lineWidth: config.borderWidth(0.5))
                }
                .frame(width: thumbWidth, height: metrics.thumbHeight)
                .offset(x: -3, y: trackPadding + metrics.thumbY)
                .opacity(barVisible ? 1 : 0)
                .allowsHitTesting(false)
                .animation(reduceMotion || config.motion == .instant ? nil : LG.Motion.hover, value: active)
                .animation(reduceMotion || config.motion == .instant ? nil : .easeOut(duration: 0.22), value: barVisible)
        }
        .allowsHitTesting(barVisible || isDraggingThumb)
        .accessibilityHidden(true)
    }

    private func markScrolling() {
        lastScrollTime = Date()
        if !isActivelyScrolling { isActivelyScrolling = true }
        guard hideBarTask == nil else { return }
        // One timer per scroll burst instead of a new Task for every scroll frame.
        hideBarTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled else { return }
                if !isDraggingThumb, Date().timeIntervalSince(lastScrollTime) > 0.85 {
                    isActivelyScrolling = false
                    hideBarTask = nil
                    return
                }
            }
        }
    }

    public func triggerRefresh() {
        guard !isRefreshing, onRefresh != nil else { return }
        Task { @MainActor in
            await performRefresh()
        }
    }

    @MainActor
    private func performRefresh() async {
        guard let onRefresh, !isRefreshing else { return }
        isRefreshing = true
        await onRefresh()
        lastRefreshed = Date()
        isRefreshing = false
    }
}

/// Top refresh indicator usable standalone inside any view or header toolbar.
public struct LGRefreshHeader: View {
    public var progress: CGFloat
    public var isRefreshing: Bool
    public var prompt: String
    public var lastUpdated: Date?
    public var onManualRefresh: (() -> Void)?

    @Environment(\.lgThemeTokens) private var theme

    public init(
        progress: CGFloat = 0,
        isRefreshing: Bool = false,
        prompt: String? = nil,
        lastUpdated: Date? = nil,
        onManualRefresh: (() -> Void)? = nil
    ) {
        self.progress = progress
        self.isRefreshing = isRefreshing
        self.prompt = prompt ?? LGStrings.text("lg.scroll.pullToRefresh", defaultValue: "下拉刷新")
        self.lastUpdated = lastUpdated
        self.onManualRefresh = onManualRefresh
    }

    public var body: some View {
        HStack(spacing: LG.Space.sm) {
            if isRefreshing {
                LGProgressRing(progress: nil, size: 16, lineWidth: 2, label: prompt)
            } else {
                LGProgressRing(progress: Double(min(1, max(0, progress))), size: 16, lineWidth: 2, label: prompt)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(isRefreshing ? LGStrings.text("lg.scroll.refreshing", defaultValue: "正在刷新…") : prompt)
                    .font(LG.Font.caption.weight(.medium))
                    .foregroundStyle(.primary)
                if let lastUpdated {
                    Text(lastUpdated, style: .time)
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            if let onManualRefresh, !isRefreshing {
                Spacer(minLength: LG.Space.sm)
                LGIconButton(
                    systemImage: "arrow.clockwise",
                    label: LGStrings.text("lg.scroll.refreshNow", defaultValue: "立即刷新"),
                    size: 24,
                    action: onManualRefresh
                )
            }
        }
        .padding(.horizontal, LG.Space.md)
        .padding(.vertical, LG.Space.xs)
        .frame(maxWidth: .infinity)
        .background {
            if theme.usesDynamicGlass(reduceTransparency: false) {
                Capsule()
                    .fill(Color.clear)
                    .lgFloatingGlass(in: Capsule(), tone: .chrome)
            } else {
                Capsule()
                    .fill(theme.windowBase.opacity(theme.isDark ? 0.42 : 0.62))
                    .overlay {
                        Capsule().strokeBorder(theme.border.opacity(0.45), lineWidth: 0.5)
                    }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

@MainActor
private final class LGScrollController {
    #if os(macOS)
    weak var scrollView: NSScrollView?
    func scrollTo(y: CGFloat) {
        guard let scrollView, let docView = scrollView.documentView else { return }
        let maxScroll = max(0, docView.bounds.height - scrollView.contentView.bounds.height)
        let clamped = min(max(0, y), maxScroll)
        let targetY = docView.isFlipped ? clamped : (maxScroll - clamped)
        scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.origin.x, y: targetY))
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }
    #elseif canImport(UIKit)
    weak var scrollView: UIScrollView?
    func scrollTo(y: CGFloat) {
        guard let scrollView else { return }
        let maxScroll = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        let clamped = min(max(0, y), maxScroll)
        scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: clamped), animated: false)
    }
    #else
    func scrollTo(y: CGFloat) {}
    #endif
}

#if os(macOS)
private struct LGScrollViewFinder: NSViewRepresentable {
    let controller: LGScrollController
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async { [weak view] in
            var node = view?.superview
            while let current = node {
                if let sv = current as? NSScrollView {
                    controller.scrollView = sv
                    break
                }
                node = current.superview
            }
        }
        return view
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}
#elseif canImport(UIKit)
private struct LGScrollViewFinder: UIViewRepresentable {
    let controller: LGScrollController
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        DispatchQueue.main.async { [weak view] in
            var node = view?.superview
            while let current = node {
                if let sv = current as? UIScrollView {
                    controller.scrollView = sv
                    break
                }
                node = current.superview
            }
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#else
private struct LGScrollViewFinder: View {
    let controller: LGScrollController
    var body: some View { EmptyView() }
}
#endif

private struct LGScrollOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct LGScrollContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 1
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
