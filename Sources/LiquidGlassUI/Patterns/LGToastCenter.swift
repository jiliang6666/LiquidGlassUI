import Foundation
import LiquidGlassCore
import Observation
import SwiftUI
#if os(iOS)
import UIKit
#endif

// MARK: - Placement & Entry Models

/// Six viewport anchor placements for `LGToastStack` and `View.lgToastOverlay`.
public enum LGToastPlacement: String, CaseIterable, Sendable {
    case topLeading
    case topCenter
    case topTrailing
    case bottomLeading
    case bottomCenter
    case bottomTrailing

    public var alignment: Alignment {
        switch self {
        case .topLeading: .topLeading
        case .topCenter: .top
        case .topTrailing: .topTrailing
        case .bottomLeading: .bottomLeading
        case .bottomCenter: .bottom
        case .bottomTrailing: .bottomTrailing
        }
    }

    public var edge: Edge {
        switch self {
        case .topLeading, .topCenter, .topTrailing: .top
        case .bottomLeading, .bottomCenter, .bottomTrailing: .bottom
        }
    }

    public var horizontalAlignment: HorizontalAlignment {
        switch self {
        case .topLeading, .bottomLeading: .leading
        case .topCenter, .bottomCenter: .center
        case .topTrailing, .bottomTrailing: .trailing
        }
    }
}

/// Notification entry managed by `LGToastCenter`.
public struct LGToastEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var message: String?
    public var tone: LGStatusTone
    public var systemImage: String?
    public var actionTitle: String?
    public let action: (@MainActor @Sendable () -> Void)?
    public var duration: Duration
    public var coalesceKey: String?
    public var repeatCount: Int
    public var isPaused: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        message: String? = nil,
        tone: LGStatusTone = .info,
        systemImage: String? = nil,
        actionTitle: String? = nil,
        action: (@MainActor @Sendable () -> Void)? = nil,
        duration: Duration = .seconds(3.6),
        coalesceKey: String? = nil,
        repeatCount: Int = 1,
        isPaused: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.tone = tone
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
        self.duration = duration
        self.coalesceKey = coalesceKey
        self.repeatCount = max(1, repeatCount)
        self.isPaused = isPaused
        self.createdAt = createdAt
    }

    public var resolvedSystemImage: String {
        systemImage ?? tone.lgSymbolName
    }

    public static func == (lhs: LGToastEntry, rhs: LGToastEntry) -> Bool {
        lhs.id == rhs.id
            && lhs.title == rhs.title
            && lhs.message == rhs.message
            && lhs.tone == rhs.tone
            && lhs.systemImage == rhs.systemImage
            && lhs.actionTitle == rhs.actionTitle
            && lhs.duration == rhs.duration
            && lhs.coalesceKey == rhs.coalesceKey
            && lhs.repeatCount == rhs.repeatCount
            && lhs.isPaused == rhs.isPaused
    }
}

// MARK: - Accessibility Announcement Helper

/// Platform-safe VoiceOver announcement helper supporting polite vs. assertive urgency.
@MainActor
public enum LGToastAnnouncer {
    public enum Urgency: Sendable {
        case polite
        case assertive
    }

    public static func announce(_ text: String, urgency: Urgency = .polite) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var attributed = AttributedString(text)
        attributed.accessibilitySpeechAnnouncementPriority = (urgency == .assertive) ? .high : .default
        AccessibilityNotification.Announcement(attributed).post()
    }
}

// MARK: - Observable Toast Center

/// Enhanced notification center supporting duplicate coalescing (`×N` repeat pill),
/// rate-limited visible stack with FIFO overflow queue, hover-to-pause timers,
/// swipe-to-dismiss momentum physics, and VoiceOver announcements.
@MainActor
@Observable
public final class LGToastCenter {
    public let maxVisible: Int
    public private(set) var visible: [LGToastEntry] = []
    public private(set) var queue: [LGToastEntry] = []
    public var announcesAccessibility: Bool

    private struct TimerRecord {
        var remainingSeconds: TimeInterval
        var startedAt: Date?
        var task: Task<Void, Never>?
    }

    private var timers: [UUID: TimerRecord] = [:]

    public init(maxVisible: Int = 3, announcesAccessibility: Bool = true) {
        self.maxVisible = max(1, maxVisible)
        self.announcesAccessibility = announcesAccessibility
    }

