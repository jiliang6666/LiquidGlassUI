import Foundation
import LiquidGlassCore
import Observation
import SwiftUI

// MARK: - Contextual Hover Card

/// Rich preview card triggered by pointer hover with configurable open/close delays,
/// safe hover bridge so moving into the card keeps it open, and tap/focus fallback on iOS.
public struct LGHoverCard<Trigger: View, CardContent: View>: View {
    public var edge: Edge
    public var openDelay: Duration
    public var closeDelay: Duration
    public var maxWidth: CGFloat
    @ViewBuilder public let trigger: () -> Trigger
    @ViewBuilder public let cardContent: () -> CardContent

    @State private var isOpen = false
    @State private var triggerHovered = false
    @State private var cardHovered = false
    @State private var hoverTask: Task<Void, Never>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    public init(
        edge: Edge = .bottom,
        openDelay: Duration = .milliseconds(280),
        closeDelay: Duration = .milliseconds(160),
        maxWidth: CGFloat = 290,
        @ViewBuilder trigger: @escaping () -> Trigger,
        @ViewBuilder content: @escaping () -> CardContent
    ) {
        self.edge = edge
        self.openDelay = openDelay
        self.closeDelay = closeDelay
        self.maxWidth = maxWidth
        self.trigger = trigger
        self.cardContent = content
    }

    private var overlayAlignment: Alignment {
        switch edge {
        case .top: .top
        case .bottom: .bottom
        case .leading: .leading
        case .trailing: .trailing
        }
    }

    public var body: some View {
        let currentEdge = edge
        trigger()
            .onHover { hovering in
                triggerHovered = hovering
                reconcileHoverState()
            }
            #if os(iOS)
            .simultaneousGesture(
                TapGesture().onEnded {
                    withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.popover) {
                        isOpen.toggle()
                    }
                }
            )
            #endif
            .overlay(alignment: overlayAlignment) {
                if isOpen {
                    // Transparent bridge padding keeps pointer hover unbroken across the gap
                    cardContent()
                        .padding(LG.Space.md)
                        .frame(maxWidth: maxWidth, alignment: .leading)
                        .lgGlass(.regular, cornerRadius: LG.Radius.lg)
                        .shadow(color: .black.opacity(scheme == .dark ? 0.42 : 0.14), radius: 18, y: 8)
                        .padding(bridgePaddingEdge, 10)
                        .contentShape(Rectangle())
                        .onHover { hovering in
                            cardHovered = hovering
                            reconcileHoverState()
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .alignmentGuide(horizontalAlignmentGuide) { d in
                            switch currentEdge {
                            case .leading: d[.trailing]
                            case .trailing: d[.leading]
                            default: d[HorizontalAlignment.center]
                            }
                        }
                        .alignmentGuide(verticalAlignmentGuide) { d in
                            switch currentEdge {
                            case .top: d[.bottom]
                            case .bottom: d[.top]
                            default: d[VerticalAlignment.center]
                            }
                        }
                        .transition(reduceMotion ? .opacity : LGMotion.glassRevealTransition)
                        .zIndex(LGLayer.floating)
                }
            }
            .onDisappear {
                hoverTask?.cancel()
            }
    }

    private var bridgePaddingEdge: Edge.Set {
        switch edge {
        case .top: .bottom
        case .bottom: .top
        case .leading: .trailing
        case .trailing: .leading
        }
    }

    private var horizontalAlignmentGuide: HorizontalAlignment {
        switch edge {
        case .leading: .leading
        case .trailing: .trailing
        default: .center
        }
    }

    private var verticalAlignmentGuide: VerticalAlignment {
        switch edge {
        case .top: .top
        case .bottom: .bottom
        default: .center
        }
    }

    private func reconcileHoverState() {
        hoverTask?.cancel()
        let pointerInside = triggerHovered || cardHovered
        if pointerInside && !isOpen {
            hoverTask = Task { @MainActor in
                if openDelay > .zero {
                    try? await Task.sleep(for: openDelay)
                }
                guard !Task.isCancelled, triggerHovered || cardHovered else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.popover) {
                    isOpen = true
                }
            }
        } else if !pointerInside && isOpen {
            hoverTask = Task { @MainActor in
                if closeDelay > .zero {
                    try? await Task.sleep(for: closeDelay)
                }
                guard !Task.isCancelled, !triggerHovered, !cardHovered else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
                    isOpen = false
                }
            }
        }
    }
}

public extension View {
    /// Attaches a glass `LGHoverCard` preview to this view.
    func lgHoverCard<CardContent: View>(
        edge: Edge = .bottom,
        openDelay: Duration = .milliseconds(280),
        closeDelay: Duration = .milliseconds(160),
        maxWidth: CGFloat = 290,
        @ViewBuilder content: @escaping () -> CardContent
    ) -> some View {
        LGHoverCard(
            edge: edge,
            openDelay: openDelay,
            closeDelay: closeDelay,
            maxWidth: maxWidth,
            trigger: { self },
            content: content
        )
    }
}

// MARK: - Contextual Onboarding Tips

/// Presentation mode for `LGTip`.
public enum LGTipPresentation: String, CaseIterable, Sendable {
    case inline
    case floating
}

