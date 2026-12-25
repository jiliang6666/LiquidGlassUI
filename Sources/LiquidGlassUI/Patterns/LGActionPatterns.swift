import LiquidGlassCore
import SwiftUI

// MARK: - Async Action Button

/// Lifecycle state of an `LGActionButton`.
public enum LGActionButtonState: Equatable, Sendable {
    case idle
    case pending
    case success
    case failure(String?)

    public var isIdle: Bool { self == .idle }
    public var isPending: Bool { self == .pending }
    public var isSuccess: Bool { self == .success }
    public var isFailure: Bool {
        if case .failure = self { return true }
        return false
    }
}

/// Async action button with built-in double-tap guard, optional minimum pending duration,
/// smooth symbol/text transitions, and automatic state reset.
public struct LGActionButton: View {
    public let title: String
    public var systemImage: String?
    public var pendingTitle: String
    public var successTitle: String
    public var failureTitle: String
    public var minimumPendingDuration: Duration?
    public var successResetDelay: Duration?
    public var failureResetDelay: Duration?
    public var tint: Color?
    public var controlSize: LGControlSize
    public var glassVariant: LGGlassVariant?
    public let action: @MainActor () async throws -> Void

    @State private var state: LGActionButtonState = .idle
    @State private var actionTask: Task<Void, Never>?
    @State private var resetTask: Task<Void, Never>?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        systemImage: String? = "arrow.right",
        pendingTitle: String? = nil,
        successTitle: String? = nil,
        failureTitle: String? = nil,
        minimumPendingDuration: Duration? = nil,
        successResetDelay: Duration? = .seconds(1.8),
        failureResetDelay: Duration? = .seconds(2.4),
        tint: Color? = nil,
        controlSize: LGControlSize = .regular,
        glassVariant: LGGlassVariant? = nil,
        action: @escaping @MainActor () async throws -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.pendingTitle = pendingTitle ?? LGStrings.text("lg.pattern.action.pending", defaultValue: "处理中…")
        self.successTitle = successTitle ?? LGStrings.text("lg.pattern.action.success", defaultValue: "已完成")
        self.failureTitle = failureTitle ?? LGStrings.text("lg.pattern.action.failure", defaultValue: "操作失败")
        self.minimumPendingDuration = minimumPendingDuration
        self.successResetDelay = successResetDelay
        self.failureResetDelay = failureResetDelay
        self.tint = tint
        self.controlSize = controlSize
        self.glassVariant = glassVariant
        self.action = action
    }

    public init(
        _ title: String,
        systemImage: String? = "arrow.right",
        pendingTitle: String? = nil,
        successTitle: String? = nil,
        minimumPendingDuration: Duration? = nil,
        successResetDelay: Duration? = .seconds(1.8),
        tint: Color? = nil,
        controlSize: LGControlSize = .regular,
        glassVariant: LGGlassVariant? = nil,
        action: @escaping @MainActor () async -> Void
    ) {
        self.init(
            title,
            systemImage: systemImage,
            pendingTitle: pendingTitle,
            successTitle: successTitle,
            failureTitle: nil,
            minimumPendingDuration: minimumPendingDuration,
            successResetDelay: successResetDelay,
            failureResetDelay: .seconds(2.4),
            tint: tint,
            controlSize: controlSize,
            glassVariant: glassVariant,
            action: { await action() }
        )
    }

    private var effectiveControlSize: LGControlSize {
        controlSize == .regular ? overrides.resolvedControlSize(fallback: .regular) : controlSize
    }

    private var activeTint: Color {
        switch state {
        case .idle, .pending:
            overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        case .success:
            theme.success
        case .failure:
            theme.danger
        }
    }

    private var currentTitle: String {
        switch state {
        case .idle:
            title
        case .pending:
            pendingTitle
        case .success:
            successTitle
        case .failure(let message):
            (message?.isEmpty == false) ? message! : failureTitle
        }
    }

    private var height: CGFloat {
        let base = glassVariant != nil ? effectiveControlSize.glassButtonHeight : effectiveControlSize.buttonHeight
        return overrides.resolvedControlHeight(fallback: base)
    }

    private var horizontalPadding: CGFloat {
        switch effectiveControlSize {
        case .small: config.scaledSpace(12)
        case .regular: config.scaledSpace(16)
        case .large: config.scaledSpace(20)
        }
    }

    private var resolvedVariant: LGGlassVariant {
        if let glassVariant {
            switch state {
            case .success:
                return .tinted(theme.success, intensity: 0.24)
            case .failure:
                return .tinted(theme.danger, intensity: 0.24)
            default:
                return glassVariant
            }
        }
        return .tinted(activeTint, intensity: scheme == .dark ? 0.28 : 0.20)
    }

    public var body: some View {
        let canTrigger = isEnabled && !state.isPending
        let resolvedRadius = overrides.resolvedCornerRadius(base: height / 2, config: config)

        LGFocusButton(
            cornerRadius: resolvedRadius,
            isEnabled: canTrigger,
            accessibilityText: currentTitle,
            liftsOnHover: false,
            tint: activeTint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: trigger
        ) { _ in
            HStack(spacing: LG.Space.xs) {
                leadingIndicator
                Text(currentTitle)
                    .font(.system(size: config.scaledFont(effectiveControlSize.fontSize), weight: .semibold, design: config.fontDesign))
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, horizontalPadding)
            .frame(height: height)
            .lgGlass(resolvedVariant, cornerRadius: height / 2, interactive: canTrigger)
            .contentShape(RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous))
        }
        .accessibilityValue(accessibilityStateText)
        .lgAnimation(LGMotion.popover, value: state)
        .onDisappear {
            actionTask?.cancel()
            actionTask = nil
            resetTask?.cancel()
            resetTask = nil
            if !state.isIdle {
                state = .idle
            }
        }
    }

    private var foregroundColor: Color {
        switch state {
        case .success:
            theme.success
        case .failure:
            theme.danger
        case .idle, .pending:
            if case .tinted = resolvedVariant {
                scheme == .dark ? .white : activeTint
            } else {
                .primary
            }
        }
    }

    @ViewBuilder
    private var leadingIndicator: some View {
        let iconSize = max(12, effectiveControlSize.fontSize)
        Group {
            switch state {
            case .idle:
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: iconSize, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                }
            case .pending:
                ProgressView()
                    .controlSize(.small)
                    .tint(foregroundColor)
                    .frame(width: iconSize, height: iconSize)
            case .success:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: iconSize, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
            case .failure:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: iconSize, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .accessibilityHidden(true)
    }

    private var accessibilityStateText: String {
        switch state {
        case .idle:
            ""
        case .pending:
            pendingTitle
        case .success:
            successTitle
        case .failure(let message):
            message ?? failureTitle
        }
    }

    private func trigger() {
        // Strict double-tap guard while an async action is already in flight.
        guard !state.isPending else { return }
        resetTask?.cancel()
        resetTask = nil

        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.popover) {
            state = .pending
        }

        let clock = ContinuousClock()
        let startedAt = clock.now
        let minDuration = minimumPendingDuration

        actionTask = Task { @MainActor in
            do {
                try await action()
                if let minDuration {
                    let elapsed = clock.now - startedAt
                    if elapsed < minDuration {
                        try? await Task.sleep(for: minDuration - elapsed)
                    }
                }
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.springy()) {
                    state = .success
                }
                scheduleReset(after: successResetDelay)
            } catch is CancellationError {
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
                    state = .idle
                }
            } catch {
                if let minDuration {
                    let elapsed = clock.now - startedAt
                    if elapsed < minDuration {
                        try? await Task.sleep(for: minDuration - elapsed)
                    }
                }
                guard !Task.isCancelled else { return }
                let message = error.localizedDescription.isEmpty ? nil : error.localizedDescription
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.popover) {
                    state = .failure(message)
                }
                scheduleReset(after: failureResetDelay)
            }
        }
    }

    private func scheduleReset(after delay: Duration?) {
        guard let delay, delay > .zero else { return }
        resetTask?.cancel()
        resetTask = Task { @MainActor in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
                state = .idle
            }
        }
    }
}