    /// Posts a toast entry, coalescing duplicates with the same `coalesceKey` into an active/queued entry.
    @discardableResult
    public func post(_ entry: LGToastEntry) -> UUID {
        // 1. Coalesce against active visible toasts
        if let key = entry.coalesceKey, !key.isEmpty {
            if let idx = visible.firstIndex(where: { $0.coalesceKey == key }) {
                visible[idx].repeatCount += 1
                visible[idx].title = entry.title
                visible[idx].message = entry.message
                visible[idx].tone = entry.tone
                visible[idx].systemImage = entry.systemImage
                visible[idx].actionTitle = entry.actionTitle
                visible[idx].duration = entry.duration
                visible[idx].createdAt = entry.createdAt
                let existingID = visible[idx].id
                if !visible[idx].isPaused {
                    scheduleTimer(for: existingID, seconds: durationSeconds(entry.duration))
                } else {
                    timers[existingID]?.remainingSeconds = durationSeconds(entry.duration)
                }
                announceIfNeeded(visible[idx])
                return existingID
            }
            if let qIdx = queue.firstIndex(where: { $0.coalesceKey == key }) {
                queue[qIdx].repeatCount += 1
                queue[qIdx].title = entry.title
                queue[qIdx].message = entry.message
                queue[qIdx].tone = entry.tone
                queue[qIdx].systemImage = entry.systemImage
                queue[qIdx].actionTitle = entry.actionTitle
                queue[qIdx].duration = entry.duration
                queue[qIdx].createdAt = entry.createdAt
                return queue[qIdx].id
            }
        }

        // 2. Display immediately if below maxVisible, otherwise enqueue
        if visible.count < maxVisible {
            visible.append(entry)
            scheduleTimer(for: entry.id, seconds: durationSeconds(entry.duration))
            announceIfNeeded(entry)
        } else {
            queue.append(entry)
        }
        return entry.id
    }

    @discardableResult
    public func post(
        _ title: String,
        message: String? = nil,
        tone: LGStatusTone = .info,
        systemImage: String? = nil,
        actionTitle: String? = nil,
        duration: Duration = .seconds(3.6),
        coalesceKey: String? = nil,
        action: (@MainActor @Sendable () -> Void)? = nil
    ) -> UUID {
        post(
            LGToastEntry(
                title: title,
                message: message,
                tone: tone,
                systemImage: systemImage,
                actionTitle: actionTitle,
                action: action,
                duration: duration,
                coalesceKey: coalesceKey
            )
        )
    }

    @discardableResult
    public func info(_ title: String, message: String? = nil, coalesceKey: String? = nil) -> UUID {
        post(title, message: message, tone: .info, coalesceKey: coalesceKey)
    }

    @discardableResult
    public func success(_ title: String, message: String? = nil, coalesceKey: String? = nil) -> UUID {
        post(title, message: message, tone: .success, coalesceKey: coalesceKey)
    }

    @discardableResult
    public func warning(_ title: String, message: String? = nil, coalesceKey: String? = nil) -> UUID {
        post(title, message: message, tone: .warning, coalesceKey: coalesceKey)
    }

    @discardableResult
    public func danger(_ title: String, message: String? = nil, coalesceKey: String? = nil) -> UUID {
        post(title, message: message, tone: .danger, coalesceKey: coalesceKey)
    }

    /// Pauses automatic dismissal for a hovered toast, preserving remaining time.
    public func pauseTimer(id: UUID, now: Date = Date()) {
        guard let idx = visible.firstIndex(where: { $0.id == id }) else { return }
        guard !visible[idx].isPaused else { return }
        visible[idx].isPaused = true

        if var record = timers[id] {
            record.task?.cancel()
            record.task = nil
            if let startedAt = record.startedAt {
                let elapsed = max(0, now.timeIntervalSince(startedAt))
                record.remainingSeconds = max(0, record.remainingSeconds - elapsed)
            }
            record.startedAt = nil
            timers[id] = record
        }
    }

    /// Resumes automatic dismissal for a previously paused toast with its remaining duration.
    public func resumeTimer(id: UUID, now: Date = Date()) {
        guard let idx = visible.firstIndex(where: { $0.id == id }) else { return }
        guard visible[idx].isPaused else { return }
        visible[idx].isPaused = false

        let totalDuration = durationSeconds(visible[idx].duration)
        // Sticky toasts (`.zero` duration) remain open until manually dismissed.
        guard totalDuration > 0 else { return }
        let remaining = timers[id]?.remainingSeconds ?? totalDuration
        // Small grace period so exiting hover near/at 0s still dismisses cleanly instead of becoming immortal.
        scheduleTimer(for: id, seconds: max(0.4, remaining), now: now)
    }