/// Observable store tracking dismissed contextual tips with optional `UserDefaults` persistence.
@MainActor
@Observable
public final class LGTipStore {
    public private(set) var dismissedIDs: Set<String>

    private let userDefaults: UserDefaults?
    private let storageKey: String

    public init(
        userDefaults: UserDefaults? = nil,
        storageKey: String = "lg.tips.dismissed"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        if let saved = userDefaults?.stringArray(forKey: storageKey) {
            self.dismissedIDs = Set(saved)
        } else {
            self.dismissedIDs = []
        }
    }

    public func isDismissed(_ id: String) -> Bool {
        dismissedIDs.contains(id)
    }

    public func isVisible(_ id: String) -> Bool {
        !dismissedIDs.contains(id)
    }

    public func dismiss(_ id: String) {
        let inserted = dismissedIDs.insert(id).inserted
        if inserted {
            persist()
        }
    }

    public func resetTip(_ id: String) {
        if dismissedIDs.remove(id) != nil {
            persist()
        }
    }

    public func resetTips() {
        guard !dismissedIDs.isEmpty else { return }
        dismissedIDs.removeAll()
        persist()
    }

    private func persist() {
        userDefaults?.set(Array(dismissedIDs).sorted(), forKey: storageKey)
    }
}

/// One-time contextual onboarding tip banner or floating card backed by `LGTipStore`.
public struct LGTip: View {
    public let id: String
    public let title: String
    public let message: String
    public var systemImage: String
    public var tint: Color?
    public var actionTitle: String?
    public var action: (() -> Void)?
    public var presentation: LGTipPresentation
    public let store: LGTipStore

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        id: String,
        title: String,
        message: String,
        systemImage: String = "lightbulb.fill",
        tint: Color? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil,
        presentation: LGTipPresentation = .inline,
        store: LGTipStore
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.tint = tint
        self.actionTitle = actionTitle
        self.action = action
        self.presentation = presentation
        self.store = store
    }

    public var body: some View {
        if store.isVisible(id) {
            let accent = tint ?? theme.accent
            HStack(alignment: .top, spacing: LG.Space.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(accent.opacity(0.14)))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: config.scaledFont(13.5), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(.primary)

                    Text(message)
                        .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let actionTitle, let action {
                        LGPillButton(actionTitle, tone: .accent) {
                            action()
                        }
                        .padding(.top, 4)
                    }
                }

                Spacer(minLength: 4)

                LGIconButton(
                    systemImage: "xmark",
                    label: LGStrings.text("lg.pattern.tip.dismiss", defaultValue: "关闭提示"),
                    tooltip: "",
                    size: 22
                ) {
                    withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
                        store.dismiss(id)
                    }
                }
            }
            .padding(LG.Space.md)
            .modifier(LGTipSurfaceModifier(presentation: presentation, accent: accent))
            .transition(reduceMotion ? .opacity : LGMotion.glassRevealTransition)
            .accessibilityElement(children: .contain)
        }
    }
}

private struct LGTipSurfaceModifier: ViewModifier {
    let presentation: LGTipPresentation
    let accent: Color

    func body(content: Content) -> some View {
        switch presentation {
        case .inline:
            content
                .lgSolidSurface(.surface, radius: LG.Radius.md)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(accent)
                        .frame(width: 3)
                        .padding(.vertical, 10)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                }
        case .floating:
            content
                .lgGlass(.regular, cornerRadius: LG.Radius.lg)
                .zIndex(LGLayer.floating)
        }
    }
}

// MARK: - Undo Stack, Shortcuts & Timed Undo Toast

/// Bounded, observable undo/redo history stack supporting named transactions and edit coalescing.
@MainActor
@Observable
public final class LGUndoStack<Snapshot> {
    public struct Entry {
        public let snapshot: Snapshot
        public let label: String?
        public let timestamp: Date

        public init(snapshot: Snapshot, label: String? = nil, timestamp: Date = Date()) {
            self.snapshot = snapshot
            self.label = label
            self.timestamp = timestamp
        }
    }

    public private(set) var current: Snapshot
    public private(set) var past: [Entry] = []
    public private(set) var future: [Entry] = []
    public let capacity: Int
    public let coalescingWindow: TimeInterval

    public init(
        initial: Snapshot,
        capacity: Int = 50,
        coalescingWindow: TimeInterval = 0
    ) {
        self.current = initial
        self.capacity = max(1, capacity)
        self.coalescingWindow = max(0, coalescingWindow)
    }

    public var canUndo: Bool { !past.isEmpty }
    public var canRedo: Bool { !future.isEmpty }
    public var undoActionName: String? { past.last?.label }
    public var redoActionName: String? { future.last?.label }

    /// Records a new state snapshot. Rapid edits with the same `label` within `coalescingWindow`
    /// merge into the active transaction without adding redundant undo steps.
    public func record(_ next: Snapshot, label: String? = nil, now: Date = Date()) {
        if coalescingWindow > 0,
           future.isEmpty,
           let last = past.last,
           last.label == label,
           now.timeIntervalSince(last.timestamp) <= coalescingWindow {
            past[past.count - 1] = Entry(snapshot: last.snapshot, label: last.label, timestamp: now)
            current = next
            return
        }

        past.append(Entry(snapshot: current, label: label, timestamp: now))
        if past.count > capacity {
            past.removeFirst(past.count - capacity)
        }
        future.removeAll()
        current = next
    }