// MARK: - Slide To Confirm Math

/// Deterministic drag and flick physics helpers for `LGSlideToConfirm`.
public enum LGSlideToConfirmMath {
    /// Returns true when a pointer down at `startX` (in stationary track coordinates) lands on the thumb.
    public static func isThumbHit(
        startX: CGFloat,
        thumbInset: CGFloat,
        thumbDiameter: CGFloat,
        tolerance: CGFloat = 12
    ) -> Bool {
        guard startX.isFinite, thumbDiameter > 0 else { return false }
        return startX >= max(0, thumbInset - tolerance) && startX <= thumbInset + thumbDiameter + max(0, tolerance)
    }

    /// Applies soft rubberband resistance when dragging before 0 or past `maxTravel`.
    public static func constrainedOffset(
        translation: CGFloat,
        maxTravel: CGFloat,
        rubberbandConstant: CGFloat = 0.25
    ) -> CGFloat {
        guard maxTravel > 0 else { return 0 }
        if translation < 0 {
            return LGPhysics.rubberband(overshoot: translation, dimension: maxTravel, constant: rubberbandConstant)
        }
        if translation > maxTravel {
            let overshoot = translation - maxTravel
            return maxTravel + LGPhysics.rubberband(overshoot: overshoot, dimension: maxTravel, constant: rubberbandConstant)
        }
        return translation
    }

