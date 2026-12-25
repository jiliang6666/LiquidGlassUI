import Foundation
import LiquidGlassCore
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Shared text wrapping geometry preventing CJK trailing-character clipping inside tooltips.
public struct LGTooltipTextLayout: Equatable, Sendable {
    public static let horizontalInset: CGFloat = 11
    public static let verticalInset: CGFloat = 6
    public static let maximumTextWidth: CGFloat = 256
    public static let textControlAllowance: CGFloat = 10
    public static let shadowInset: CGFloat = 16

    public static var wrappingConstraintWidth: CGFloat {
        maximumTextWidth - textControlAllowance
    }

    #if os(macOS)
    public let textWidth: CGFloat
    public let textHeight: CGFloat
    public let isMultiline: Bool

    public init(text: String, font: NSFont) {
        let measuredWidth = Self.wrappingConstraintWidth
        let measuredSize = (text as NSString).boundingRect(
            with: NSSize(width: measuredWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        ).size
        let singleLineHeight = ceil(font.ascender - font.descender + font.leading)
        textWidth = min(ceil(measuredSize.width) + Self.textControlAllowance, Self.maximumTextWidth)
        textHeight = ceil(measuredSize.height)
        isMultiline = text.contains("\n") || textHeight > singleLineHeight + 4
    }

    public var containerSize: NSSize {
        NSSize(
            width: textWidth + Self.horizontalInset * 2,
            height: textHeight + Self.verticalInset * 2
        )
    }
    #endif
}

private struct LGTooltipsActiveKey: EnvironmentKey {
    static let defaultValue = true
}

public extension EnvironmentValues {
    /// Controls whether instant hover tooltips are permitted in the current subtree.
    var lgTooltipsActive: Bool {
        get { self[LGTooltipsActiveKey.self] }
        set { self[LGTooltipsActiveKey.self] = newValue }
    }
}

#if os(macOS)
private struct LGTooltipBubbleView: View {
    let text: String
    let isMultiline: Bool
    let theme: LGThemeTokens
    let isDark: Bool
    let reduceTransparency: Bool

    private var cornerRadius: CGFloat { 10 }

