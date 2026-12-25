import LiquidGlassCore
import SwiftUI

/// Visual status of `LGProgress`.
public enum LGProgressStatus: Sendable {
    case normal
    case success
    case warning
    case exception
}

/// Full-featured progress indicator: line, circle, and dashboard variants with
/// inside/outside percentage text, status colors, and smooth value animation.
public struct LGProgress: View {
    public enum Variant: Sendable {
        /// Horizontal bar. `textInside` draws the percentage inside the bar (needs `strokeWidth` ≥ 16).
        case line(strokeWidth: CGFloat = 8, textInside: Bool = false)
        case circle(size: CGFloat = 112, strokeWidth: CGFloat = 8)
        /// 270° gauge.
        case dashboard(size: CGFloat = 120, strokeWidth: CGFloat = 8)
    }

    public var percentage: Double
    public var variant: Variant
    public var status: LGProgressStatus
    public var showsText: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    /// Custom text instead of the default percentage.
    public var format: ((Double) -> String)?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        percentage: Double,
        variant: Variant = .line(),
        status: LGProgressStatus = .normal,
        showsText: Bool = true,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        format: ((Double) -> String)? = nil
    ) {
        self.percentage = percentage
        self.variant = variant
        self.status = status
        self.showsText = showsText
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.format = format
    }

    /// Percentage clamped to 0...100, treating NaN/∞ as 0.
    static func clamped(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 100) : 0
    }

    private var explicitTint: Color? {
        tint ?? overrides.tint
    }

    private var resolvedColor: Color {
        switch status {
        case .normal: return overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        case .success: return theme.success
        case .warning: return theme.warning
        case .exception: return theme.danger
        }
    }

    private var liquidLeadingColor: Color {
        switch status {
        case .normal:
            return explicitTint?.opacity(0.80) ?? theme.accentSecondary
        case .success, .warning, .exception:
            return resolvedColor.opacity(0.80)
        }
    }

    private var explicitLineRadius: CGFloat? {
        (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
    }

    private var statusSymbol: String? {
        switch status {
        case .normal: nil
        case .success: "checkmark.circle.fill"
        case .warning: "exclamationmark.circle.fill"
        case .exception: "xmark.circle.fill"
        }
    }

    private func label(_ value: Double) -> String {
        format?(value) ?? "\(Int(value.rounded()))%"
    }

    private var animation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return scale == 1 ? config.motion.animation : config.motion.animation.speed(1 / scale)
    }

    public var body: some View {
        let value = Self.clamped(percentage)
        Group {
            switch variant {
            case .line(let stroke, let inside):
                lineBody(value, stroke: stroke, inside: inside)
            case .circle(let size, let stroke):
                ringBody(value, size: size, stroke: stroke, sweep: 1, rotation: -90)
            case .dashboard(let size, let stroke):
                ringBody(value, size: size, stroke: stroke, sweep: 0.75, rotation: 135)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LGStrings.text("lg.progress.label", defaultValue: "进度"))
        .accessibilityValue(label(value))
    }

    private func lineBody(_ value: Double, stroke: CGFloat, inside: Bool) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark
        return HStack(spacing: LG.Space.sm) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    if let radius = explicitLineRadius {
                        lineBar(
                            shape: RoundedRectangle(cornerRadius: radius, style: .continuous),
                            width: proxy.size.width,
                            value: value,
                            stroke: stroke,
                            inside: inside,
                            usesGlass: usesGlass,
                            isDark: isDark
                        )
                    } else {
                        lineBar(
                            shape: Capsule(),
                            width: proxy.size.width,
                            value: value,
                            stroke: stroke,
                            inside: inside,
                            usesGlass: usesGlass,
                            isDark: isDark
                        )
                    }
                }
            }
            .frame(height: stroke)
            .animation(animation, value: value)

            if showsText && !inside {
                HStack(spacing: 3) {
                    if let statusSymbol {
                        Image(systemName: statusSymbol).foregroundStyle(resolvedColor)
                    } else {
                        Text(label(value))
                            .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign).monospacedDigit())
                            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.system(size: 13))
                .frame(minWidth: 34, alignment: .trailing)
            }
        }
    }

    @ViewBuilder
    private func lineBar<S: InsettableShape>(
        shape: S,
        width: CGFloat,
        value: Double,
        stroke: CGFloat,
        inside: Bool,
        usesGlass: Bool,
        isDark: Bool
    ) -> some View {
        let clamped = value / 100.0
        let fillWidth = value > 0 ? max(width * clamped, min(stroke, width)) : 0
        if usesGlass {
            // Clean, quiet frosted capsule track
            shape
                .fill(isDark ? Color.white.opacity(0.11) : Color.primary.opacity(0.075))
                .overlay {
                    shape
                        .strokeBorder(
                            Color.white.opacity(isDark ? 0.14 : 0.48),
                            lineWidth: config.borderWidth(0.5)
                        )
                        .allowsHitTesting(false)
                }

            // Pure jewel-clear aurora gradient fill with whisper-soft top hairline and diffused glow
            let fillStyle: AnyShapeStyle = (status == .normal && explicitTint == nil)
                ? AnyShapeStyle(LinearGradient(colors: [theme.accentSecondary, theme.accent], startPoint: .leading, endPoint: .trailing))
                : AnyShapeStyle(
                    LinearGradient(
                        colors: [resolvedColor.opacity(0.80), resolvedColor],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            shape
                .fill(fillStyle)
                .overlay {
                    shape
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
                .overlay(alignment: .trailing) {
                    if inside && showsText {
                        Text(label(value))
                            .font(.system(size: min(11, max(8, stroke - 4)), weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.24), radius: 1, y: 0.5)
                            .padding(.trailing, 6)
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                .frame(width: fillWidth)
                .opacity(value > 0 ? 1 : 0)
                .shadow(color: resolvedColor.opacity(0.42 * config.shadowIntensity), radius: 7, y: 2)
        } else {
            // Flat neutral solid matte track and single-color fill (zero gradient, zero rim, zero glow)
            shape
                .fill(Color.primary.opacity(isDark ? 0.16 : 0.11))

            shape
                .fill(resolvedColor)
                .overlay(alignment: .trailing) {
                    if inside && showsText {
                        Text(label(value))
                            .font(.system(size: min(11, max(8, stroke - 4)), weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white)
                            .padding(.trailing, 6)
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                .frame(width: fillWidth)
                .opacity(value > 0 ? 1 : 0)
        }
    }

    private func ringAngularGradient(sweep: Double) -> AngularGradient {
        if sweep < 0.999 {
            let halfGap = (1.0 - sweep) * 0.5
            let startDeg = -halfGap * 360.0
            return AngularGradient(
                gradient: Gradient(stops: [
                    .init(color: liquidLeadingColor, location: halfGap),
                    .init(color: resolvedColor, location: halfGap + sweep),
                ]),
                center: .center,
                startAngle: .degrees(startDeg),
                endAngle: .degrees(startDeg + 360.0)
            )
        }
        return AngularGradient(
            gradient: Gradient(stops: [
                .init(color: liquidLeadingColor, location: 0.0),
                .init(color: resolvedColor, location: 0.72),
                .init(color: resolvedColor, location: 0.94),
                .init(color: liquidLeadingColor, location: 1.0),
            ]),
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )
    }

    private func ringBody(_ value: Double, size: CGFloat, stroke: CGFloat, sweep: Double, rotation: Double) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark
        let fraction = value / 100.0

        return ZStack {
            if usesGlass {
                // Clean single-stroke quiet translucent ring track
                Circle()
                    .inset(by: stroke / 2)
                    .trim(from: 0, to: sweep)
                    .stroke(Color.primary.opacity(isDark ? 0.13 : 0.08), style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    .rotationEffect(.degrees(rotation))

                // Pure single-stroke smooth aurora gradient arc + soft diffused glow
                Circle()
                    .inset(by: stroke / 2)
                    .trim(from: 0, to: sweep * fraction)
                    .stroke(
                        ringAngularGradient(sweep: sweep),
                        style: StrokeStyle(lineWidth: stroke, lineCap: .round)
                    )
                    .rotationEffect(.degrees(rotation))
                    .shadow(color: resolvedColor.opacity(0.34 * config.shadowIntensity), radius: 6, y: 1)
                    .opacity(value > 0 ? 1 : 0)
            } else {
                // Flat neutral track + single-color solid arc (zero gradient, zero glow)
                Circle()
                    .inset(by: stroke / 2)
                    .trim(from: 0, to: sweep)
                    .stroke(Color.primary.opacity(isDark ? 0.16 : 0.11), style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    .rotationEffect(.degrees(rotation))

                Circle()
                    .inset(by: stroke / 2)
                    .trim(from: 0, to: sweep * fraction)
                    .stroke(resolvedColor, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    .rotationEffect(.degrees(rotation))
                    .opacity(value > 0 ? 1 : 0)
            }

            if showsText {
                Group {
                    if let statusSymbol {
                        Image(systemName: statusSymbol)
                            .font(.system(size: size * 0.24))
                            .foregroundStyle(resolvedColor)
                    } else {
                        Text(label(value))
                            .font(.system(size: config.scaledFont(size * 0.2), weight: .semibold, design: .rounded).monospacedDigit())
                            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
                    }
                }
                .offset(y: sweep < 1 ? size * 0.06 : 0)
            }
        }
        .frame(width: size, height: size)
        .animation(animation, value: value)
    }
}

/// Numeric input with typed entry, ± buttons, precision, and clamping.
public struct LGInputNumber: View {
    @Binding public var value: Double
    public var range: ClosedRange<Double>
    public var step: Double
    public var precision: Int
    public var unit: String?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var height: CGFloat?

    @State private var draft = ""
    @FocusState private var focused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double> = -Double.greatestFiniteMagnitude...Double.greatestFiniteMagnitude,
        step: Double = 1,
        precision: Int = 0,
        unit: String? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        height: CGFloat? = nil
    ) {
        _value = value
        self.range = range
        self.step = step > 0 ? step : 1
        self.precision = max(0, min(8, precision))
        self.unit = unit
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.height = height
    }

    /// Clamps and rounds `raw` to `precision` decimals.
    static func normalized(_ raw: Double, range: ClosedRange<Double>, precision: Int) -> Double {
        guard raw.isFinite else { return range.lowerBound.isFinite ? range.lowerBound : 0 }
        let factor = pow(10.0, Double(precision))
        let rounded = (raw * factor).rounded() / factor
        return min(max(rounded, range.lowerBound), range.upperBound)
    }

    private func text(for v: Double) -> String { String(format: "%.\(precision)f", v) }

    private func commit() {
        let parsed = Double(draft.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
        value = Self.normalized(parsed ?? value, range: range, precision: precision)
        draft = text(for: value)
    }

    private func nudge(_ delta: Double) {
        value = Self.normalized(value + delta, range: range, precision: precision)
        draft = text(for: value)
    }

    public var body: some View {
        HStack(spacing: 4) {
            LGIconButton(
                systemImage: "minus",
                label: LGStrings.text("lg.stepper.decrease", defaultValue: "减少"),
                tooltip: "",
                size: 24,
                action: { nudge(-step) }
            )
            .disabled(!isEnabled || value <= range.lowerBound)

            TextField("", text: $draft)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.center)
                .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign).monospacedDigit())
                .frame(minWidth: 44, maxWidth: 72)
                .focused($focused)
                .onSubmit(commit)
                .onChange(of: focused) { _, isFocused in
                    if !isFocused { commit() }
                }
                .accessibilityValue(text(for: value))

            if let unit {
                Text(unit).font(.system(size: config.scaledFont(11))).foregroundStyle(.secondary)
            }

            LGIconButton(
                systemImage: "plus",
                label: LGStrings.text("lg.stepper.increase", defaultValue: "增加"),
                tooltip: "",
                size: 24,
                action: { nudge(step) }
            )
            .disabled(!isEnabled || value >= range.upperBound)
        }
        .padding(.horizontal, 4)
        .frame(height: overrides.resolvedControlHeight(explicit: height, fallback: max(26, config.scaledSpace(30))))
        .lgControlSurface(active: focused, cornerRadius: 999, cornerRadiusOverride: cornerRadius, tint: tint)
        .fixedSize()
        .onAppear { draft = text(for: Self.normalized(value, range: range, precision: precision)) }
        .onChange(of: value) { _, next in
            if !focused { draft = text(for: next) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: nudge(step)
            case .decrement: nudge(-step)
            @unknown default: break
            }
        }
    }
}

/// Group of checkboxes bound to a set of selected ids, with an optional
/// tri-state "select all" row.
public struct LGCheckboxGroup: View {
    public struct Option: Identifiable, Hashable, Sendable {
        public let id: String
        public let label: String
        public var isDisabled: Bool

        public init(id: String, label: String, isDisabled: Bool = false) {
            self.id = id
            self.label = label
            self.isDisabled = isDisabled
        }
    }

    public let options: [Option]
    @Binding public var selection: Set<String>
    public var axis: Axis
    public var showsSelectAll: Bool
    public var minimum: Int
    public var maximum: Int?
    public var tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        options: [Option],
        selection: Binding<Set<String>>,
        axis: Axis = .vertical,
        showsSelectAll: Bool = false,
        minimum: Int = 0,
        maximum: Int? = nil,
        tint: Color? = nil
    ) {
        self.options = options
        _selection = selection
        self.axis = axis
        self.showsSelectAll = showsSelectAll
        self.minimum = max(0, minimum)
        self.maximum = maximum
        self.tint = tint
    }

    private var enabledIDs: Set<String> { Set(options.filter { !$0.isDisabled }.map(\.id)) }

    private func canToggle(_ option: Option) -> Bool {
        if option.isDisabled { return false }
        if selection.contains(option.id) { return selection.count > minimum }
        return maximum.map { selection.count < $0 } ?? true
    }

    public var body: some View {
        let content = Group {
            if showsSelectAll {
                row(
                    label: LGStrings.text("lg.checkbox.all", defaultValue: "全选"),
                    isOn: enabledIDs.isSubset(of: selection) && !enabledIDs.isEmpty,
                    isMixed: !selection.isDisjoint(with: enabledIDs) && !enabledIDs.isSubset(of: selection),
                    isDisabled: false
                ) {
                    if enabledIDs.isSubset(of: selection) { selection.subtract(enabledIDs) } else { selection.formUnion(enabledIDs) }
                }
            }
            ForEach(options) { option in
                row(
                    label: option.label,
                    isOn: selection.contains(option.id),
                    isMixed: false,
                    isDisabled: option.isDisabled || !canToggle(option)
                ) {
                    if selection.contains(option.id) { selection.remove(option.id) } else { selection.insert(option.id) }
                }
            }
        }
        if axis == .horizontal {
            LGFlowLayout(horizontalSpacing: LG.Space.lg, verticalSpacing: LG.Space.sm) { content }
        } else {
            VStack(alignment: .leading, spacing: LG.Space.sm) { content }
        }
    }

    private func row(label: String, isOn: Bool, isMixed: Bool, isDisabled: Bool, action: @escaping () -> Void) -> some View {
        let rowRadius = config.scaledRadius(6)
        return LGFocusButton(
            cornerRadius: rowRadius,
            isEnabled: !isDisabled,
            accessibilityText: label,
            interaction: .row,
            liftsOnHover: false,
            scalesCornerRadius: false,
            action: action
        ) { hovered in
            HStack(spacing: LG.Space.sm) {
                ZStack {
                    LGCheckboxTrack(isOn: isOn, tint: tint ?? overrides.tint)
                    if isMixed {
                        Capsule().fill(Color.primary.opacity(0.6)).frame(width: 8, height: 1.6)
                    }
                }
                Text(label).font(.system(size: config.scaledFont(12), design: config.fontDesign))
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(
                hovered && !isDisabled ? theme.selectionFill.opacity(0.58) : .clear,
                in: RoundedRectangle(cornerRadius: rowRadius, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: rowRadius, style: .continuous))
        }
        .accessibilityValue(isMixed ? LGStrings.text("lg.checkbox.mixed", defaultValue: "部分选中") : (isOn ? LGStrings.text("lg.common.checked", defaultValue: "已勾选") : LGStrings.text("lg.common.unchecked", defaultValue: "未勾选")))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Multi-line skeleton placeholder with a shorter final line.
public struct LGSkeletonParagraph: View {
    public var lines: Int
    public var lineHeight: CGFloat
    public var lastLineFraction: CGFloat
    public var showsAvatar: Bool
    public var cornerRadius: CGFloat?

    @Environment(\.lgOverrides) private var overrides

    public init(
        lines: Int = 3,
        lineHeight: CGFloat = 12,
        lastLineFraction: CGFloat = 0.6,
        showsAvatar: Bool = false,
        cornerRadius: CGFloat? = nil
    ) {
        self.lines = max(1, lines)
        self.lineHeight = lineHeight
        self.lastLineFraction = min(max(lastLineFraction, 0.2), 1)
        self.showsAvatar = showsAvatar
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let lineRadius = cornerRadius ?? overrides.cornerRadius ?? (lineHeight / 2)
        HStack(alignment: .top, spacing: LG.Space.md) {
            if showsAvatar {
                LGSkeleton(cornerRadius: 999, height: 40).frame(width: 40, height: 40)
            }
            VStack(alignment: .leading, spacing: LG.Space.sm) {
                ForEach(0..<lines, id: \.self) { index in
                    GeometryReader { proxy in
                        LGSkeleton(cornerRadius: lineRadius, height: lineHeight)
                            .frame(width: index == lines - 1 && lines > 1 ? proxy.size.width * lastLineFraction : proxy.size.width)
                    }
                    .frame(height: lineHeight)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LGStrings.text("lg.progress.loading", defaultValue: "正在加载"))
    }
}