    /// Evaluates whether releasing the thumb at `offset` with horizontal `velocity` (pt/s) should complete confirmation.
    public static func shouldComplete(
        offset: CGFloat,
        maxTravel: CGFloat,
        velocity: CGFloat,
        threshold: CGFloat = 0.82
    ) -> Bool {
        guard maxTravel > 0 else { return false }
        let clampedThreshold = min(max(threshold, 0.5), 1.0)
        if offset >= maxTravel * clampedThreshold {
            return true
        }
        let projected = offset + LGPhysics.projectMomentum(velocity: velocity, decelerationRate: 0.99)
        return projected >= maxTravel * 0.95 && offset >= maxTravel * 0.35
    }
}

// MARK: - Slide To Confirm Control

/// Tactile slide-to-confirm glass track for deliberate or destructive actions.
///
/// Uses rubber-band resistance at track boundaries, momentum projection for crisp flick completion,
/// spring snap-back on incomplete drags, and a VoiceOver activation action so assistive users never
/// have to perform a manual drag.
public struct LGSlideToConfirm: View {
    public enum Phase: Equatable, Sendable {
        case idle
        case dragging
        case confirming
        case confirmed
    }

    public let title: String
    public var pendingTitle: String
    public var confirmedTitle: String
    public var systemImage: String
    public var tint: Color?
    public var controlSize: LGControlSize
    public var resetsAfter: Duration?
    public let onConfirm: @MainActor () async throws -> Void

    @State private var phase: Phase = .idle
    @State private var dragOffset: CGFloat = 0
    @State private var dragRejected = false
    @State private var confirmTask: Task<Void, Never>?
    @State private var resetTask: Task<Void, Never>?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var isEnabled