    var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        Group {
            if isMultiline {
                label.background { bubbleSurface(shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), usesGlass: usesGlass) }
            } else {
                label.background { bubbleSurface(shape: Capsule(), usesGlass: usesGlass) }
            }
        }
        .shadow(
            color: .black.opacity(isDark ? 0.34 : 0.12),
            radius: 10,
            y: 4
        )
        .padding(LGTooltipTextLayout.shadowInset)
        .environment(\.colorScheme, isDark ? .dark : .light)
    }

    private var label: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(isDark ? Color.white.opacity(0.94) : Color.primary.opacity(0.88))
            .multilineTextAlignment(.leading)
            .lineLimit(6)
            .fixedSize(horizontal: !isMultiline, vertical: true)
            .frame(maxWidth: LGTooltipTextLayout.maximumTextWidth, alignment: .leading)
            .padding(.horizontal, LGTooltipTextLayout.horizontalInset)
            .padding(.vertical, LGTooltipTextLayout.verticalInset)
    }

    @ViewBuilder
    private func bubbleSurface<S: InsettableShape>(shape: S, usesGlass: Bool) -> some View {
        if #available(macOS 26.0, *), usesGlass {
            let tint = isDark
                ? theme.windowBase.opacity(0.55)
                : Color.white.opacity(0.72)
            Color.clear
                .glassEffect(.regular.tint(tint), in: shape)
                .overlay {
                    shape.fill(
                        LinearGradient(
                            colors: [.white.opacity(isDark ? 0.10 : 0.42), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .allowsHitTesting(false)
                }
                .overlay {
                    shape.strokeBorder(
                        isDark
                            ? LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                            : LinearGradient(colors: [.white.opacity(0.92), .white.opacity(0.32), .black.opacity(0.08)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 0.65
                    )
                    .allowsHitTesting(false)
                }
        } else {
            let fill = reduceTransparency
                ? AnyShapeStyle(theme.windowBase)
                : AnyShapeStyle(
                    LinearGradient(
                        colors: isDark
                            ? [theme.windowBase.opacity(0.96), theme.windowBase.opacity(0.90)]
                            : [Color.white.opacity(0.94), theme.windowBase.opacity(0.90)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            shape
                .fill(fill)
                .overlay {
                    shape.strokeBorder(
                        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.10),
                        lineWidth: 0.65
                    )
                    .allowsHitTesting(false)
                }
        }
    }
}

/// Singleton borderless frosted tooltip (`ignoresMouseEvents = true`) rendered with the active
/// `LGThemeTokens` so tips harmonize optically with every card, switch, and pill in the window.
@MainActor
public final class LGInstantTooltipPresenter {
    public static let shared = LGInstantTooltipPresenter()

    private let panel: NSPanel
    private var hostingView: NSHostingView<LGTooltipBubbleView>
    private weak var activeAnchor: NSView?
    private var activeText: String = ""
    private var resignObserver: NSObjectProtocol?
    private var menuTrackingObserver: NSObjectProtocol?
    private var localDismissMonitor: Any?
    private var started = false
    private var showGeneration: UInt64 = 0

    public var isShowing: Bool { panel.isVisible }

    private init() {
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 120, height: 48),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 2)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        // Shadow is rendered inside SwiftUI with explicit transparent inset to match the glass family.
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        hostingView = NSHostingView(
            rootView: LGTooltipBubbleView(
                text: "",
                isMultiline: false,
                theme: .fallback,
                isDark: false,
                reduceTransparency: false
            )
        )
        hostingView.sizingOptions = []
        panel.contentView = hostingView
        start()
    }

    public func start() {
        guard !started else { return }
        started = true

        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.forceHide() }
        }

        menuTrackingObserver = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.forceHide() }
        }

        localDismissMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible else { return }
                self.forceHide()
            }
            return event
        }
    }

    public func stop() {
        forceHide()
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
            self.resignObserver = nil
        }
        if let menuTrackingObserver {
            NotificationCenter.default.removeObserver(menuTrackingObserver)
            self.menuTrackingObserver = nil
        }
        if let localDismissMonitor {
            NSEvent.removeMonitor(localDismissMonitor)
            self.localDismissMonitor = nil
        }
        started = false
    }

    public func show(
        text: String,
        anchor: NSView,
        preferredEdge: Edge = .top,
        theme: LGThemeTokens = .fallback,
        isDark: Bool? = nil,
        reduceTransparency: Bool = false,
        reduceMotion: Bool = false
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let anchorWindow = anchor.window else {
            forceHide()
            return
        }
        if activeAnchor === anchor, panel.isVisible, activeText == trimmed {
            return
        }
        start()
        showGeneration &+= 1

        let resolvedDark = isDark ?? (anchorWindow.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
        let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        let layout = LGTooltipTextLayout(text: trimmed, font: font)
        let inset = LGTooltipTextLayout.shadowInset

        hostingView.rootView = LGTooltipBubbleView(
            text: trimmed,
            isMultiline: layout.isMultiline,
            theme: theme,
            isDark: resolvedDark,
            reduceTransparency: reduceTransparency
        )
        hostingView.layoutSubtreeIfNeeded()
        let fitted = hostingView.fittingSize
        let fallbackBubble = layout.containerSize
        let panelSize = NSSize(
            width: max(ceil(fitted.width), fallbackBubble.width + inset * 2),
            height: max(ceil(fitted.height), fallbackBubble.height + inset * 2)
        )
        let bubbleSize = NSSize(
            width: panelSize.width - inset * 2,
            height: panelSize.height - inset * 2
        )
        hostingView.frame = NSRect(origin: .zero, size: panelSize)

        let anchorRectInScreen = anchorWindow.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screenVisible = anchorWindow.screen?.visibleFrame
            ?? NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1512, height: 949)

        let desiredBubbleX = anchorRectInScreen.midX - bubbleSize.width / 2
        let clampedBubbleX = max(screenVisible.minX + 8, min(desiredBubbleX, screenVisible.maxX - bubbleSize.width - 8))

        let gap: CGFloat = 7
        let aboveBubbleY = anchorRectInScreen.maxY + gap
        let belowBubbleY = anchorRectInScreen.minY - bubbleSize.height - gap
        let finalBubbleY: CGFloat
        if preferredEdge == .bottom {
            finalBubbleY = belowBubbleY >= screenVisible.minY + 8
                ? belowBubbleY
                : min(screenVisible.maxY - bubbleSize.height - 4, aboveBubbleY)
        } else {
            finalBubbleY = aboveBubbleY + bubbleSize.height <= screenVisible.maxY - 4
                ? aboveBubbleY
                : max(screenVisible.minY + 8, belowBubbleY)
        }

        let panelFrame = NSRect(
            x: clampedBubbleX - inset,
            y: finalBubbleY - inset,
            width: panelSize.width,
            height: panelSize.height
        )

        let wasVisible = panel.isVisible
        activeAnchor = anchor
        activeText = trimmed
        panel.setFrame(panelFrame, display: true)
        if !wasVisible && !reduceMotion {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.10
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            }
        } else {
            panel.alphaValue = 1
            panel.orderFrontRegardless()
        }
    }

    public func updateIfShowing(
        text: String,
        anchor: NSView,
        preferredEdge: Edge = .top,
        theme: LGThemeTokens = .fallback,
        isDark: Bool? = nil,
        reduceTransparency: Bool = false,
        reduceMotion: Bool = false
    ) {
        guard activeAnchor === anchor, panel.isVisible else { return }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            forceHide()
        } else {
            show(
                text: text,
                anchor: anchor,
                preferredEdge: preferredEdge,
                theme: theme,
                isDark: isDark,
                reduceTransparency: reduceTransparency,
                reduceMotion: reduceMotion
            )
        }
    }

    public func hide(anchor: NSView) {
        guard activeAnchor === anchor else { return }
        forceHide()
    }

    public func forceHide() {
        showGeneration &+= 1
        activeAnchor = nil
        activeText = ""
        if panel.isVisible {
            panel.orderOut(nil)
            panel.alphaValue = 1
        }
    }
}

