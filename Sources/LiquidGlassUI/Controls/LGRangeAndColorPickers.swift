import LiquidGlassCore
import SwiftUI

/// Dual-thumb frosted glass range slider (`lower...upper`).
///
/// A single drag gesture covers the whole track: the nearest thumb is picked on touch-down and then
/// follows the pointer, so thumbs never jump. Both bindings are clamped to `bounds` and kept at least
/// `minSpan` apart.
public struct LGRangeSlider: View {
    @Binding public var lowerValue: Double
    @Binding public var upperValue: Double
    public let bounds: ClosedRange<Double>
    public var step: Double
    public var minSpan: Double
    public var showsValueBubble: Bool
    public var tint: Color?
    public var trackHeight: CGFloat?
    public var knobSize: CGFloat?
    public var height: CGFloat?

    @State private var activeThumb: Thumb?
    @State private var isHovered = false
    @State private var dragAxisLocked: Bool? = nil
    @State private var lastDragEndedAt: ContinuousClock.Instant? = nil
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    enum Thumb {
        case lower, upper
    }

    public init(
        lowerValue: Binding<Double>,
        upperValue: Binding<Double>,
        in bounds: ClosedRange<Double> = 0...100,
        step: Double = 1,
        minSpan: Double = 0,
        showsValueBubble: Bool = true,
        tint: Color? = nil,
        trackHeight: CGFloat? = nil,
        knobSize: CGFloat? = nil,
        height: CGFloat? = nil
    ) {
        _lowerValue = lowerValue
        _upperValue = upperValue
        self.bounds = bounds
        self.step = step
        self.minSpan = max(0, min(minSpan, bounds.upperBound - bounds.lowerBound))
        self.showsValueBubble = showsValueBubble
        self.tint = tint
        self.trackHeight = trackHeight
        self.knobSize = knobSize
        self.height = height
    }

    /// Pure helper: clamps a proposed value for `thumb` so bounds and `minSpan` are respected.
    static func clamped(
        _ proposed: Double,
        thumb: Thumb,
        lower: Double,
        upper: Double,
        bounds: ClosedRange<Double>,
        minSpan: Double
    ) -> Double {
        let safeLower = lower.isFinite ? min(max(lower, bounds.lowerBound), bounds.upperBound) : bounds.lowerBound
        let safeUpper = upper.isFinite ? min(max(upper, bounds.lowerBound), bounds.upperBound) : bounds.upperBound
        let safeSpan = minSpan.isFinite ? max(0, minSpan) : 0
        guard proposed.isFinite else {
            return thumb == .lower ? safeLower : safeUpper
        }
        switch thumb {
        case .lower:
            let maxAllowed = max(bounds.lowerBound, min(bounds.upperBound, safeUpper - safeSpan))
            return min(max(proposed, bounds.lowerBound), maxAllowed)
        case .upper:
            let minAllowed = min(bounds.upperBound, max(bounds.lowerBound, safeLower + safeSpan))
            return max(min(proposed, bounds.upperBound), minAllowed)
        }
    }

    /// Pure helper: picks the thumb nearest to `value`; ties favor the thumb that can still move toward it.
    static func nearestThumb(to value: Double, lower: Double, upper: Double) -> Thumb {
        let dl = abs(value - lower)
        let du = abs(value - upper)
        if dl == du { return value < lower ? .lower : .upper }
        return dl < du ? .lower : .upper
    }

    private func fraction(_ value: Double) -> CGFloat {
        let span = max(0.0001, bounds.upperBound - bounds.lowerBound)
        let safe = value.isFinite ? value : bounds.lowerBound
        return CGFloat((min(max(safe, bounds.lowerBound), bounds.upperBound) - bounds.lowerBound) / span)
    }

    private func bubbleText(_ value: Double) -> String {
        let safe = value.isFinite ? value : bounds.lowerBound
        return step >= 1 ? "\(Int(safe.rounded()))" : String(format: "%.2f", safe)
    }