    public init(
        title: String? = nil,
        pendingTitle: String? = nil,
        confirmedTitle: String? = nil,
        systemImage: String = "chevron.right.2",
        tint: Color? = nil,
        controlSize: LGControlSize = .regular,
        resetsAfter: Duration? = nil,
        onConfirm: @escaping @MainActor () async throws -> Void
    ) {
        self.title = title ?? LGStrings.text("lg.pattern.slide.title", defaultValue: "滑动以确认")
        self.pendingTitle = pendingTitle ?? LGStrings.text("lg.pattern.slide.pending", defaultValue: "正在确认…")
        self.confirmedTitle = confirmedTitle ?? LGStrings.text("lg.pattern.slide.confirmed", defaultValue: "已确认")
        self.systemImage = systemImage
        self.tint = tint
        self.controlSize = controlSize
        self.resetsAfter = resetsAfter
        self.onConfirm = onConfirm
    }

    public init(
        title: String? = nil,
        pendingTitle: String? = nil,
        confirmedTitle: String? = nil,
        systemImage: String = "chevron.right.2",
        tint: Color? = nil,
        controlSize: LGControlSize = .regular,
        resetsAfter: Duration? = nil,
        onConfirm: @escaping @MainActor () async -> Void
    ) {
        self.title = title ?? LGStrings.text("lg.pattern.slide.title", defaultValue: "滑动以确认")
        self.pendingTitle = pendingTitle ?? LGStrings.text("lg.pattern.slide.pending", defaultValue: "正在确认…")
        self.confirmedTitle = confirmedTitle ?? LGStrings.text("lg.pattern.slide.confirmed", defaultValue: "已确认")
        self.systemImage = systemImage
        self.tint = tint
        self.controlSize = controlSize
        self.resetsAfter = resetsAfter
        self.onConfirm = { await onConfirm() }
    }

    private var effectiveControlSize: LGControlSize {
        controlSize == .regular ? overrides.resolvedControlSize(fallback: .regular) : controlSize
    }

    private var trackHeight: CGFloat {
        let base: CGFloat = switch effectiveControlSize {
        case .small: 40
        case .regular: 48
        case .large: 56
        }
        return overrides.resolvedControlHeight(fallback: base)
    }

    private var thumbInset: CGFloat { 4 }

    private var thumbDiameter: CGFloat {
        max(16, trackHeight - thumbInset * 2)
    }

