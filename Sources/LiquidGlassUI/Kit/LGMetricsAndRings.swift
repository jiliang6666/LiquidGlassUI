import LiquidGlassCore
import SwiftUI

// MARK: - Rolling Number

/// Smooth tabular rolling numeric counter with reduced-motion fallback.
public struct LGRollingNumber: View {
    public let value: Double
    public var precision: Int
    public var prefix: String?
    public var suffix: String?
    public var usesGroupingSeparator: Bool
    public var formatter: (@Sendable (Double) -> String)?
    public var font: Font?
    public var tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        value: Double,
        precision: Int = 0,
        prefix: String? = nil,
        suffix: String? = nil,
        usesGroupingSeparator: Bool = true,
        formatter: (@Sendable (Double) -> String)? = nil,
        font: Font? = nil,
        tint: Color? = nil
    ) {
        self.value = value
        self.precision = max(0, min(8, precision))
        self.prefix = prefix
        self.suffix = suffix
        self.usesGroupingSeparator = usesGroupingSeparator
        self.formatter = formatter
        self.font = font
        self.tint = tint
    }

    public init(
        value: Int,
        prefix: String? = nil,
        suffix: String? = nil,
        usesGroupingSeparator: Bool = true,
        formatter: (@Sendable (Double) -> String)? = nil,
        font: Font? = nil,
        tint: Color? = nil
    ) {
        self.init(
            value: Double(value),
            precision: 0,
            prefix: prefix,
            suffix: suffix,
            usesGroupingSeparator: usesGroupingSeparator,
            formatter: formatter,
            font: font,
            tint: tint
        )
    }

    /// Formats a numeric value using tabular decimal precision and optional grouping separators.
    public static func format(
        _ value: Double,
        precision: Int = 0,
        usesGroupingSeparator: Bool = true,
        locale: Locale = .current
    ) -> String {
        let safe = value.isFinite ? value : 0
        let digits = max(0, min(8, precision))
        let style = FloatingPointFormatStyle<Double>(locale: locale)
            .precision(.fractionLength(digits))
            .grouping(usesGroupingSeparator ? .automatic : .never)
        return safe.formatted(style)
    }

    private var formattedNumber: String {
        let safe = value.isFinite ? value : 0
        if let formatter {
            return formatter(safe)
        }
        return Self.format(safe, precision: precision, usesGroupingSeparator: usesGroupingSeparator)
    }

    private var accessibilityText: String {
        "\(prefix ?? "")\(formattedNumber)\(suffix ?? "")"
    }

    private var resolvedAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return .spring(response: 0.36 * scale, dampingFraction: 0.86)
    }

    public var body: some View {
        let resolvedFont = font ?? .system(
            size: config.scaledFont(24),
            weight: .semibold,
            design: config.fontDesign == .default ? .rounded : config.fontDesign
        )
        let resolvedColor = tint ?? overrides.tint

        HStack(alignment: .firstTextBaseline, spacing: 2) {
            if let prefix, !prefix.isEmpty {
                Text(prefix)
                    .font(resolvedFont.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(formattedNumber)
                .font(resolvedFont.monospacedDigit())
                .foregroundStyle(resolvedColor ?? Color.primary)
                .contentTransition(reduceMotion || overrides.resolvedAnimationScale() == 0 ? .identity : .numericText(value: value))
                .animation(resolvedAnimation, value: value)
            if let suffix, !suffix.isEmpty {
                Text(suffix)
                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }
}

// MARK: - Statistic Card

/// Trend direction and delta percentage displayed on `LGStatisticCard`.
public enum LGMetricTrend: Equatable, Sendable {
    case up(Double, label: String? = nil)
    case down(Double, label: String? = nil)
    case neutral(Double? = nil, label: String? = nil)

    public var symbolName: String {
        switch self {
        case .up: "arrow.up.right"
        case .down: "arrow.down.right"
        case .neutral: "minus"
        }
    }

    public var displayText: String {
        switch self {
        case .up(let delta, let label):
            if let label, !label.isEmpty { return label }
            return String(format: "+%.1f%%", abs(delta))
        case .down(let delta, let label):
            if let label, !label.isEmpty { return label }
            return String(format: "-%.1f%%", abs(delta))
        case .neutral(let delta, let label):
            if let label, !label.isEmpty { return label }
            if let delta {
                return String(format: "%.1f%%", delta)
            }
            return "0.0%"
        }
    }
}

/// KPI metric card pairing a rolling tabular value with trend delta, optional icon badge, and surface level.
public struct LGStatisticCard: View {
    public let label: String
    public let value: Double
    public var precision: Int
    public var prefix: String?
    public var suffix: String?
    public var formatter: (@Sendable (Double) -> String)?
    public var trend: LGMetricTrend?
    public var caption: String?
    public var systemImage: String?
    public var tint: Color?
    public var surfaceLevel: LGSurfaceLevel

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        label: String,
        value: Double,
        precision: Int = 0,
        prefix: String? = nil,
        suffix: String? = nil,
        formatter: (@Sendable (Double) -> String)? = nil,
        trend: LGMetricTrend? = nil,
        caption: String? = nil,
        systemImage: String? = nil,
        tint: Color? = nil,
        surfaceLevel: LGSurfaceLevel = .surface
    ) {
        self.label = label
        self.value = value
        self.precision = precision
        self.prefix = prefix
        self.suffix = suffix
        self.formatter = formatter
        self.trend = trend
        self.caption = caption
        self.systemImage = systemImage
        self.tint = tint
        self.surfaceLevel = surfaceLevel
    }

    private func trendColor(for trend: LGMetricTrend) -> Color {
        switch trend {
        case .up: theme.success
        case .down: theme.danger
        case .neutral: Color.secondary
        }
    }

    private var valueFontSize: CGFloat {
        switch overrides.resolvedControlSize() {
        case .small: 20
        case .regular: 26
        case .large: 32
        }
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let radius = overrides.resolvedCornerRadius(fallback: LG.Radius.md)
        let insets = overrides.resolvedContentInsets(
            fallback: EdgeInsets(top: LG.Space.md, leading: LG.Space.md, bottom: LG.Space.md, trailing: LG.Space.md)
        )

        let cardBody = VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack(alignment: .center, spacing: LG.Space.sm) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(13), weight: .semibold))
                        .foregroundStyle(resolvedTint)
                        .frame(width: 28, height: 28)
                        .background(resolvedTint.opacity(theme.isDark ? 0.20 : 0.12), in: RoundedRectangle(cornerRadius: LGConcentric.radius(outer: radius, padding: 6), style: .continuous))
                        .accessibilityHidden(true)
                }

                Text(label)
                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: LG.Space.xs)

                if let trend {
                    LGStatusChip(
                        text: trend.displayText,
                        tint: trendColor(for: trend),
                        systemImage: trend.symbolName,
                        compact: true
                    )
                }
            }

            LGRollingNumber(
                value: value,
                precision: precision,
                prefix: prefix,
                suffix: suffix,
                formatter: formatter,
                font: .system(size: config.scaledFont(valueFontSize), weight: .semibold, design: .rounded),
                tint: .primary
            )
            .lineLimit(1)
            .minimumScaleFactor(0.75)

            if let caption, !caption.isEmpty {
                Text(caption)
                    .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(insets)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)

        if overrides.glassElevation == true {
            cardBody.lgCard(radius: radius, tint: tint ?? overrides.tint)
        } else {
            cardBody.lgSolidSurface(surfaceLevel, radius: radius)
        }
    }
}