    /// Remaining auto-dismiss duration in seconds (exposed for deterministic inspection & tests).
    public func remainingSeconds(for id: UUID, now: Date = Date()) -> TimeInterval? {
        guard let record = timers[id] else { return nil }
        if let startedAt = record.startedAt {
            let elapsed = max(0, now.timeIntervalSince(startedAt))
            return max(0, record.remainingSeconds - elapsed)
        }
        return record.remainingSeconds
    }

    /// Dismisses an active or queued toast and drains the overflow queue into the vacated slot.
    public func dismiss(id: UUID) {
        timers[id]?.task?.cancel()
        timers.removeValue(forKey: id)

        if let idx = visible.firstIndex(where: { $0.id == id }) {
            visible.remove(at: idx)
            drainQueue()
        } else {
            queue.removeAll { $0.id == id }
        }
    }

    public func dismissAll() {
        for record in timers.values {
            record.task?.cancel()
        }
        timers.removeAll()
        visible.removeAll()
        queue.removeAll()
    }

    private func drainQueue() {
        while visible.count < maxVisible && !queue.isEmpty {
            let next = queue.removeFirst()
            visible.append(next)
            scheduleTimer(for: next.id, seconds: durationSeconds(next.duration))
            announceIfNeeded(next)
        }
    }

    private func scheduleTimer(for id: UUID, seconds: TimeInterval, now: Date = Date()) {
        timers[id]?.task?.cancel()
        guard seconds > 0 else {
            timers[id] = TimerRecord(remainingSeconds: 0, startedAt: nil, task: nil)
            return
        }
        let task = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(Int64((seconds * 1000).rounded())))
            } catch {
                return
            }
            guard !Task.isCancelled, let self else { return }
            self.dismiss(id: id)
        }
        timers[id] = TimerRecord(remainingSeconds: seconds, startedAt: now, task: task)
    }

    private func durationSeconds(_ duration: Duration) -> TimeInterval {
        let components = duration.components
        return Double(components.seconds) + Double(components.attoseconds) / 1e18
    }

    private func announceIfNeeded(_ entry: LGToastEntry) {
        guard announcesAccessibility else { return }
        let urgency: LGToastAnnouncer.Urgency = (entry.tone == .danger || entry.tone == .warning) ? .assertive : .polite
        let spoken: String = if let message = entry.message, !message.isEmpty {
            "\(entry.title). \(message)"
        } else {
            entry.title
        }
        LGToastAnnouncer.announce(spoken, urgency: urgency)
    }
}

// MARK: - Glass Toast Card & Stack Views

private struct LGToastCard: View {
    let entry: LGToastEntry
    let placement: LGToastPlacement
    let onHoverChange: (Bool) -> Void
    let onDismiss: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isPointerHovering = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let tint = theme.statusColor(for: entry.tone)