    private var resolvedTint: Color {
        if phase == .confirmed {
            return theme.success
        }
        return overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var labelText: String {
        switch phase {
        case .idle, .dragging: title
        case .confirming: pendingTitle
        case .confirmed: confirmedTitle
        }
    }

    public var body: some View {
        GeometryReader { proxy in
            let maxTravel = max(1, proxy.size.width - thumbDiameter - thumbInset * 2)
            let clampedProgress = min(max(dragOffset / maxTravel, 0), 1)
            let effectiveOffset: CGFloat = switch phase {
            case .idle: 0
            case .dragging: dragOffset
            case .confirming, .confirmed: maxTravel
            }

            let trackRadius = overrides.resolvedCornerRadius(base: trackHeight / 2, config: config)
            let trackShape = RoundedRectangle(cornerRadius: trackRadius, style: .continuous)

            ZStack(alignment: .leading) {
                // Progress fill wash inside the glass track
                trackShape
                    .fill(resolvedTint.opacity(phase == .confirmed ? 0.24 : 0.14 + 0.14 * Double(clampedProgress)))
                    .frame(width: min(proxy.size.width, max(trackHeight, effectiveOffset + thumbDiameter + thumbInset * 2)))
                    .allowsHitTesting(false)

                // Center track prompt
                HStack {
                    Spacer(minLength: thumbDiameter + 8)
                    Text(labelText)
                        .font(.system(size: config.scaledFont(effectiveControlSize.fontSize), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(phase == .confirmed ? theme.success : .primary)
                        .opacity(phase == .dragging ? max(0.25, 1.0 - Double(clampedProgress) * 0.9) : 1.0)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                    Spacer(minLength: 16)
                }
                .allowsHitTesting(false)

                // Specular glass thumb (visual only; drag tracking lives on the stationary track
                // so offsetting the thumb never shifts the gesture coordinate space or loses hits).
                thumbView
                    .frame(width: thumbDiameter, height: thumbDiameter)
                    .offset(x: thumbInset + effectiveOffset)
                    .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lgGlass(.regular, cornerRadius: trackHeight / 2)
            .contentShape(trackShape)
            .simultaneousGesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .local)
                    .onChanged { value in
                        guard isEnabled, !dragRejected else { return }
                        if phase == .idle {
                            let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                            let hitsThumb = LGSlideToConfirmMath.isThumbHit(
                                startX: value.startLocation.x,
                                thumbInset: thumbInset,
                                thumbDiameter: thumbDiameter
                            )
                            guard isHorizontal && hitsThumb else {
                                dragRejected = true
                                return
                            }
                            phase = .dragging
                        }
                        guard phase == .dragging else { return }
                        dragOffset = LGSlideToConfirmMath.constrainedOffset(
                            translation: value.translation.width,
                            maxTravel: maxTravel
                        )
                    }
                    .onEnded { value in
                        dragRejected = false
                        guard isEnabled, phase == .dragging else { return }
                        let velocity = value.velocity.width
                        if LGSlideToConfirmMath.shouldComplete(
                            offset: dragOffset,
                            maxTravel: maxTravel,
                            velocity: velocity
                        ) {
                            commitConfirmation(maxTravel: maxTravel)
                        } else {
                            withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.gestureSpring) {
                                dragOffset = 0
                                phase = .idle
                            }
                        }
                    }
            )
            .opacity(isEnabled ? 1 : 0.5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(labelText)
            .accessibilityHint(
                LGStrings.text(
                    "lg.pattern.slide.accessibilityHint",
                    defaultValue: "双击以直接确认操作，无需拖动"
                )
            )
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                guard isEnabled, phase == .idle else { return }
                commitConfirmation(maxTravel: maxTravel)
            }
        }
        .frame(height: trackHeight)
        .onDisappear {
            dragRejected = false
            confirmTask?.cancel()
            confirmTask = nil
            resetTask?.cancel()
            resetTask = nil
            if phase == .dragging || phase == .confirming || (phase == .confirmed && resetsAfter != nil) {
                dragOffset = 0
                phase = .idle
            }
        }
    }

    private var thumbView: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: scheme == .dark
                            ? [resolvedTint.opacity(0.95), resolvedTint.opacity(0.75)]
                            : [Color.white, resolvedTint.opacity(0.18)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.85), resolvedTint.opacity(0.35)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                }
                .shadow(color: resolvedTint.opacity(0.28), radius: 6, y: 2)

            Group {
                switch phase {
                case .idle, .dragging:
                    Image(systemName: systemImage)
                        .font(.system(size: thumbDiameter * 0.38, weight: .semibold))
                        .foregroundStyle(scheme == .dark ? .white : resolvedTint)
                case .confirming:
                    ProgressView()
                        .controlSize(.small)
                        .tint(scheme == .dark ? .white : resolvedTint)
                case .confirmed:
                    Image(systemName: "checkmark")
                        .font(.system(size: thumbDiameter * 0.40, weight: .bold))
                        .foregroundStyle(scheme == .dark ? .white : theme.success)
                }
            }
            .contentTransition(.symbolEffect(.replace))
        }
    }

    private func commitConfirmation(maxTravel: CGFloat) {
        resetTask?.cancel()
        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.criticalSpring) {
            dragOffset = maxTravel
            phase = .confirming
        }

        confirmTask = Task { @MainActor in
            do {
                try await onConfirm()
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.springy()) {
                    phase = .confirmed
                }
                if let resetsAfter, resetsAfter > .zero {
                    resetTask = Task { @MainActor in
                        try? await Task.sleep(for: resetsAfter)
                        guard !Task.isCancelled else { return }
                        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.criticalSpring) {
                            dragOffset = 0
                            phase = .idle
                        }
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.gestureSpring) {
                    dragOffset = 0
                    phase = .idle
                }
            }
        }
    }
}