private final class LGTooltipAnchorHostView: NSView {
    var onReady: (@MainActor (NSView) -> Void)?
    private var didNotifyReady = false

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            didNotifyReady = false
        } else {
            notifyReadyIfLaidOut()
        }
    }

    override func layout() {
        super.layout()
        notifyReadyIfLaidOut()
    }

    private func notifyReadyIfLaidOut() {
        guard !didNotifyReady, window != nil, bounds.width > 0, bounds.height > 0 else { return }
        didNotifyReady = true
        onReady?(self)
    }
}

private final class LGTooltipAnchorHolder {
    weak var view: NSView?
}

private struct LGTooltipAnchorBridge: NSViewRepresentable {
    let holder: LGTooltipAnchorHolder
    let onReady: @MainActor (NSView) -> Void

    func makeNSView(context: Context) -> LGTooltipAnchorHostView {
        let view = LGTooltipAnchorHostView()
        view.onReady = onReady
        holder.view = view
        return view
    }

    func updateNSView(_ nsView: LGTooltipAnchorHostView, context: Context) {
        nsView.onReady = onReady
        holder.view = nsView
    }

    static func dismantleNSView(_ nsView: LGTooltipAnchorHostView, coordinator: ()) {
        nsView.onReady = nil
        LGInstantTooltipPresenter.shared.hide(anchor: nsView)
    }
}

private struct LGTooltipModifier: ViewModifier {
    let text: String
    var edge: Edge

    @State private var holder = LGTooltipAnchorHolder()
    @State private var isHovered = false
    @Environment(\.lgTooltipsActive) private var tooltipsActive
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var tipText: String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    func body(content: Content) -> some View {
        // Keep the outer modifier chain stable while mounting the AppKit anchor NSViewRepresentable
        // lazily ONLY while hovered so resting controls incur zero NSView subview overhead.
        content
                .accessibilityHint(tipText ?? "")
                .background {
                    if isHovered, let tipText, tooltipsActive {
                        LGTooltipAnchorBridge(holder: holder) { anchor in
                            guard isHovered, tooltipsActive, !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                            show(tipText, anchor: anchor)
                        }
                    }
                }
                .onHover { hovering in
                    if hovering {
                        guard !LGFocusVisibilityModel.shared.pointerScrolling, let tipText, tooltipsActive else { return }
                        isHovered = true
                        if let anchor = holder.view, anchor.window != nil {
                            show(tipText, anchor: anchor)
                        }
                    } else {
                        isHovered = false
                        hide()
                    }
                }
                .onChange(of: text) { _, next in
                    guard let anchor = holder.view else { return }
                    if next.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        isHovered = false
                        hide()
                        return
                    }
                    LGInstantTooltipPresenter.shared.updateIfShowing(
                        text: next,
                        anchor: anchor,
                        preferredEdge: edge,
                        theme: theme,
                        isDark: colorScheme == .dark,
                        reduceTransparency: reduceTransparency,
                        reduceMotion: reduceMotion
                    )
                }
                .onChange(of: tooltipsActive) { _, active in
                    if !active {
                        isHovered = false
                        hide()
                    }
                }
                .onDisappear {
                    isHovered = false
                    hide()
                }
    }

    private func show(_ tipText: String, anchor: NSView) {
        guard tooltipsActive else { return }
        LGInstantTooltipPresenter.shared.show(
            text: tipText,
            anchor: anchor,
            preferredEdge: edge,
            theme: theme,
            isDark: colorScheme == .dark,
            reduceTransparency: reduceTransparency,
            reduceMotion: reduceMotion
        )
    }

    private func hide() {
        guard let anchor = holder.view else { return }
        LGInstantTooltipPresenter.shared.hide(anchor: anchor)
    }
}
#endif

public extension View {
    /// Displays an instant, theme-harmonized glass floating tooltip on macOS.
    /// On iOS, attaches the copy solely as an accessibility hint.
    func lgTooltip(_ text: String, edge: Edge = .top) -> some View {
        #if os(macOS)
        modifier(LGTooltipModifier(text: text, edge: edge))
        #else
        return accessibilityHint(text.trimmingCharacters(in: .whitespacesAndNewlines))
        #endif
    }
}