        HStack(alignment: .center, spacing: LG.Space.sm) {
            Image(systemName: entry.resolvedSystemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(Circle().fill(tint.opacity(scheme == .dark ? 0.22 : 0.14)))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(entry.title)
                        .font(.system(size: config.scaledFont(13), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    if entry.repeatCount > 1 {
                        Text("×\(entry.repeatCount)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(tint)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(tint.opacity(scheme == .dark ? 0.26 : 0.16)))
                            .contentTransition(.numericText())
                            .accessibilityLabel(
                                LGStrings.formatted(
                                    "lg.pattern.toast.repeatCount",
                                    defaultValue: "重复 %d 次",
                                    entry.repeatCount
                                )
                            )
                    }
                }

                if let message = entry.message, !message.isEmpty {
                    Text(message)
                        .font(.system(size: config.scaledFont(11.5), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 4)

            if let actionTitle = entry.actionTitle, let action = entry.action {
                LGPillButton(actionTitle, tone: .accent) {
                    action()
                    onDismiss()
                }
            }

            LGIconButton(
                systemImage: "xmark",
                label: LGStrings.text("lg.pattern.toast.dismiss", defaultValue: "关闭通知"),
                tooltip: "",
                size: 22,
                action: onDismiss
            )
        }
        .padding(.leading, LG.Space.md)
        .padding(.trailing, LG.Space.sm)
        .padding(.vertical, LG.Space.sm)
        .frame(minWidth: 240, maxWidth: 380)
        .lgGlass(.regular, cornerRadius: 18)
        .overlay(alignment: .leading) {
            Capsule()
                .fill(tint.opacity(0.85))
                .frame(width: 3, height: 24)
                .padding(.leading, 4)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.12), radius: 16, y: 6)
        .contentShape(RoundedRectangle(cornerRadius: config.scaledRadius(18), style: .continuous))
        .offset(x: dragOffset.width, y: dragOffset.height)
        .opacity(max(0.2, 1.0 - Double(abs(dragOffset.width) + abs(dragOffset.height)) / 240.0))
        .onHover { hovering in
            isPointerHovering = hovering
            onHoverChange(hovering)
        }
        .gesture(
            DragGesture(minimumDistance: 6, coordinateSpace: .global)
                .onChanged { value in
                    onHoverChange(true)
                    let dy = value.translation.height
                    let constrainedY: CGFloat = switch placement.edge {
                    case .top: dy < 0 ? dy : LGPhysics.rubberband(overshoot: dy, dimension: 80, constant: 0.25)
                    case .bottom: dy > 0 ? dy : LGPhysics.rubberband(overshoot: dy, dimension: 80, constant: 0.25)
                    default: dy
                    }
                    dragOffset = CGSize(width: value.translation.width, height: constrainedY)
                }
                .onEnded { value in
                    let projectedX = value.translation.width + LGPhysics.projectMomentum(velocity: value.velocity.width, decelerationRate: 0.99)
                    let projectedY = value.translation.height + LGPhysics.projectMomentum(velocity: value.velocity.height, decelerationRate: 0.99)

                    let dismissHorizontal = abs(projectedX) >= 120
                    let dismissVertical = (placement.edge == .top && projectedY <= -56)
                        || (placement.edge == .bottom && projectedY >= 56)

                    if dismissHorizontal || dismissVertical {
                        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
                            onDismiss()
                        }
                    } else {
                        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.gestureSpring) {
                            dragOffset = .zero
                        }
                        if !isPointerHovering {
                            onHoverChange(false)
                        }
                    }
                }
        )
        .accessibilityElement(children: .contain)
    }
}

/// Renders the active `LGToastCenter` stack inside a batched `LGGlassEffectContainer`.
public struct LGToastStack: View {
    public let center: LGToastCenter
    public var placement: LGToastPlacement

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(center: LGToastCenter, placement: LGToastPlacement = .topCenter) {
        self.center = center
        self.placement = placement
    }

    private var orderedEntries: [LGToastEntry] {
        placement.edge == .top ? center.visible : center.visible.reversed()
    }

    public var body: some View {
        LGGlassEffectContainer(spacing: LG.Space.sm) {
            VStack(alignment: placement.horizontalAlignment, spacing: LG.Space.sm) {
                ForEach(orderedEntries) { entry in
                    LGToastCard(
                        entry: entry,
                        placement: placement,
                        onHoverChange: { hovering in
                            if hovering {
                                center.pauseTimer(id: entry.id)
                            } else {
                                center.resumeTimer(id: entry.id)
                            }
                        },
                        onDismiss: {
                            center.dismiss(id: entry.id)
                        }
                    )
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .move(edge: placement.edge).combined(with: .opacity)
                    )
                }
            }
            .animation(reduceMotion ? LGMotion.reducedFade() : LGMotion.drawer, value: center.visible)
        }
        .padding(.horizontal, LG.Space.lg)
        .padding(placement.edge == .top ? .top : .bottom, LG.Space.lg)
        .zIndex(LGLayer.toast)
    }
}

private struct LGToastOverlayModifier: ViewModifier {
    let center: LGToastCenter
    let placement: LGToastPlacement

    func body(content: Content) -> some View {
        content.overlay(alignment: placement.alignment) {
            if !center.visible.isEmpty {
                LGToastStack(center: center, placement: placement)
            }
        }
    }
}

public extension View {
    /// Mounts an `LGToastStack` overlay at `LGLayer.toast` using one of 6 viewport placements.
    func lgToastOverlay(
        _ center: LGToastCenter,
        placement: LGToastPlacement = .topCenter
    ) -> some View {
        modifier(LGToastOverlayModifier(center: center, placement: placement))
    }
}
