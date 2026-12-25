import Observation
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

private struct LGScrollGeometrySnapshot: Equatable, Sendable {
    let offsetY: CGFloat
    let contentHeight: CGFloat
    let viewportHeight: CGFloat

    init(offsetY: CGFloat, contentHeight: CGFloat, viewportHeight: CGFloat) {
        self.offsetY = (offsetY * 2).rounded() / 2
        self.contentHeight = (max(1, contentHeight) * 2).rounded() / 2
        self.viewportHeight = (max(1, viewportHeight) * 2).rounded() / 2
    }
}

/// Isolated scroll geometry & thumb visibility state observed only by scrollbar and pull-to-refresh
/// child views so 120Hz scroll updates never invalidate `LGScrollView.body` or its user `content()`.
@MainActor
@Observable
private final class LGScrollMetricsModel {
    var viewportHeight: CGFloat = 1
    var contentHeight: CGFloat = 1
    var scrollOffset: CGFloat = 0
    var pullProgress: CGFloat = 0
    var isActivelyScrolling = false
    var isHoveringTrack = false
    var isDraggingThumb = false

    @ObservationIgnored var lastScrollInstant: ContinuousClock.Instant?
    @ObservationIgnored var scrollPhaseActive = false
    @ObservationIgnored var dragStartThumbY: CGFloat = 0
    @ObservationIgnored var hideBarTask: Task<Void, Never>?
    @ObservationIgnored var pullTriggered = false
    @ObservationIgnored let scrollBridge = LGScrollController()

    var hasOverflow: Bool { contentHeight > viewportHeight + 2 }

    func updateViewportHeight(_ height: CGFloat) {
        let clamped = max(1, height)
        if abs(clamped - viewportHeight) > 0.5 {
            viewportHeight = clamped
        }
    }

    func updateContentHeight(_ height: CGFloat) {
        let clamped = max(1, height)
        if abs(clamped - contentHeight) > 0.5 {
            contentHeight = clamped
        }
    }

    func updateScrollOffset(
        _ offset: CGFloat,
        onScrollOffsetChange: ((CGFloat) -> Void)?,
        hasRefresh: Bool,
        isRefreshing: Bool,
        triggerRefresh: () -> Void
    ) {
        // Ignore sub-pixel jitter so idle layout passes don't churn the scrollbar.
        guard abs(offset - scrollOffset) > 0.5 else { return }
        scrollOffset = offset
        if hasRefresh {
            let nextProgress: CGFloat = offset < 0 ? min(1, max(0, (-offset) / 68)) : 0
            if abs(nextProgress - pullProgress) > 0.004 || (nextProgress == 0 && pullProgress != 0) {
                pullProgress = nextProgress
            }
        }
        onScrollOffsetChange?(max(0, offset))
        markScrolling()
        if hasRefresh && !isRefreshing && !isDraggingThumb {
            if -offset >= 72 && !pullTriggered {
                pullTriggered = true
                triggerRefresh()
            } else if offset >= -6 {
                pullTriggered = false
            }
        }
    }

    func setScrollPhaseActive(_ active: Bool) {
        scrollPhaseActive = active
        if active {
            markScrolling()
        } else if isActivelyScrolling {
            lastScrollInstant = ContinuousClock.now
            markScrolling()
        }
    }

    func markScrolling() {
        lastScrollInstant = ContinuousClock.now
        if !isActivelyScrolling { isActivelyScrolling = true }
        guard hideBarTask == nil else { return }
        // One timer per scroll burst instead of a new Task for every scroll frame.
        hideBarTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled, let self else { return }
                let elapsed = self.lastScrollInstant?.duration(to: ContinuousClock.now) ?? .seconds(1)
                if !self.isDraggingThumb, !self.scrollPhaseActive, elapsed > .milliseconds(850) {
                    self.isActivelyScrolling = false
                    self.hideBarTask = nil
                    return
                }
            }
        }
    }

    func cancelHideTask() {
        hideBarTask?.cancel()
        hideBarTask = nil
    }
}

