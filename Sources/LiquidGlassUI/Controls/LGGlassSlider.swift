import LiquidGlassCore
import SwiftUI

/// Luminous custom glass slider with gradient active track, glass knob, and a floating value bubble.
///
/// While dragging, the fill follows the pointer 1:1 (no animation lag); taps on the track animate
/// smoothly to the target. The bubble shows the live value with a numeric text transition.
public struct LGGlassSlider: View {
    @Binding public var value: Double
    public let range: ClosedRange<Double>
    public var step: Double
    /// Shows a floating value bubble above the knob while dragging or hovering.
    public var showsValueBubble: Bool
    /// Custom value formatting for the bubble; defaults to integers for whole steps, otherwise 2 decimals.
    public var valueFormatter: ((Double) -> String)?
    /// Filled-track accent; defaults to the theme accent gradient.
    public var tint: Color?
    /// Optional SF Symbols shown at the start / end of the track.
    public var startIcon: String?
    public var endIcon: String?
    /// Custom track thickness; defaults to `5`.
    public var trackHeight: CGFloat?
    /// Custom knob diameter; defaults to `16`.
    public var knobSize: CGFloat?
    /// Custom interactive row height; expands automatically to avoid clipping `knobSize`.
    public var height: CGFloat?
    public var onEditingChanged: (Bool) -> Void