// MARK: - Radial Arc Gauge

/// Pure geometric and threshold math for `LGGauge`.
public enum LGGaugeMath {
    /// Normalizes `value` within `range` into `[0, 1]`, guarding against NaN or zero-span ranges.
    public static func normalizedProgress(value: Double, in range: ClosedRange<Double>) -> Double {
        guard value.isFinite, range.lowerBound.isFinite, range.upperBound.isFinite else { return 0 }
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return min(1, max(0, (value - range.lowerBound) / span))
    }

    /// Computes positive clockwise sweep degrees between `startAngle` and `endAngle`.
    public static func sweepDegrees(start: Angle, end: Angle) -> Double {
        let delta = end.degrees - start.degrees
        if delta > 0 { return min(360, delta) }
        let wrapped = delta.truncatingRemainder(dividingBy: 360)
        return wrapped <= 0 ? wrapped + 360 : wrapped
    }

    /// Computes the angle along the arc corresponding to `fraction` in `[0, 1]`.
    public static func angle(for fraction: Double, start: Angle, end: Angle) -> Angle {
        let clamped = min(1, max(0, fraction.isFinite ? fraction : 0))
        return .degrees(start.degrees + sweepDegrees(start: start, end: end) * clamped)
    }

    /// Returns a semantic severity index: `0` = healthy/normal, `1` = warning, `2` = critical.
    public static func thresholdBand(fraction: Double, warningAt: Double = 0.7, criticalAt: Double = 0.88) -> Int {
        let f = min(1, max(0, fraction.isFinite ? fraction : 0))
        if f >= criticalAt { return 2 }
        if f >= warningAt { return 1 }
        return 0
    }
}