private struct LGScrollRefreshSlot: View {
    let metrics: LGScrollMetricsModel
    let isRefreshing: Bool
    let refreshTitle: String
    let lastRefreshed: Date?
    let onManualRefresh: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let progress = metrics.pullProgress
        LGRefreshHeader(
            progress: progress,
            isRefreshing: isRefreshing,
            prompt: progress >= 1
                ? LGStrings.text("lg.scroll.releaseToRefresh", defaultValue: "松开立即刷新")
                : refreshTitle,
            lastUpdated: lastRefreshed,
            onManualRefresh: onManualRefresh
        )
        .frame(height: isRefreshing ? 48 : (progress > 0.05 ? max(28, 48 * progress) : 0))
        .opacity(isRefreshing ? 1 : Double(progress))
        .clipped()
        .animation(reduceMotion ? nil : LG.Motion.content, value: isRefreshing)
    }
}

private struct LGScrollbarOverlay: View {
    let metrics: LGScrollMetricsModel
    let visibility: LGComponentConfig.ScrollbarVisibility

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    private var barVisible: Bool {
        guard metrics.hasOverflow else { return false }
        return switch visibility {
        case .always: true
        case .hidden: false
        case .auto: metrics.isActivelyScrolling || metrics.isHoveringTrack || metrics.isDraggingThumb
        }
    }