    public var body: some View {
        let isDark = theme.isDark
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let resolvedTint = tint ?? overrides.tint
        let accentColor = resolvedTint ?? theme.accent
        let resolvedTrackHeight = trackHeight.flatMap { $0.isFinite ? max(2, $0) : nil } ?? 5
        let resolvedKnobSize = knobSize.flatMap { $0.isFinite ? max(8, $0) : nil } ?? 16
        let minRowHeight = max(24, ceil(resolvedKnobSize * 1.16) + 2)
        let resolvedHeight = max(minRowHeight, overrides.resolvedControlHeight(explicit: height, fallback: minRowHeight))
        let animatesHover = !reduceMotion && overrides.resolvedAnimationScale() > 0
        GeometryReader { geo in
            let usable = max(1, geo.size.width - resolvedKnobSize)
            let safeLower = lowerValue.isFinite ? min(max(lowerValue, bounds.lowerBound), bounds.upperBound) : bounds.lowerBound
            let safeUpper = upperValue.isFinite ? min(max(upperValue, bounds.lowerBound), bounds.upperBound) : bounds.upperBound
            let lowX = usable * fraction(safeLower)
            let highX = usable * fraction(safeUpper)
            let barStartX = min(lowX, highX)
            let barWidth = abs(highX - lowX)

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

                    // Pure jewel-clear aurora gradient segment + whisper-soft top hairline + diffused glow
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
                        .frame(width: max(resolvedTrackHeight, barWidth), height: resolvedTrackHeight)
                        .shadow(color: accentColor.opacity(0.42 * config.shadowIntensity), radius: 7, y: 2)
                        .offset(x: barStartX + resolvedKnobSize / 2)
                } else {
                    // Flat neutral solid matte rail + single-color fill (zero gradient, zero rim, zero glow)
                    Capsule()
                        .fill(Color.primary.opacity(isDark ? 0.16 : 0.11))
                        .frame(height: resolvedTrackHeight)

                    Capsule()
                        .fill(accentColor)
                        .frame(width: max(resolvedTrackHeight, barWidth), height: resolvedTrackHeight)
                        .offset(x: barStartX + resolvedKnobSize / 2)
                }

                thumbView(active: activeThumb == .lower, value: safeLower, isDark: isDark, usesGlass: usesGlass, knobSize: resolvedKnobSize, accent: accentColor)
                    .offset(x: lowX)
                    .zIndex(activeThumb == .lower ? 2 : 1)

                thumbView(active: activeThumb == .upper, value: safeUpper, isDark: isDark, usesGlass: usesGlass, knobSize: resolvedKnobSize, accent: accentColor)
                    .offset(x: highX)
                    .zIndex(activeThumb == .upper ? 2 : 1)
            }
            .frame(height: resolvedHeight)
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { tap in
                        guard isEnabled, activeThumb == nil else { return }
                        if let ended = lastDragEndedAt, ended.duration(to: .now) < .milliseconds(80) {
                            return
                        }
                        let target = LGGlassSlider.snappedValue(
                            x: tap.location.x,
                            knobSize: resolvedKnobSize,
                            usableWidth: usable,
                            range: bounds,
                            step: step
                        )
                        let thumb = Self.nearestThumb(to: target, lower: safeLower, upper: safeUpper)
                        let next = Self.clamped(target, thumb: thumb, lower: safeLower, upper: safeUpper, bounds: bounds, minSpan: minSpan)
                        let anim: Animation? = (!reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0)
                            ? config.motion.animation
                            : nil
                        withAnimation(anim) {
                            switch thumb {
                            case .lower where abs(next - lowerValue) > 1e-9: lowerValue = next
                            case .upper where abs(next - upperValue) > 1e-9: upperValue = next
                            default: break
                            }
                        }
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
                            let startTarget = LGGlassSlider.snappedValue(
                                x: drag.startLocation.x,
                                knobSize: resolvedKnobSize,
                                usableWidth: usable,
                                range: bounds,
                                step: step
                            )
                            activeThumb = Self.nearestThumb(to: startTarget, lower: safeLower, upper: safeUpper)
                        }
                        guard dragAxisLocked == true, let thumb = activeThumb else { return }
                        let target = LGGlassSlider.snappedValue(
                            x: drag.location.x,
                            knobSize: resolvedKnobSize,
                            usableWidth: usable,
                            range: bounds,
                            step: step
                        )
                        let next = Self.clamped(target, thumb: thumb, lower: safeLower, upper: safeUpper, bounds: bounds, minSpan: minSpan)
                        switch thumb {
                        case .lower where abs(next - lowerValue) > 1e-9: lowerValue = next
                        case .upper where abs(next - upperValue) > 1e-9: upperValue = next
                        default: break
                        }
                    }
                    .onEnded { _ in
                        if dragAxisLocked == true {
                            lastDragEndedAt = .now
                        }
                        dragAxisLocked = nil
                        activeThumb = nil
                    }
            )
            .onHover { isHovered = $0 }
            .animation(animatesHover ? LG.Motion.hover : nil, value: activeThumb)
        }
        .frame(height: resolvedHeight)
        .opacity(isEnabled ? 1 : 0.45)
        .onDisappear {
            dragAxisLocked = nil
            activeThumb = nil
        }
        .accessibilityElement(children: .ignore)
        .accessibilityChildren {
            HStack {
                Slider(value: $lowerValue, in: bounds, step: step > 0 ? step : 0.01)
                    .accessibilityLabel(LGStrings.text("lg.range.lower", defaultValue: "下限"))
                Slider(value: $upperValue, in: bounds, step: step > 0 ? step : 0.01)
                    .accessibilityLabel(LGStrings.text("lg.range.upper", defaultValue: "上限"))
            }
        }
    }

    private func thumbView(active: Bool, value: Double, isDark: Bool, usesGlass: Bool, knobSize: CGFloat, accent: Color) -> some View {
        let bubbleOffset = -(28 + (knobSize > 16 ? ceil((knobSize - 16) * 0.25) : 0))
        return Circle()
            .fill(Color.white)
            .overlay {
                if active {
                    Circle()
                        .strokeBorder(accent.opacity(usesGlass ? 0.45 : 0.70), lineWidth: 1.25)
                } else if !usesGlass {
                    Circle()
                        .strokeBorder(theme.border.opacity(0.45), lineWidth: config.borderWidth(0.5))
                }
            }
            .frame(width: knobSize, height: knobSize)
            .shadow(
                color: Color.black.opacity((active ? 0.20 : 0.16) * config.shadowIntensity),
                radius: active ? 4 : 3,
                y: 1.5
            )
            .scaleEffect(active && !reduceMotion ? 1.14 : 1.0)
        .overlay(alignment: .top) {
            if showsValueBubble && (active || (isHovered && activeThumb == nil)) {
                Text(bubbleText(value))
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .contentTransition(reduceMotion ? .identity : .numericText(value: value))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .fixedSize()
                    .background {
                        rangeBubbleBackground(isDark: isDark, usesGlass: usesGlass)
                    }
                    .offset(y: bubbleOffset)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func rangeBubbleBackground(isDark: Bool, usesGlass: Bool) -> some View {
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
}

/// Custom glass color picker panel with curated swatches, RGB/hex input, and alpha slider.
public struct LGColorPickerPanel: View {
    @Binding public var selection: Color
    public var presets: [String]
    public var tint: Color?
    public var swatchSize: CGFloat?
    public var cornerRadius: CGFloat?

    @State private var hexInput = "#1F4577"
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public static let defaultPresets = [
        "#1F4577", "#5B86C0", "#1F8A80", "#5FC4B4", "#2A5A45", "#6FA07C",
        "#8A5A55", "#C98C86", "#7F4126", "#C26A3C", "#9A2E58", "#D2587A",
        "#8E78B8", "#D8A5B8", "#3176A8", "#38824F", "#A26008", "#B33A42",
    ]

    public init(
        selection: Binding<Color>,
        presets: [String] = Self.defaultPresets,
        tint: Color? = nil,
        swatchSize: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        _selection = selection
        self.presets = presets
        self.tint = tint
        self.swatchSize = swatchSize
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let resolvedSwatch = swatchSize.flatMap { $0.isFinite ? max(14, $0) : nil } ?? config.scaledSpace(24)
        let swatchSpacing = config.scaledSpace(8)
        let previewSize = max(resolvedSwatch, config.scaledSpace(28))
        let resolvedRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: 6, config: config)
        let previewShape = RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
        let resolvedTint = tint ?? overrides.tint

        VStack(alignment: .leading, spacing: LG.Space.md) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(resolvedSwatch), spacing: swatchSpacing), count: 6), spacing: swatchSpacing) {
                ForEach(presets, id: \.self) { hex in
                    let color = LGColor(hex: hex)?.color ?? .accentColor
                    let isSelected = LGColor(color: selection)?.hex.uppercased() == hex.uppercased()
                    Button {
                        selection = color
                        hexInput = hex
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: resolvedSwatch, height: resolvedSwatch)
                            .overlay {
                                if isSelected {
                                    Circle().strokeBorder(.white, lineWidth: 2)
                                }
                            }
                            .overlay {
                                Circle().strokeBorder(Color.black.opacity(0.14), lineWidth: config.borderWidth(0.6))
                            }
                    }
                    .buttonStyle(.plain)
                    .lgTooltip(hex)
                }
            }

            HStack(spacing: LG.Space.sm) {
                previewShape
                    .fill(selection)
                    .frame(width: previewSize, height: previewSize)
                    .overlay {
                        previewShape
                            .strokeBorder(theme.border, lineWidth: config.borderWidth(0.6))
                    }
                LGInput(
                    placeholder: "#RRGGBB",
                    text: $hexInput,
                    size: .small,
                    isClearable: false,
                    validationTone: hexInput.isEmpty || LGColor(hex: hexInput) != nil ? nil : .danger,
                    onSubmit: {
                        if let parsed = LGColor(hex: hexInput) {
                            selection = parsed.color
                        }
                    }
                )
                ColorPicker("", selection: $selection)
                    .labelsHidden()
            }
        }
        .padding(LG.Space.md)
        .lgOverrides(LGComponentOverrides(tint: resolvedTint))
        .onAppear {
            if let hex = LGColor(color: selection)?.hex { hexInput = hex }
        }
        .onChange(of: selection) { _, next in
            if let hex = LGColor(color: next)?.hex { hexInput = hex }
        }
    }
}