/// Threshold color stop along a radial gauge arc.
public struct LGGaugeStop: Equatable, Sendable {
    public let fraction: Double
    public let color: Color

    public init(fraction: Double, color: Color) {
        self.fraction = min(1, max(0, fraction))
        self.color = color
    }
}

/// Radial arc gauge supporting horseshoe (240°) and semicircle (180°) spans, threshold colors,
/// optional tick marks, needle or end-cap indicator, and tabular readout.
public struct LGGauge: View {
    public enum IndicatorStyle: String, CaseIterable, Sendable {
        case endCap
        case needle
        case both
    }

    public let value: Double
    public var range: ClosedRange<Double>
    public var startAngle: Angle
    public var endAngle: Angle
    public var size: CGFloat
    public var lineWidth: CGFloat
    public var label: String?
    public var valueText: String?
    public var tint: Color?
    public var stops: [LGGaugeStop]?
    public var showsTicks: Bool
    public var tickCount: Int
    public var indicatorStyle: IndicatorStyle

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        value: Double,
        in range: ClosedRange<Double> = 0...1,
        startAngle: Angle = .degrees(150),
        endAngle: Angle = .degrees(390),
        size: CGFloat = 132,
        lineWidth: CGFloat = 12,
        label: String? = nil,
        valueText: String? = nil,
        tint: Color? = nil,
        stops: [LGGaugeStop]? = nil,
        showsTicks: Bool = false,
        tickCount: Int = 9,
        indicatorStyle: IndicatorStyle = .endCap
    ) {
        self.value = value
        self.range = range
        self.startAngle = startAngle
        self.endAngle = endAngle
        self.size = max(56, size)
        self.lineWidth = max(4, lineWidth)
        self.label = label
        self.valueText = valueText
        self.tint = tint
        self.stops = stops
        self.showsTicks = showsTicks
        self.tickCount = max(2, tickCount)
        self.indicatorStyle = indicatorStyle
    }

    private var progress: Double {
        LGGaugeMath.normalizedProgress(value: value, in: range)
    }

    private var sweepDegrees: Double {
        LGGaugeMath.sweepDegrees(start: startAngle, end: endAngle)
    }

    private var activeColor: Color {
        if let tint { return tint }
        if let overrideTint = overrides.tint { return overrideTint }
        if let stops, !stops.isEmpty {
            let sorted = stops.sorted { $0.fraction < $1.fraction }
            return sorted.last(where: { $0.fraction <= progress })?.color ?? sorted[0].color
        }
        switch LGGaugeMath.thresholdBand(fraction: progress) {
        case 2: return theme.danger
        case 1: return theme.warning
        default: return theme.success
        }
    }

    private var resolvedValueText: String {
        if let valueText { return valueText }
        if range == 0...1 {
            return "\(Int((progress * 100).rounded()))%"
        }
        return LGRollingNumber.format(value, precision: abs(value.truncatingRemainder(dividingBy: 1)) < 0.01 ? 0 : 1)
    }

    private var resolvedAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return .spring(response: 0.42 * scale, dampingFraction: 0.86)
    }

    private var arcColors: [Color] {
        if let stops, stops.count >= 2 {
            return stops.sorted { $0.fraction < $1.fraction }.map(\.color)
        }
        return [activeColor.opacity(0.75), activeColor]
    }

    public var body: some View {
        let radius = (size - lineWidth) / 2
        let center = CGPoint(x: size / 2, y: size / 2)
        let currentAngle = LGGaugeMath.angle(for: progress, start: startAngle, end: endAngle)
        let isSemicircle = sweepDegrees <= 185

        ZStack {
            // Background track
            LGArcShape(startAngle: startAngle, endAngle: endAngle)
                .stroke(
                    Color.primary.opacity(theme.isDark ? 0.14 : 0.09),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

            // Active progress arc
            if progress > 0.001 {
                LGArcShape(startAngle: startAngle, endAngle: currentAngle)
                    .stroke(
                        LinearGradient(colors: arcColors, startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
            }

            // Optional radial tick marks
            if showsTicks {
                Canvas { context, _ in
                    let innerR = radius - lineWidth * 0.82
                    let outerR = radius - lineWidth * 0.56
                    for idx in 0..<tickCount {
                        let frac = Double(idx) / Double(tickCount - 1)
                        let rad = LGGaugeMath.angle(for: frac, start: startAngle, end: endAngle).radians
                        let p1 = CGPoint(x: center.x + CGFloat(cos(rad)) * innerR, y: center.y + CGFloat(sin(rad)) * innerR)
                        let p2 = CGPoint(x: center.x + CGFloat(cos(rad)) * outerR, y: center.y + CGFloat(sin(rad)) * outerR)
                        var tickPath = Path()
                        tickPath.move(to: p1)
                        tickPath.addLine(to: p2)
                        context.stroke(
                            tickPath,
                            with: .color(Color.primary.opacity(frac <= progress ? 0.55 : 0.22)),
                            lineWidth: idx == 0 || idx == tickCount - 1 ? 1.5 : 1.0
                        )
                    }
                }
                .allowsHitTesting(false)
            }

            // End-cap dot indicator
            if indicatorStyle == .endCap || indicatorStyle == .both {
                let rad = currentAngle.radians
                let tipX = center.x + CGFloat(cos(rad)) * radius
                let tipY = center.y + CGFloat(sin(rad)) * radius
                Circle()
                    .fill(theme.windowBase)
                    .frame(width: max(6, lineWidth * 0.56), height: max(6, lineWidth * 0.56))
                    .overlay {
                        Circle().strokeBorder(activeColor, lineWidth: 2)
                    }
                    .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                    .position(x: tipX, y: tipY)
            }

            // Needle indicator
            if indicatorStyle == .needle || indicatorStyle == .both {
                let rad = currentAngle.radians
                let needleLength = max(12, radius - lineWidth * 0.9)
                Path { path in
                    path.move(to: center)
                    path.addLine(to: CGPoint(
                        x: center.x + CGFloat(cos(rad)) * needleLength,
                        y: center.y + CGFloat(sin(rad)) * needleLength
                    ))
                }
                .stroke(activeColor, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                Circle()
                    .fill(activeColor)
                    .frame(width: 7, height: 7)
                    .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1.5) }
                    .position(center)
            }

            // Center metric readout
            VStack(spacing: 2) {
                Text(resolvedValueText)
                    .font(.system(size: config.scaledFont(size * 0.18), weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(reduceMotion ? .identity : .numericText(value: value))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let label, !label.isEmpty {
                    Text(label)
                        .font(.system(size: config.scaledFont(max(10, size * 0.088)), weight: .medium, design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, lineWidth + 6)
            .offset(y: isSemicircle ? size * 0.12 : (indicatorStyle == .needle || indicatorStyle == .both ? size * 0.22 : 0))
        }
        .frame(width: size, height: isSemicircle ? size * 0.66 : size)
        .animation(resolvedAnimation, value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label ?? LGStrings.text("lg.kit.gauge.label", defaultValue: "仪表读数"))
        .accessibilityValue(resolvedValueText)
    }
}

private struct LGArcShape: Shape {
    var startAngle: Angle
    var endAngle: Angle

    var animatableData: Double {
        get { endAngle.degrees }
        set { endAngle = .degrees(newValue) }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.addArc(
            center: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: false
        )
        return path
    }
}

// MARK: - Activity Rings

/// Pure math helpers for multi-lap activity rings.
public enum LGActivityRingMath {
    /// Clamps progress to non-negative finite values (values `> 1.0` represent additional wraps).
    public static func sanitizedProgress(_ raw: Double) -> Double {
        guard raw.isFinite else { return 0 }
        return max(0, raw)
    }

    /// Number of full 100% laps completed.
    public static func completedLaps(for progress: Double) -> Int {
        Int(floor(sanitizedProgress(progress) + 1e-9))
    }

    /// Fractional tip position along the current ring in `[0, 1]`.
    /// Exact positive integers (`1.0`, `2.0`) return `1.0` so the completed ring draws full circle.
    public static func remainderFraction(for progress: Double) -> Double {
        let safe = sanitizedProgress(progress)
        guard safe > 0 else { return 0 }
        let rem = safe.truncatingRemainder(dividingBy: 1.0)
        return rem < 1e-6 ? 1.0 : rem
    }

    /// True when the ring exceeds 100% and wraps over itself.
    public static func isOverflowing(_ progress: Double) -> Bool {
        sanitizedProgress(progress) > 1.0 + 1e-6
    }
}

/// Descriptor for a single concentric ring inside `LGActivityRings`.
public struct LGActivityRingItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let progress: Double
    public let startColor: Color
    public let endColor: Color
    public var systemImage: String?

    public init(
        id: String? = nil,
        label: String,
        progress: Double,
        startColor: Color,
        endColor: Color,
        systemImage: String? = nil
    ) {
        self.id = id ?? label
        self.label = label
        self.progress = progress
        self.startColor = startColor
        self.endColor = endColor
        self.systemImage = systemImage
    }
}

/// Concentric multi-ring activity progress indicator with `>100%` wrap-around shadow and spring entrance.
public struct LGActivityRings: View {
    public let rings: [LGActivityRingItem]
    public var size: CGFloat
    public var ringWidth: CGFloat?
    public var ringSpacing: CGFloat
    public var showsLegend: Bool

    @State private var appeared = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        rings: [LGActivityRingItem],
        size: CGFloat = 112,
        ringWidth: CGFloat? = nil,
        ringSpacing: CGFloat = 3,
        showsLegend: Bool = false
    ) {
        self.rings = rings
        self.size = max(48, size)
        self.ringWidth = ringWidth
        self.ringSpacing = max(1, ringSpacing)
        self.showsLegend = showsLegend
    }

    private var effectiveRingWidth: CGFloat {
        if let ringWidth { return max(4, ringWidth) }
        let count = max(1, rings.count)
        let available = size * 0.42
        return max(6, min(14, (available - CGFloat(count - 1) * ringSpacing) / CGFloat(count)))
    }

    private var entranceAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return .spring(response: 0.62 * scale, dampingFraction: 0.84)
    }

    private var accessibilitySummary: String {
        rings.map { item in
            let pct = Int((LGActivityRingMath.sanitizedProgress(item.progress) * 100).rounded())
            return "\(item.label) \(pct)%"
        }.joined(separator: ", ")
    }

    public var body: some View {
        let strokeW = effectiveRingWidth

        HStack(spacing: LG.Space.md) {
            ZStack {
                ForEach(Array(rings.enumerated()), id: \.element.id) { index, ring in
                    let inset = CGFloat(index) * (strokeW + ringSpacing)
                    let diameter = max(strokeW * 2, size - inset * 2)
                    singleRing(ring, diameter: diameter, strokeWidth: strokeW)
                }
            }
            .frame(width: size, height: size)

            if showsLegend {
                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    ForEach(rings) { ring in
                        let pct = Int((LGActivityRingMath.sanitizedProgress(ring.progress) * 100).rounded())
                        HStack(spacing: 6) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [ring.startColor, ring.endColor],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 8, height: 8)
                            Text(ring.label)
                                .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                                .foregroundStyle(.secondary)
                            Spacer(minLength: 8)
                            Text("\(pct)%")
                                .font(.system(size: config.scaledFont(11.5), weight: .semibold, design: config.fontDesign).monospacedDigit())
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .onAppear {
            if reduceMotion || overrides.resolvedAnimationScale() == 0 {
                appeared = true
            } else {
                withAnimation(entranceAnimation) { appeared = true }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LGStrings.text("lg.kit.rings.label", defaultValue: "活动进度环"))
        .accessibilityValue(accessibilitySummary)
    }

    @ViewBuilder
    private func singleRing(_ ring: LGActivityRingItem, diameter: CGFloat, strokeWidth: CGFloat) -> some View {
        let raw = appeared ? LGActivityRingMath.sanitizedProgress(ring.progress) : 0
        let clampedFirstLap = min(1.0, raw)
        let overflowing = LGActivityRingMath.isOverflowing(raw)
        let overflowTip = overflowing ? LGActivityRingMath.remainderFraction(for: raw) : 0
        let radius = (diameter - strokeWidth) / 2
        let gradient = AngularGradient(
            gradient: Gradient(colors: [ring.startColor, ring.endColor, ring.startColor]),
            center: .center,
            startAngle: .degrees(-90),
            endAngle: .degrees(270)
        )

        ZStack {
            Circle()
                .stroke(ring.startColor.opacity(theme.isDark ? 0.20 : 0.16), lineWidth: strokeWidth)

            if clampedFirstLap > 0.001 {
                Circle()
                    .trim(from: 0, to: clampedFirstLap)
                    .stroke(gradient, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }

            if overflowing {
                let tailStart = max(0, overflowTip - 0.18)
                let tipAngle = Angle.degrees(-90 + overflowTip * 360)
                Circle()
                    .trim(from: tailStart, to: overflowTip)
                    .stroke(ring.endColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: .black.opacity(0.32), radius: 3, x: 0, y: 0)

                Circle()
                    .fill(ring.endColor)
                    .frame(width: strokeWidth, height: strokeWidth)
                    .shadow(color: .black.opacity(0.28), radius: 2.5, x: 1, y: 1)
                    .offset(
                        x: CGFloat(cos(tipAngle.radians)) * radius,
                        y: CGFloat(sin(tipAngle.radians)) * radius
                    )
            }

            if let systemImage = ring.systemImage, strokeWidth >= 9 {
                Image(systemName: systemImage)
                    .font(.system(size: max(6, strokeWidth * 0.55), weight: .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .offset(y: -radius)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: diameter - strokeWidth, height: diameter - strokeWidth)
        .animation(entranceAnimation, value: raw)
    }
}

// MARK: - Avatar Group

/// Pure count math for `LGAvatarGroup`.
public enum LGAvatarGroupMath {
    public static func visibleCount(total: Int, maxVisible: Int) -> Int {
        guard total > 0, maxVisible > 0 else { return 0 }
        return min(total, maxVisible)
    }

    public static func overflowCount(total: Int, maxVisible: Int) -> Int {
        guard total > 0 else { return 0 }
        let clampedMax = max(0, maxVisible)
        return max(0, total - clampedMax)
    }
}

/// Member descriptor displayed in `LGAvatarGroup`.
public struct LGAvatarGroupMember: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public var role: String?
    public var imageData: Data?
    public var statusColor: Color?

    public init(
        id: String? = nil,
        name: String,
        role: String? = nil,
        imageData: Data? = nil,
        statusColor: Color? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.role = role
        self.imageData = imageData
        self.statusColor = statusColor
    }
}

/// Overlapping stack of `LGAvatar` items with canvas cutout rings and interactive `+N` overflow popover.
public struct LGAvatarGroup: View {
    public let members: [LGAvatarGroupMember]
    public var maxVisible: Int
    public var size: CGFloat
    public var overlap: CGFloat
    public var cutoutColor: Color?
    public var showsOverflowPopover: Bool

    @State private var isOverflowOpen = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        members: [LGAvatarGroupMember],
        maxVisible: Int = 4,
        size: CGFloat = 34,
        overlap: CGFloat = 10,
        cutoutColor: Color? = nil,
        showsOverflowPopover: Bool = true
    ) {
        self.members = members
        self.maxVisible = max(1, maxVisible)
        self.size = max(20, size)
        self.overlap = max(0, overlap)
        self.cutoutColor = cutoutColor
        self.showsOverflowPopover = showsOverflowPopover
    }

    private var resolvedSize: CGFloat {
        switch overrides.controlSize {
        case .small: max(22, size * 0.82)
        case .large: size * 1.18
        default: size
        }
    }

    private var visibleMembers: [LGAvatarGroupMember] {
        let count = LGAvatarGroupMath.visibleCount(total: members.count, maxVisible: maxVisible)
        return Array(members.prefix(count))
    }

    private var hiddenMembers: [LGAvatarGroupMember] {
        let count = LGAvatarGroupMath.visibleCount(total: members.count, maxVisible: maxVisible)
        return Array(members.dropFirst(count))
    }

    public var body: some View {
        let itemSize = resolvedSize
        let ringColor = cutoutColor ?? theme.windowBase
        let spacing = -min(overlap, itemSize * 0.45)
        let overflow = LGAvatarGroupMath.overflowCount(total: members.count, maxVisible: maxVisible)

        HStack(spacing: spacing) {
            ForEach(Array(visibleMembers.enumerated()), id: \.element.id) { index, member in
                LGAvatar(
                    name: member.name,
                    imageData: member.imageData,
                    size: itemSize,
                    statusColor: member.statusColor
                )
                .padding(2)
                .background(ringColor, in: Circle())
                .zIndex(Double(visibleMembers.count - index))
                .lgTooltip(member.role.map { "\(member.name) · \($0)" } ?? member.name)
            }

            if overflow > 0 {
                let overflowLabel = LGStrings.formatted("lg.kit.avatarGroup.more", defaultValue: "还有 %lld 位成员", overflow)
                Button {
                    if showsOverflowPopover {
                        isOverflowOpen.toggle()
                    }
                } label: {
                    Text("+\(overflow)")
                        .font(.system(size: max(10, itemSize * 0.34), weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(overrides.tint ?? theme.accent)
                        .frame(width: itemSize, height: itemSize)
                        .background((overrides.tint ?? theme.accent).opacity(theme.isDark ? 0.22 : 0.14), in: Circle())
                        .overlay {
                            Circle().strokeBorder((overrides.tint ?? theme.accent).opacity(0.28), lineWidth: 0.6)
                        }
                        .padding(2)
                        .background(ringColor, in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!showsOverflowPopover)
                .accessibilityLabel(overflowLabel)
                .popover(isPresented: $isOverflowOpen, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: LG.Space.xs) {
                        Text(overflowLabel)
                            .font(.system(size: config.scaledFont(11), weight: .semibold, design: config.fontDesign))
                            .foregroundStyle(.secondary)
                            .padding(.bottom, 2)
                        ForEach(hiddenMembers) { member in
                            HStack(spacing: LG.Space.sm) {
                                LGAvatar(name: member.name, imageData: member.imageData, size: 24, statusColor: member.statusColor)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(member.name)
                                        .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                                    if let role = member.role, !role.isEmpty {
                                        Text(role)
                                            .font(.system(size: config.scaledFont(10.5), design: config.fontDesign))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer(minLength: 8)
                            }
                        }
                    }
                    .padding(LG.Space.md)
                    .frame(minWidth: 180)
                    .lgPopoverBody()
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            LGStrings.formatted("lg.kit.avatarGroup.total", defaultValue: "%lld 位成员", members.count)
        )
    }
}

// MARK: - Badge Anchor & Overlay Modifier

/// Pure formatting logic for anchored notification badges.
public enum LGBadgeMath {
    /// Formats a badge count capped at `maxCount` (e.g. `120` with `maxCount: 99` -> `"99+"`).
    public static func formattedCount(_ count: Int, maxCount: Int = 99) -> String {
        let cap = max(1, maxCount)
        let clamped = max(0, count)
        return clamped > cap ? "\(cap)+" : "\(clamped)"
    }
}

/// Anchor container placing a numeric capsule or minimal pulsing dot badge over any child view.
public struct LGBadgeAnchor<Content: View>: View {
    public var count: Int?
    public var maxCount: Int
    public var dot: Bool
    public var pulse: Bool
    public var tint: Color?
    public var alignment: Alignment
    public var offset: CGSize
    @ViewBuilder public let content: () -> Content

    @State private var pulseActive = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        count: Int? = nil,
        maxCount: Int = 99,
        dot: Bool = false,
        pulse: Bool = false,
        tint: Color? = nil,
        alignment: Alignment = .topTrailing,
        offset: CGSize = CGSize(width: 6, height: -6),
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.count = count
        self.maxCount = max(1, maxCount)
        self.dot = dot
        self.pulse = pulse
        self.tint = tint
        self.alignment = alignment
        self.offset = offset
        self.content = content
    }

    private var shouldShow: Bool {
        if dot { return true }
        return (count ?? 0) > 0
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint ?? theme.danger
        let allowsPulse = pulse && !reduceMotion && overrides.resolvedAnimationScale() > 0

        content()
            .overlay(alignment: alignment) {
                if shouldShow {
                    ZStack {
                        if allowsPulse {
                            Circle()
                                .fill(resolvedTint.opacity(pulseActive ? 0 : 0.42))
                                .frame(width: dot ? 10 : 18, height: dot ? 10 : 18)
                                .scaleEffect(pulseActive ? 2.1 : 1.0)
                                .onAppear {
                                    withAnimation(.easeOut(duration: 1.4 * overrides.resolvedAnimationScale()).repeatForever(autoreverses: false)) {
                                        pulseActive = true
                                    }
                                }
                        }

                        if dot {
                            Circle()
                                .fill(resolvedTint)
                                .frame(width: 9, height: 9)
                                .overlay {
                                    Circle().strokeBorder(theme.windowBase, lineWidth: 1.5)
                                }
                        } else if let count, count > 0 {
                            let text = LGBadgeMath.formattedCount(count, maxCount: maxCount)
                            Text(text)
                                .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                                .padding(.horizontal, text.count > 1 ? 5.5 : 4.5)
                                .frame(minWidth: 17, minHeight: 17)
                                .background(resolvedTint, in: Capsule())
                                .overlay {
                                    Capsule().strokeBorder(theme.windowBase, lineWidth: 1.5)
                                }
                                .fixedSize()
                        }
                    }
                    .offset(offset)
                    .allowsHitTesting(false)
                    .accessibilityHidden(dot)
                    .accessibilityLabel(
                        count.map {
                            LGStrings.formatted("lg.kit.badge.count", defaultValue: "%lld 条未读", $0)
                        } ?? ""
                    )
                }
            }
    }
}

public extension View {
    /// Attaches a configurable numeric or pulsing dot overlay badge anchored to `alignment`.
    func lgBadge(
        count: Int? = nil,
        maxCount: Int = 99,
        dot: Bool = false,
        pulse: Bool = false,
        tint: Color? = nil,
        alignment: Alignment = .topTrailing,
        offset: CGSize = CGSize(width: 6, height: -6)
    ) -> some View {
        LGBadgeAnchor(
            count: count,
            maxCount: maxCount,
            dot: dot,
            pulse: pulse,
            tint: tint,
            alignment: alignment,
            offset: offset
        ) {
            self
        }
    }
}