    @discardableResult
    public func undo() -> Snapshot? {
        guard let previous = past.popLast() else { return nil }
        future.append(Entry(snapshot: current, label: previous.label, timestamp: Date()))
        current = previous.snapshot
        return current
    }

    @discardableResult
    public func redo() -> Snapshot? {
        guard let next = future.popLast() else { return nil }
        past.append(Entry(snapshot: current, label: next.label, timestamp: Date()))
        current = next.snapshot
        return current
    }

    public func clearHistory() {
        past.removeAll()
        future.removeAll()
    }

    public func reset(to snapshot: Snapshot) {
        current = snapshot
        clearHistory()
    }
}

private struct LGUndoShortcutsModifier: ViewModifier {
    let canUndo: Bool
    let canRedo: Bool
    let onUndo: () -> Void
    let onRedo: () -> Void

    func body(content: Content) -> some View {
        content.background {
            Group {
                if canUndo {
                    Button("") { onUndo() }
                        .keyboardShortcut("z", modifiers: .command)
                }
                if canRedo {
                    Button("") { onRedo() }
                        .keyboardShortcut("z", modifiers: [.command, .shift])
                }
            }
            .frame(width: 0, height: 0)
            .opacity(0.001)
            .accessibilityHidden(true)
        }
    }
}

public extension View {
    /// Registers standard `⌘Z` (Undo) and `⇧⌘Z` (Redo) keyboard shortcuts on this subtree.
    func lgUndoShortcuts(
        canUndo: Bool = true,
        canRedo: Bool = true,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void
    ) -> some View {
        modifier(LGUndoShortcutsModifier(canUndo: canUndo, canRedo: canRedo, onUndo: onUndo, onRedo: onRedo))
    }
}

/// Timed glass pill displaying a countdown ring and an instant Undo action button.
/// Automatically pauses countdown while hovered.
public struct LGUndoToast: View {
    public let message: String
    public var duration: TimeInterval
    public var undoTitle: String
    public let onUndo: () -> Void
    public let onDismiss: () -> Void

    @State private var remaining: TimeInterval
    @State private var isHovered = false
    @State private var timerTask: Task<Void, Never>?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config

    public init(
        message: String,
        duration: TimeInterval = 5.0,
        undoTitle: String? = nil,
        onUndo: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.message = message
        self.duration = max(0.5, duration)
        self.undoTitle = undoTitle ?? LGStrings.text("lg.pattern.undo.action", defaultValue: "撤销")
        self.onUndo = onUndo
        self.onDismiss = onDismiss
        _remaining = State(initialValue: max(0.5, duration))
    }

    private var progress: CGFloat {
        CGFloat(min(max(remaining / duration, 0), 1))
    }

    public var body: some View {
        HStack(spacing: LG.Space.sm) {
            ZStack {
                Circle()
                    .stroke(theme.accent.opacity(0.20), lineWidth: 2)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(ceil(remaining)))")
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 22, height: 22)
            .accessibilityHidden(true)

            Text(message)
                .font(.system(size: config.scaledFont(12.5), weight: .medium, design: config.fontDesign))
                .foregroundStyle(.primary)
                .lineLimit(2)

            LGPillButton(undoTitle, systemImage: "arrow.uturn.backward", tone: .accent) {
                timerTask?.cancel()
                onUndo()
                onDismiss()
            }

            LGIconButton(
                systemImage: "xmark",
                label: LGStrings.text("lg.pattern.undo.dismiss", defaultValue: "关闭撤销提示"),
                tooltip: "",
                size: 20
            ) {
                timerTask?.cancel()
                onDismiss()
            }
        }
        .padding(.leading, LG.Space.md)
        .padding(.trailing, LG.Space.sm)
        .padding(.vertical, LG.Space.xs)
        .lgGlass(.regular, cornerRadius: 999)
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear { startCountdown() }
        .onChange(of: message) { _, _ in
            remaining = max(0.5, duration)
            startCountdown()
        }
        .onChange(of: duration) { _, next in
            remaining = max(0.5, next)
            startCountdown()
        }
        .onDisappear { timerTask?.cancel() }
        .zIndex(LGLayer.toast)
        .accessibilityElement(children: .contain)
    }

    private func startCountdown() {
        timerTask?.cancel()
        timerTask = Task { @MainActor in
            let clock = ContinuousClock()
            var lastTick = clock.now
            while !Task.isCancelled && remaining > 0 {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled else { return }
                let now = clock.now
                let delta = now - lastTick
                lastTick = now
                if !isHovered {
                    let comps = delta.components
                    let elapsed = Double(comps.seconds) + Double(comps.attoseconds) / 1e18
                    remaining = max(0, remaining - elapsed)
                }
            }
            if !Task.isCancelled && remaining <= 0 {
                onDismiss()
            }
        }
    }
}