    @State private var isHovered = false
    @State private var isDragging = false
    @State private var isEditing = false
    @State private var dragAxisLocked: Bool? = nil
    @State private var lastDragEndedAt: ContinuousClock.Instant? = nil
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        value: Binding<Double>,
        range: ClosedRange<Double> = 0...1,
        step: Double = 0.01,
        showsValueBubble: Bool = false,
        valueFormatter: ((Double) -> String)? = nil,
        tint: Color? = nil,
        startIcon: String? = nil,
        endIcon: String? = nil,
        trackHeight: CGFloat? = nil,
        knobSize: CGFloat? = nil,
        height: CGFloat? = nil,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        _value = value
        self.range = range
        self.step = step
        self.showsValueBubble = showsValueBubble
        self.valueFormatter = valueFormatter
        self.tint = tint
        self.startIcon = startIcon
        self.endIcon = endIcon
        self.trackHeight = trackHeight
        self.knobSize = knobSize
        self.height = height
        self.onEditingChanged = onEditingChanged
    }

    private var fraction: CGFloat {
        let span = max(0.0001, range.upperBound - range.lowerBound)
        let safeValue = value.isFinite ? value : range.lowerBound
        let clamped = min(max(safeValue, range.lowerBound), range.upperBound)
        return CGFloat((clamped - range.lowerBound) / span)
    }

    private var animatesValue: Bool { !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0 && !isDragging }

    private func formatted(_ v: Double) -> String {
        let safe = v.isFinite ? v : range.lowerBound
        if let valueFormatter { return valueFormatter(safe) }
        if step >= 1 || (step == 0 && range.upperBound - range.lowerBound >= 10) {
            return "\(Int(safe.rounded()))"
        }
        return String(format: "%.2f", safe)
    }

    /// Maps a pointer x position to a snapped, clamped value.
    static func snappedValue(x: CGFloat, knobSize: CGFloat, usableWidth: CGFloat, range: ClosedRange<Double>, step: Double) -> Double {
        guard x.isFinite, usableWidth.isFinite, range.lowerBound.isFinite, range.upperBound.isFinite else {
            return range.lowerBound.isFinite ? range.lowerBound : 0
        }
        let rawFraction = min(max((x - knobSize / 2) / max(1, usableWidth), 0), 1)
        let rawValue = range.lowerBound + Double(rawFraction) * (range.upperBound - range.lowerBound)
        let snapped = (step.isFinite && step > 0)
            ? range.lowerBound + ((rawValue - range.lowerBound) / step).rounded() * step
            : rawValue
        guard snapped.isFinite else { return range.lowerBound }
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    public var body: some View {
        HStack(spacing: LG.Space.sm) {
            if let startIcon {
                Image(systemName: startIcon)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            track
            if let endIcon {
                Image(systemName: endIcon)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
    }

    private var track: some View {
        let isDark = theme.isDark
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let resolvedTint = tint ?? overrides.tint
        let accentColor = resolvedTint ?? theme.accent
        let resolvedTrackHeight = trackHeight.flatMap { $0.isFinite ? max(2, $0) : nil } ?? 5
        let resolvedKnobSize = knobSize.flatMap { $0.isFinite ? max(8, $0) : nil } ?? 16
        let minRowHeight = max(22, ceil(resolvedKnobSize * 1.16) + 2)
        let resolvedHeight = max(minRowHeight, overrides.resolvedControlHeight(explicit: height, fallback: minRowHeight))
        let bubbleOffset = -(28 + (resolvedKnobSize > 16 ? ceil((resolvedKnobSize - 16) * 0.25) : 0))
        let animatesHover = !reduceMotion && overrides.resolvedAnimationScale() > 0
        return GeometryReader { geo in
            let usableWidth = max(1, geo.size.width - resolvedKnobSize)
            let fillWidth = resolvedKnobSize / 2 + usableWidth * fraction
            let engaged = (isHovered || isDragging || isEditing) && isEnabled

            ZStack(alignment: .leading) {
                if usesGlass {
                    // Clean, quiet frosted capsule rail
                    Capsule()
                        .fill(isDark ? Color.white.opacity(0.11) : Color.primary.opacity(0.075))
                        .overlay {
                            Capsule()
                                .strokeBorder(
                                    Color.white.opacity(isDark ? 0.14 : 0.48),
                                    lineWidth: config.borderWidth(0.5)
                                )
                                .allowsHitTesting(false)
                        }
                        .frame(height: resolvedTrackHeight)

                    // Pure jewel-clear aurora gradient fill + whisper-soft top hairline + diffused glow
                    let fillStyle: AnyShapeStyle = resolvedTint.map { c in
                        AnyShapeStyle(LinearGradient(colors: [c.opacity(0.80), c], startPoint: .leading, endPoint: .trailing))
                    } ?? AnyShapeStyle(LinearGradient(colors: [theme.accentSecondary, theme.accent], startPoint: .leading, endPoint: .trailing))

                    Capsule()
                        .fill(fillStyle)
                        .overlay {
                            Capsule()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [.white.opacity(isDark ? 0.28 : 0.45), .clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 0.5
                                )
                                .allowsHitTesting(false)
                        }
                        .frame(width: max(resolvedTrackHeight, fillWidth), height: resolvedTrackHeight)
                        .shadow(color: accentColor.opacity(0.42 * config.shadowIntensity), radius: 7, y: 2)
                } else {
                    // Flat neutral solid matte rail + single-color fill (zero gradient, zero rim, zero glow)
                    Capsule()
                        .fill(Color.primary.opacity(isDark ? 0.16 : 0.11))
                        .frame(height: resolvedTrackHeight)

                    Capsule()
                        .fill(accentColor)
                        .frame(width: max(resolvedTrackHeight, fillWidth), height: resolvedTrackHeight)
                }

                Circle()
                    .fill(Color.white)
                    .overlay {
                        if isDragging {
                            Circle()
                                .strokeBorder(accentColor.opacity(usesGlass ? 0.45 : 0.70), lineWidth: 1.25)
                        } else if !usesGlass {
                            Circle()
                                .strokeBorder(theme.border.opacity(0.45), lineWidth: config.borderWidth(0.5))
                        }
                    }
                    .frame(width: resolvedKnobSize, height: resolvedKnobSize)
                    .shadow(
                        color: Color.black.opacity((engaged ? 0.20 : 0.16) * config.shadowIntensity),
                        radius: engaged ? 4 : 3,
                        y: 1.5
                    )
                    .scaleEffect(isDragging && !reduceMotion ? 1.14 : (engaged && !reduceMotion ? 1.06 : 1.0))
                .overlay(alignment: .top) {
                    if showsValueBubble && engaged {
                        Text(formatted(value))
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.primary)
                            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .fixedSize()
                            .background {
                                if usesGlass {
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: isDark
                                                    ? [theme.windowBase.opacity(0.74), theme.windowBase.opacity(0.60)]
                                                    : [Color.white.opacity(0.76), theme.windowBase.opacity(0.62)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .overlay {
                                            Capsule().strokeBorder(
                                                .white.opacity(isDark ? 0.22 : 0.78),
                                                lineWidth: config.borderWidth(0.6)
                                            )
                                        }
                                        .shadow(color: .black.opacity(isDark ? 0.32 : 0.10), radius: 6, y: 2)
                                } else {
                                    Capsule()
                                        .fill(theme.windowBase.opacity(isDark ? 0.82 : 0.94))
                                        .overlay { Capsule().strokeBorder(theme.border.opacity(0.7), lineWidth: config.borderWidth(0.5)) }
                                        .shadow(color: .black.opacity(isDark ? 0.35 : 0.12), radius: 6, y: 2)
                                }
                            }
                            .offset(y: bubbleOffset)
                            .allowsHitTesting(false)
                            .transition(.opacity.combined(with: .offset(y: 4)))
                    }
                }
                .offset(x: usableWidth * fraction)
            }
            .frame(height: resolvedHeight)
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { tap in
                        guard isEnabled, !isDragging, !isEditing else { return }
                        if let ended = lastDragEndedAt, ended.duration(to: .now) < .milliseconds(80) {
                            return
                        }
                        let finalValue = Self.snappedValue(
                            x: tap.location.x,
                            knobSize: resolvedKnobSize,
                            usableWidth: usableWidth,
                            range: range,
                            step: step
                        )
                        onEditingChanged(true)
                        if abs(finalValue - value) > 0.0001 {
                            value = finalValue
                        }
                        onEditingChanged(false)
                    }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 5)
                    .onChanged { drag in
                        guard isEnabled else { return }
                        if dragAxisLocked == nil {
                            let isHorizontal = abs(drag.translation.width) >= abs(drag.translation.height)
                            dragAxisLocked = isHorizontal
                            if !isHorizontal { return }
                        }
                        guard dragAxisLocked == true else { return }
                        if !isEditing {
                            isEditing = true
                            onEditingChanged(true)
                        }
                        if !isDragging {
                            isDragging = true
                        }
                        let finalValue = Self.snappedValue(
                            x: drag.location.x,
                            knobSize: resolvedKnobSize,
                            usableWidth: usableWidth,
                            range: range,
                            step: step
                        )
                        if abs(finalValue - value) > 0.0001 {
                            value = finalValue
                        }
                    }
                    .onEnded { _ in
                        let wasHorizontal = dragAxisLocked == true
                        dragAxisLocked = nil
                        isDragging = false
                        if wasHorizontal {
                            lastDragEndedAt = .now
                        }
                        if isEditing {
                            isEditing = false
                            onEditingChanged(false)
                        }
                    }
            )
            .onHover { isHovered = $0 }
            .animation(animatesValue ? config.motion.animation : nil, value: value)
            .animation(animatesHover ? LG.Motion.hover : nil, value: engaged)
            .animation(animatesHover ? LG.Motion.hover : nil, value: isDragging)
        }
        .frame(height: resolvedHeight)
        .opacity(isEnabled ? 1 : 0.45)
        .onDisappear {
            dragAxisLocked = nil
            isDragging = false
            if isEditing {
                isEditing = false
                onEditingChanged(false)
            }
        }
        .accessibilityRepresentation {
            Slider(value: $value, in: range, step: step > 0 ? step : 0.01)
        }
    }
}

/// Visual style selector for `LGThrottledSlider`.
public enum LGSliderStyle: Sendable {
    case glass
    case system
}

/// Slider that tracks local drags smoothly while coalescing expensive downstream commits (~12/sec).
public struct LGThrottledSlider: View {
    public let value: Double
    public let range: ClosedRange<Double>
    public var step: Double
    public var interval: Duration
    public var style: LGSliderStyle
    public var tint: Color?
    public var trackHeight: CGFloat?
    public var knobSize: CGFloat?
    public var height: CGFloat?
    public let commit: (Double) -> Void

    @State private var local: Double?
    @State private var pending: Task<Void, Never>?
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        value: Double,
        range: ClosedRange<Double>,
        step: Double = 0.01,
        interval: Duration = .milliseconds(80),
        style: LGSliderStyle = .glass,
        tint: Color? = nil,
        trackHeight: CGFloat? = nil,
        knobSize: CGFloat? = nil,
        height: CGFloat? = nil,
        commit: @escaping (Double) -> Void
    ) {
        self.value = value
        self.range = range
        self.step = step
        self.interval = interval
        self.style = style
        self.tint = tint
        self.trackHeight = trackHeight
        self.knobSize = knobSize
        self.height = height
        self.commit = commit
    }

    private var binding: Binding<Double> {
        Binding(
            get: { local ?? value },
            set: { newValue in
                local = newValue
                schedule(newValue)
            }
        )
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint
        Group {
            switch style {
            case .glass:
                LGGlassSlider(
                    value: binding,
                    range: range,
                    step: step,
                    tint: tint,
                    trackHeight: trackHeight,
                    knobSize: knobSize,
                    height: height,
                    onEditingChanged: { editing in
                        if !editing { finish() }
                    }
                )
            case .system:
                let systemHeight = height ?? overrides.controlHeight
                Slider(value: binding, in: range) { editing in
                    if !editing { finish() }
                }
                .tint(resolvedTint)
                .frame(minHeight: systemHeight.flatMap { $0.isFinite ? max(16, $0) : nil })
            }
        }
        .onDisappear {
            finish()
        }
    }

    private func schedule(_ newValue: Double) {
        guard pending == nil else { return }
        pending = Task { @MainActor in
            try? await Task.sleep(for: interval)
            guard !Task.isCancelled else { return }
            pending = nil
            commit(local ?? newValue)
        }
    }

    private func finish() {
        pending?.cancel()
        pending = nil
        if let local { commit(local) }
        local = nil
    }
}