    var body: some View {
        if metrics.hasOverflow {
            let trackPadding: CGFloat = 4
            let thumbMetrics = LGScrollBarMath.thumbMetrics(
                viewportHeight: metrics.viewportHeight,
                contentHeight: metrics.contentHeight,
                scrollOffset: metrics.scrollOffset,
                trackPadding: trackPadding
            )
            let isHovered = metrics.isHoveringTrack
            let isDragging = metrics.isDraggingThumb
            let visible = barVisible
            let active = isHovered || isDragging
            let thumbTint = config.scrollbarTint ?? (isDragging ? theme.accent : (scheme == .dark ? Color.white : Color.primary))
            let thumbWidth: CGFloat = isDragging ? 8.5 : (isHovered ? 7.5 : 5)

            ZStack(alignment: .topTrailing) {
                // Track hit area allowing click-to-jump and direct thumb drag.
                Color.clear
                    .frame(width: 14)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if !metrics.isDraggingThumb {
                                    let thumbTop = trackPadding + thumbMetrics.thumbY
                                    let thumbBottom = thumbTop + thumbMetrics.thumbHeight
                                    if value.startLocation.y >= thumbTop && value.startLocation.y <= thumbBottom {
                                        metrics.dragStartThumbY = thumbMetrics.thumbY
                                    } else {
                                        // Jump thumb center to click location first
                                        let centered = value.startLocation.y - trackPadding - thumbMetrics.thumbHeight / 2
                                        metrics.dragStartThumbY = min(max(0, centered), thumbMetrics.maxThumbTravel)
                                        let targetOffset = LGScrollBarMath.contentOffset(
                                            forThumbY: metrics.dragStartThumbY,
                                            metrics: thumbMetrics
                                        )
                                        metrics.scrollBridge.scrollTo(y: targetOffset)
                                    }
                                    metrics.isDraggingThumb = true
                                    metrics.markScrolling()
                                } else {
                                    let nextThumbY = metrics.dragStartThumbY + value.translation.height
                                    let targetOffset = LGScrollBarMath.contentOffset(
                                        forThumbY: nextThumbY,
                                        metrics: thumbMetrics
                                    )
                                    metrics.scrollBridge.scrollTo(y: targetOffset)
                                    metrics.markScrolling()
                                }
                            }
                            .onEnded { _ in
                                metrics.isDraggingThumb = false
                                metrics.markScrolling()
                            }
                    )
                    .allowsHitTesting(visible || isDragging)

                Capsule()
                    .fill(thumbTint.opacity(isDragging ? 0.68 : (isHovered ? 0.44 : 0.26)))
                    .overlay {
                        Capsule().strokeBorder(.white.opacity(scheme == .dark ? 0.24 : 0.58), lineWidth: config.borderWidth(0.5))
                    }
                    .frame(width: thumbWidth, height: thumbMetrics.thumbHeight)
                    .offset(x: -3, y: trackPadding + thumbMetrics.thumbY)
                    .opacity(visible ? 1 : 0)
                    .allowsHitTesting(false)
                    .animation(reduceMotion || config.motion == .instant ? nil : LG.Motion.hover, value: active)
                    .animation(reduceMotion || config.motion == .instant ? nil : .easeOut(duration: 0.22), value: visible)
            }
            #if os(macOS)
            .frame(width: 22, alignment: .topTrailing)
            .contentShape(Rectangle())
            .onHover { hovering in
                if metrics.isHoveringTrack != hovering {
                    metrics.isHoveringTrack = hovering
                }
            }
            #else
            .allowsHitTesting(visible || isDragging)
            #endif
            .accessibilityHidden(true)
        }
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

    @Environment(\.lgComponentConfig) private var config

    @State private var metrics = LGScrollMetricsModel()
    @State private var isRefreshing = false
    @State private var lastRefreshed: Date?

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

    private var scrollBody: some View {
        VStack(spacing: 0) {
            LGScrollViewFinder(controller: metrics.scrollBridge)
                .frame(width: 0, height: 0)

            if onRefresh != nil {
                LGScrollRefreshSlot(
                    metrics: metrics,
                    isRefreshing: isRefreshing,
                    refreshTitle: refreshTitle,
                    lastRefreshed: lastRefreshed,
                    onManualRefresh: triggerRefresh
                )
            }

            content()
        }
    }

    public var body: some View {
        Group {
            if #available(macOS 15.0, iOS 18.0, *) {
                ScrollView(.vertical, showsIndicators: false) {
                    scrollBody
                }
                .onScrollGeometryChange(for: LGScrollGeometrySnapshot.self) { geo in
                    LGScrollGeometrySnapshot(
                        offsetY: geo.contentOffset.y + geo.contentInsets.top,
                        contentHeight: geo.contentSize.height,
                        viewportHeight: geo.containerSize.height
                    )
                } action: { _, next in
                    metrics.updateViewportHeight(next.viewportHeight)
                    metrics.updateContentHeight(next.contentHeight)
                    metrics.updateScrollOffset(
                        next.offsetY,
                        onScrollOffsetChange: onScrollOffsetChange,
                        hasRefresh: onRefresh != nil,
                        isRefreshing: isRefreshing,
                        triggerRefresh: triggerRefresh
                    )
                }
                .onScrollPhaseChange { _, newPhase in
                    let active = newPhase != .idle
                    metrics.setScrollPhaseActive(active)
                    LGFocusVisibilityModel.shared.setPointerScrolling(active)
                }
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    scrollBody
                        .background {
                            GeometryReader { proxy in
                                Color.clear
                                    .preference(key: LGScrollOffsetKey.self, value: -proxy.frame(in: .named("lg.scroll.space")).minY)
                                    .preference(key: LGScrollContentHeightKey.self, value: proxy.size.height)
                            }
                        }
                }
                .coordinateSpace(name: "lg.scroll.space")
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    metrics.updateViewportHeight(height)
                }
                .onPreferenceChange(LGScrollContentHeightKey.self) { height in
                    metrics.updateContentHeight(height)
                }
                .onPreferenceChange(LGScrollOffsetKey.self) { offset in
                    metrics.updateScrollOffset(
                        offset,
                        onScrollOffsetChange: onScrollOffsetChange,
                        hasRefresh: onRefresh != nil,
                        isRefreshing: isRefreshing,
                        triggerRefresh: triggerRefresh
                    )
                }
            }
        }
        .overlay(alignment: .trailing) {
            if effectiveVisibility != .hidden {
                LGScrollbarOverlay(metrics: metrics, visibility: effectiveVisibility)
            }
        }
        .onDisappear {
            if metrics.scrollPhaseActive {
                metrics.scrollPhaseActive = false
                LGFocusVisibilityModel.shared.setPointerScrolling(false)
            }
            metrics.cancelHideTask()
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