/// Trigger button opening `LGColorPickerPanel` inside a glass popover.
public struct LGColorPicker: View {
    public var label: String?
    @Binding public var selection: Color
    public var presets: [String]
    public var tint: Color?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var swatchSize: CGFloat?

    @State private var isOpen = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        label: String? = nil,
        selection: Binding<Color>,
        presets: [String] = LGColorPickerPanel.defaultPresets,
        tint: Color? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        swatchSize: CGFloat? = nil
    ) {
        self.label = label
        _selection = selection
        self.presets = presets
        self.tint = tint
        self.height = height
        self.cornerRadius = cornerRadius
        self.swatchSize = swatchSize
    }

    public var body: some View {
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: max(26, config.scaledSpace(30)))
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let resolvedTint = tint ?? overrides.tint
        let resolvedSwatch = swatchSize.flatMap { $0.isFinite ? max(12, $0) : nil } ?? 20
        let swatchInset = max(0, (resolvedHeight - resolvedSwatch) / 2)
        let hasRadiusOverride = cornerRadius != nil || overrides.cornerRadius != nil
        let swatchRadius = max(
            0,
            min(
                resolvedSwatch / 2,
                hasRadiusOverride ? (effectiveRadius - swatchInset) : config.scaledRadius(5)
            )
        )
        let swatchShape = RoundedRectangle(cornerRadius: swatchRadius, style: .continuous)

        LGFocusButton(cornerRadius: effectiveRadius, accessibilityText: label ?? LGStrings.text("lg.color.select", defaultValue: "选择颜色"), interaction: .row, liftsOnHover: false, scalesCornerRadius: false) {
            isOpen.toggle()
        } label: { _ in
            HStack(spacing: LG.Space.sm) {
                swatchShape
                    .fill(selection)
                    .frame(width: resolvedSwatch, height: resolvedSwatch)
                    .overlay {
                        swatchShape
                            .strokeBorder(Color.black.opacity(0.15), lineWidth: config.borderWidth(0.6))
                    }
                if let label {
                    Text(label).font(LG.Font.callout)
                } else {
                    Text(LGColor(color: selection)?.hex ?? "#------")
                        .font(LG.Font.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 9)
            .frame(height: resolvedHeight)
            .lgControlSurface(active: isOpen, cornerRadius: LG.Radius.sm, cornerRadiusOverride: cornerRadius, tint: resolvedTint)
        }
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            LGColorPickerPanel(selection: $selection, presets: presets, tint: resolvedTint, swatchSize: swatchSize)
                .lgPopoverBody()
        }
    }
}
