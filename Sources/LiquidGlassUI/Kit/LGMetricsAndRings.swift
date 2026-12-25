import LiquidGlassCore
import SwiftUI
#if os(macOS)
import AppKit
import QuartzCore
#endif

// MARK: - Rolling Number

/// Smooth tabular rolling numeric counter with optional count-up on appear and reduced-motion fallback.
public struct LGRollingNumber: View {
    public let value: Double
    public var precision: Int
    public var prefix: String?
    public var suffix: String?
    public var usesGroupingSeparator: Bool
    public var formatter: (@Sendable (Double) -> String)?
    public var font: Font?
    public var tint: Color?
    public var animatesOnAppear: Bool

    @State private var hasAppeared = false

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
        tint: Color? = nil,
        animatesOnAppear: Bool = false
    ) {
        self.value = value
        self.precision = max(0, min(8, precision))
        self.prefix = prefix
        self.suffix = suffix
        self.usesGroupingSeparator = usesGroupingSeparator
        self.formatter = formatter
        self.font = font
        self.tint = tint
        self.animatesOnAppear = animatesOnAppear
    }

    public init(
        value: Int,
        prefix: String? = nil,
        suffix: String? = nil,
        usesGroupingSeparator: Bool = true,
        formatter: (@Sendable (Double) -> String)? = nil,
        font: Font? = nil,
        tint: Color? = nil,
        animatesOnAppear: Bool = false
    ) {
        self.init(
            value: Double(value),
            precision: 0,
            prefix: prefix,
            suffix: suffix,
            usesGroupingSeparator: usesGroupingSeparator,
            formatter: formatter,
            font: font,
            tint: tint,
            animatesOnAppear: animatesOnAppear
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

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var safeTargetValue: Double {
        value.isFinite ? value : 0
    }

    private var displayedValue: Double {
        if animatesOnAppear && !hasAppeared && allowsMotion {
            return 0
        }
        return safeTargetValue
    }

    private func formatted(_ number: Double) -> String {
        let safe = number.isFinite ? number : 0
        if let formatter {
            return formatter(safe)
        }
        return Self.format(safe, precision: precision, usesGroupingSeparator: usesGroupingSeparator)
    }

    private var accessibilityText: String {
        "\(prefix ?? "")\(formatted(safeTargetValue))\(suffix ?? "")"
    }

    private var resolvedAnimation: Animation? {
        guard allowsMotion else { return nil }
        let scale = overrides.resolvedAnimationScale()
        return .spring(
            response: max(0.20, config.motion.response * 1.3) * scale,
            dampingFraction: config.motion.damping
        )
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
            Text(formatted(displayedValue))
                .font(resolvedFont.monospacedDigit())
                .foregroundStyle(resolvedColor ?? Color.primary)
                .contentTransition(allowsMotion ? .numericText(value: displayedValue) : .identity)
                .animation(resolvedAnimation, value: displayedValue)
            if let suffix, !suffix.isEmpty {
                Text(suffix)
                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            guard animatesOnAppear, !hasAppeared else { return }
            if allowsMotion {
                withAnimation(resolvedAnimation) {
                    hasAppeared = true
                }
            } else {
                hasAppeared = true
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

/// KPI metric card pairing a rolling tabular value with trend delta, optional icon badge, sparkline, and optical glass depth.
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
    public var sparkline: [Double]?
    public var animatesOnAppear: Bool

    @State private var isHovered = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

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
        surfaceLevel: LGSurfaceLevel = .surface,
        sparkline: [Double]? = nil,
        animatesOnAppear: Bool = false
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
        self.sparkline = sparkline
        self.animatesOnAppear = animatesOnAppear
    }

    private var valueFontSize: CGFloat {
        switch overrides.resolvedControlSize() {
        case .small: 20
        case .regular: 26
        case .large: 32
        }
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var hoverAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.easeOut(overrides.scaledDuration(0.18))
    }

    @ViewBuilder
    private func trendBadge(for trend: LGMetricTrend) -> some View {
        switch trend {
        case .up:
            LGStatusChip(text: trend.displayText, tint: theme.success, systemImage: trend.symbolName, compact: true)
        case .down:
            LGStatusChip(text: trend.displayText, tint: theme.danger, systemImage: trend.symbolName, compact: true)
        case .neutral:
            HStack(spacing: 4) {
                Image(systemName: trend.symbolName)
                    .font(.system(size: config.scaledFont(9), weight: .semibold))
                Text(trend.displayText).lineLimit(1)
            }
            .font(.system(size: config.scaledFont(10), weight: .medium, design: config.fontDesign))
            .foregroundStyle(Color.primary.opacity(scheme == .dark ? 0.78 : 0.68))
            .padding(.horizontal, config.scaledSpace(6.5))
            .padding(.vertical, config.scaledSpace(2.5))
            .background {
                Capsule()
                    .fill(scheme == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.62))
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                scheme == .dark ? Color.white.opacity(0.20) : Color.black.opacity(0.10),
                                lineWidth: config.borderWidth(0.55)
                            )
                    }
            }
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityElement(children: .combine)
        }
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let radiusResolution = LGTaskProgressMath.resolvedCardRadius(
            explicit: nil,
            override: overrides.cornerRadius,
            base: LG.Radius.md,
            config: config
        )
        let effectiveRadius = radiusResolution.effectiveRadius
        let cardConfig: LGComponentConfig = {
            guard let custom = radiusResolution.explicitOverride else { return config }
            var next = config
            next.customCardRadius = custom
            return next
        }()
        let pad = config.scaledSpace(LG.Space.md)
        let insets = overrides.resolvedContentInsets(
            fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad)
        )
        let usesOpticalGlass: Bool = {
            if let explicit = overrides.glassElevation {
                return explicit
            }
            return theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        }()

        let cardBody = VStack(alignment: .leading, spacing: config.scaledSpace(LG.Space.sm)) {
            HStack(alignment: .center, spacing: LG.Space.sm) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(13), weight: .semibold))
                        .foregroundStyle(resolvedTint)
                        .frame(width: 28, height: 28)
                        .background(
                            resolvedTint.opacity(theme.isDark ? 0.20 : 0.12),
                            in: RoundedRectangle(cornerRadius: LGConcentric.radius(outer: effectiveRadius, padding: 6), style: .continuous)
                        )
                        .accessibilityHidden(true)
                }

                Text(label)
                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: LG.Space.xs)

                if let trend {
                    trendBadge(for: trend)
                }
            }

            LGRollingNumber(
                value: value,
                precision: precision,
                prefix: prefix,
                suffix: suffix,
                formatter: formatter,
                font: .system(size: config.scaledFont(valueFontSize), weight: .semibold, design: config.fontDesign == .default ? .rounded : config.fontDesign),
                tint: .primary,
                animatesOnAppear: animatesOnAppear
            )
            .lineLimit(1)
            .minimumScaleFactor(0.75)

            if let sparkline, sparkline.count >= 2 {
                LGSparkline(values: sparkline, tint: resolvedTint, highlightsLast: true)
                    .frame(height: 30)
            }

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

        Group {
            if usesOpticalGlass {
                if radiusResolution.explicitOverride != nil {
                    cardBody.background {
                        Color.clear.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint, elevated: isHovered)
                            .environment(\.lgComponentConfig, cardConfig)
                    }
                } else {
                    cardBody.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint, elevated: isHovered)
                }
            } else if let customRadius = radiusResolution.explicitOverride {
                let solidConfig: LGComponentConfig = {
                    var next = config
                    next.corners = .standard
                    return next
                }()
                cardBody.background {
                    Color.clear.lgSolidSurface(surfaceLevel, radius: customRadius)
                        .environment(\.lgComponentConfig, solidConfig)
                }
            } else {
                cardBody.lgSolidSurface(surfaceLevel, radius: LG.Radius.md)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.30 : 0.78),
                            Color.clear,
                        ],
                        startPoint: .top,
                        endPoint: .center
                    ),
                    lineWidth: config.borderWidth(0.8)
                )
                .opacity(isHovered ? 1 : 0)
                .allowsHitTesting(false)
        }
        .offset(y: isHovered && allowsMotion ? -1.5 : 0)
        .animation(hoverAnimation, value: isHovered)
        .onHover { next in
            if next {
                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                if !isHovered { isHovered = true }
            } else if isHovered {
                isHovered = false
            }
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
    public var animatesOnAppear: Bool

    @State private var appeared = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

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
        indicatorStyle: IndicatorStyle = .endCap,
        animatesOnAppear: Bool = false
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
        self.animatesOnAppear = animatesOnAppear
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
        return theme.accent
    }

    private var resolvedValueText: String {
        if let valueText { return valueText }
        if range == 0...1 {
            return "\(Int((progress * 100).rounded()))%"
        }
        return LGRollingNumber.format(value, precision: abs(value.truncatingRemainder(dividingBy: 1)) < 0.01 ? 0 : 1)
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var resolvedAnimation: Animation? {
        guard allowsMotion else { return nil }
        let scale = overrides.resolvedAnimationScale()
        return .spring(
            response: max(0.32, config.motion.response * 1.6) * scale,
            dampingFraction: max(0.76, config.motion.damping)
        )
    }

    /// Maps gradient stops cleanly along `startAngle...endAngle` with the wrap seam centered in the empty gap
    /// so rounded end-caps never bleed the opposite endpoint color.
    private func arcAngularGradient(center: CGPoint, frameSize: CGSize) -> AngularGradient {
        let clampedSweep = min(360, max(1, sweepDegrees))
        let halfGap = (360.0 - clampedSweep) * 0.5
        let gradientStart = Angle.degrees(startAngle.degrees - halfGap)
        let gradientEnd = Angle.degrees(gradientStart.degrees + 360.0)
        let mappedStops: [Gradient.Stop]
        if let stops, stops.count >= 2 {
            let sorted = stops.sorted { $0.fraction < $1.fraction }
            mappedStops = sorted.map { stop in
                let loc = (halfGap + stop.fraction * clampedSweep) / 360.0
                return Gradient.Stop(color: stop.color, location: min(1, max(0, loc)))
            }
        } else {
            let startLoc = halfGap / 360.0
            let endLoc = (halfGap + clampedSweep) / 360.0
            let isDefaultAccent = (stops == nil || stops?.isEmpty == true) && tint == nil && overrides.tint == nil
            mappedStops = [
                Gradient.Stop(color: isDefaultAccent ? theme.accentSecondary : activeColor.opacity(0.80), location: startLoc),
                Gradient.Stop(color: isDefaultAccent ? theme.accent : activeColor, location: endLoc),
            ]
        }
        return AngularGradient(
            gradient: Gradient(stops: mappedStops),
            center: UnitPoint(
                x: frameSize.width > 0 ? center.x / frameSize.width : 0.5,
                y: frameSize.height > 0 ? center.y / frameSize.height : 0.5
            ),
            startAngle: gradientStart,
            endAngle: gradientEnd
        )
    }

    public var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark
        let radius = (size - lineWidth) / 2
        let isSemicircle = sweepDegrees <= 185
        let frameHeight: CGFloat = isSemicircle ? (radius + lineWidth + 14) : size
        let arcCenter = CGPoint(x: size / 2, y: isSemicircle ? (radius + lineWidth / 2 + 2) : size / 2)
        let displayedProgress = (!animatesOnAppear || appeared || !allowsMotion) ? progress : 0
        let currentAngle = LGGaugeMath.angle(for: displayedProgress, start: startAngle, end: endAngle)
        let trackEndAngle = Angle.degrees(startAngle.degrees + sweepDegrees)
        let frameSize = CGSize(width: size, height: frameHeight)

        ZStack {
            // Background track
            LGArcShape(center: arcCenter, radius: radius, startAngle: startAngle, endAngle: trackEndAngle)
                .stroke(
                    usesGlass
                        ? Color.primary.opacity(isDark ? 0.13 : 0.08)
                        : Color.primary.opacity(isDark ? 0.16 : 0.11),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

            // Active progress arc
            if usesGlass {
                LGArcShape(center: arcCenter, radius: radius, startAngle: startAngle, endAngle: currentAngle)
                    .stroke(
                        arcAngularGradient(center: arcCenter, frameSize: frameSize),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .shadow(color: activeColor.opacity(0.34 * config.shadowIntensity), radius: 6, y: 1)
                    .opacity(displayedProgress > 0.001 ? 1 : 0)
            } else {
                LGArcShape(center: arcCenter, radius: radius, startAngle: startAngle, endAngle: currentAngle)
                    .stroke(
                        activeColor,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .opacity(displayedProgress > 0.001 ? 1 : 0)
            }

            // Optional radial tick marks
            if showsTicks {
                Canvas { context, _ in
                    let innerR = radius - lineWidth * 0.84
                    let outerR = radius - lineWidth * 0.56
                    for idx in 0..<tickCount {
                        let frac = Double(idx) / Double(tickCount - 1)
                        let rad = LGGaugeMath.angle(for: frac, start: startAngle, end: endAngle).radians
                        let p1 = CGPoint(x: arcCenter.x + CGFloat(cos(rad)) * innerR, y: arcCenter.y + CGFloat(sin(rad)) * innerR)
                        let p2 = CGPoint(x: arcCenter.x + CGFloat(cos(rad)) * outerR, y: arcCenter.y + CGFloat(sin(rad)) * outerR)
                        var tickPath = Path()
                        tickPath.move(to: p1)
                        tickPath.addLine(to: p2)
                        context.stroke(
                            tickPath,
                            with: .color(Color.primary.opacity(frac <= displayedProgress ? 0.58 : 0.22)),
                            lineWidth: idx == 0 || idx == tickCount - 1 ? 1.5 : 1.0
                        )
                    }
                }
                .allowsHitTesting(false)
            }

            // Outer-band pointer needle (never crosses center readout or collides with end-cap dot)
            if indicatorStyle == .needle || indicatorStyle == .both {
                let innerR = max(lineWidth * 0.8, radius - lineWidth * 1.15)
                let outerR = indicatorStyle == .both ? max(innerR + 4, radius - lineWidth * 0.55) : radius
                let needleShape = LGGaugeNeedleShape(
                    center: arcCenter,
                    innerRadius: innerR,
                    outerRadius: outerR,
                    angle: currentAngle,
                    halfWidth: max(2.0, lineWidth * 0.18)
                )
                if usesGlass {
                    needleShape
                        .fill(activeColor)
                        .overlay {
                            needleShape.stroke(Color.white.opacity(isDark ? 0.72 : 0.92), lineWidth: 1.2)
                        }
                        .shadow(color: Color.black.opacity(0.14 * config.shadowIntensity), radius: 2, y: 1)
                        .allowsHitTesting(false)
                } else {
                    needleShape
                        .fill(activeColor)
                        .overlay {
                            needleShape.stroke(theme.windowBase, lineWidth: 1.2)
                        }
                        .allowsHitTesting(false)
                }
            }

            // Minimal end-cap dot indicator riding cleanly along the circular arc
            if indicatorStyle == .endCap || indicatorStyle == .both {
                let dotRadius = max(3, lineWidth * 0.30)
                let capShape = LGGaugeEndCapShape(center: arcCenter, radius: radius, angle: currentAngle, dotRadius: dotRadius)
                if usesGlass {
                    capShape
                        .fill(Color.white)
                        .overlay {
                            capShape.stroke(activeColor, lineWidth: 2)
                        }
                        .shadow(color: Color.black.opacity(0.14 * config.shadowIntensity), radius: 2, y: 1)
                        .opacity(displayedProgress > 0.005 ? 1 : 0)
                        .allowsHitTesting(false)
                } else {
                    capShape
                        .fill(Color.white)
                        .overlay {
                            capShape.stroke(activeColor, lineWidth: 2)
                        }
                        .opacity(displayedProgress > 0.005 ? 1 : 0)
                        .allowsHitTesting(false)
                }
            }

            // Center metric readout unobstructed inside the dial
            VStack(spacing: 2) {
                Text(resolvedValueText)
                    .font(.system(size: config.scaledFont(size * 0.18), weight: .semibold, design: config.fontDesign == .default ? .rounded : config.fontDesign).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(allowsMotion ? .numericText(value: value) : .identity)
                    .animation(resolvedAnimation, value: value)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let label, !label.isEmpty {
                    Text(label)
                        .font(.system(size: config.scaledFont(max(10, size * 0.088)), weight: .medium, design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, lineWidth + 10)
            .offset(y: isSemicircle ? 10 : 2)
        }
        .frame(width: size, height: frameHeight)
        .animation(resolvedAnimation, value: displayedProgress)
        .onAppear {
            guard animatesOnAppear, !appeared else { return }
            if allowsMotion {
                withAnimation(resolvedAnimation) {
                    appeared = true
                }
            } else {
                appeared = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label ?? LGStrings.text("lg.kit.gauge.label", defaultValue: "仪表读数"))
        .accessibilityValue(resolvedValueText)
    }
}

private struct LGArcShape: Shape {
    var center: CGPoint
    var radius: CGFloat
    var startAngle: Angle
    var endAngle: Angle

    var animatableData: Double {
        get { endAngle.degrees }
        set { endAngle = .degrees(newValue) }
    }

    func path(in rect: CGRect) -> Path {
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

private struct LGGaugeEndCapShape: Shape {
    var center: CGPoint
    var radius: CGFloat
    var angle: Angle
    var dotRadius: CGFloat

    var animatableData: Double {
        get { angle.degrees }
        set { angle = .degrees(newValue) }
    }

    func path(in rect: CGRect) -> Path {
        let rad = angle.radians
        let tip = CGPoint(
            x: center.x + CGFloat(cos(rad)) * radius,
            y: center.y + CGFloat(sin(rad)) * radius
        )
        return Path(ellipseIn: CGRect(
            x: tip.x - dotRadius,
            y: tip.y - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        ))
    }
}

/// Outer-band radial pointer needle riding along the ring perimeter so center readouts stay unobstructed.
private struct LGGaugeNeedleShape: Shape {
    var center: CGPoint
    var innerRadius: CGFloat
    var outerRadius: CGFloat
    var angle: Angle
    var halfWidth: CGFloat

    var animatableData: Double {
        get { angle.degrees }
        set { angle = .degrees(newValue) }
    }

    func path(in rect: CGRect) -> Path {
        let rad = angle.radians
        let dx = CGFloat(cos(rad))
        let dy = CGFloat(sin(rad))
        let px = -dy
        let py = dx

        let tip = CGPoint(x: center.x + dx * outerRadius, y: center.y + dy * outerRadius)
        let baseCenter = CGPoint(x: center.x + dx * innerRadius, y: center.y + dy * innerRadius)
        let baseLeft = CGPoint(x: baseCenter.x + px * halfWidth, y: baseCenter.y + py * halfWidth)
        let baseRight = CGPoint(x: baseCenter.x - px * halfWidth, y: baseCenter.y - py * halfWidth)

        var path = Path()
        path.move(to: tip)
        path.addLine(to: baseLeft)
        path.addQuadCurve(
            to: baseRight,
            control: CGPoint(
                x: baseCenter.x - dx * halfWidth * 0.9,
                y: baseCenter.y - dy * halfWidth * 0.9
            )
        )
        path.closeSubpath()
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
    public var animatesOnAppear: Bool

    @State private var appeared = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        rings: [LGActivityRingItem],
        size: CGFloat = 112,
        ringWidth: CGFloat? = nil,
        ringSpacing: CGFloat = 3,
        showsLegend: Bool = false,
        animatesOnAppear: Bool = false
    ) {
        self.rings = rings
        self.size = max(48, size)
        self.ringWidth = ringWidth
        self.ringSpacing = max(1, ringSpacing)
        self.showsLegend = showsLegend
        self.animatesOnAppear = animatesOnAppear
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
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark

        HStack(spacing: LG.Space.md) {
            ZStack {
                ForEach(Array(rings.enumerated()), id: \.element.id) { index, ring in
                    let inset = CGFloat(index) * (strokeW + ringSpacing)
                    let diameter = max(strokeW * 2, size - inset * 2)
                    singleRing(ring, diameter: diameter, strokeWidth: strokeW, usesGlass: usesGlass, isDark: isDark)
                }
            }
            .frame(width: size, height: size)

            if showsLegend {
                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    ForEach(rings) { ring in
                        let pct = Int((LGActivityRingMath.sanitizedProgress(ring.progress) * 100).rounded())
                        HStack(spacing: 6) {
                            if usesGlass {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [ring.startColor, ring.endColor],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 8, height: 8)
                            } else {
                                Circle()
                                    .fill(ring.startColor)
                                    .frame(width: 8, height: 8)
                            }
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
            guard animatesOnAppear, !appeared else { return }
            if reduceMotion || config.motion == .instant || overrides.resolvedAnimationScale() == 0 {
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
    private func singleRing(
        _ ring: LGActivityRingItem,
        diameter: CGFloat,
        strokeWidth: CGFloat,
        usesGlass: Bool,
        isDark: Bool
    ) -> some View {
        let raw = (!animatesOnAppear || appeared || reduceMotion || config.motion == .instant || overrides.resolvedAnimationScale() == 0)
            ? LGActivityRingMath.sanitizedProgress(ring.progress)
            : 0
        let clampedFirstLap = min(1.0, raw)
        let overflowing = LGActivityRingMath.isOverflowing(raw)
        let overflowTip = overflowing ? LGActivityRingMath.remainderFraction(for: raw) : 0
        let midDiameter = diameter - strokeWidth
        let radius = midDiameter / 2
        let gradient = AngularGradient(
            gradient: Gradient(stops: [
                .init(color: ring.startColor, location: 0.0),
                .init(color: ring.endColor, location: 0.72),
                .init(color: ring.endColor, location: 0.94),
                .init(color: ring.startColor, location: 1.0),
            ]),
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )

        ZStack {
            if usesGlass {
                // Clean single-stroke quiet translucent ring track
                Circle()
                    .stroke(ring.startColor.opacity(isDark ? 0.18 : 0.13), lineWidth: strokeWidth)

                // Pure single-stroke smooth aurora angular gradient ring + soft diffused glow
                if clampedFirstLap > 0.001 {
                    Circle()
                        .trim(from: 0, to: clampedFirstLap)
                        .stroke(gradient, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: ring.endColor.opacity(0.34 * config.shadowIntensity), radius: 6, y: 1)
                }

                if overflowing {
                    let tailStart = max(0, overflowTip - 0.18)
                    let tipAngle = Angle.degrees(-90 + overflowTip * 360)
                    Circle()
                        .trim(from: tailStart, to: overflowTip)
                        .stroke(ring.endColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: .black.opacity(0.22 * config.shadowIntensity), radius: 3, x: 0, y: 0)

                    Circle()
                        .fill(ring.endColor)
                        .frame(width: strokeWidth, height: strokeWidth)
                        .shadow(color: ring.endColor.opacity(0.32 * config.shadowIntensity), radius: 3, x: 0, y: 0)
                        .offset(
                            x: CGFloat(cos(tipAngle.radians)) * radius,
                            y: CGFloat(sin(tipAngle.radians)) * radius
                        )
                }
            } else {
                // Flat neutral track + single-color solid ring (zero gradient, zero glow)
                Circle()
                    .stroke(Color.primary.opacity(isDark ? 0.16 : 0.11), lineWidth: strokeWidth)

                if clampedFirstLap > 0.001 {
                    Circle()
                        .trim(from: 0, to: clampedFirstLap)
                        .stroke(ring.startColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }

                if overflowing {
                    let tailStart = max(0, overflowTip - 0.18)
                    let tipAngle = Angle.degrees(-90 + overflowTip * 360)
                    Circle()
                        .trim(from: tailStart, to: overflowTip)
                        .stroke(ring.endColor, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))

                    Circle()
                        .fill(ring.endColor)
                        .overlay {
                            Circle().strokeBorder(theme.windowBase.opacity(0.45), lineWidth: config.borderWidth(0.6))
                        }
                        .frame(width: strokeWidth, height: strokeWidth)
                        .offset(
                            x: CGFloat(cos(tipAngle.radians)) * radius,
                            y: CGFloat(sin(tipAngle.radians)) * radius
                        )
                }
            }

            if let systemImage = ring.systemImage, strokeWidth >= 9 {
                Image(systemName: systemImage)
                    .font(.system(size: max(6, strokeWidth * 0.55), weight: .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .offset(y: -radius)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: midDiameter, height: midDiameter)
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

    #if !os(macOS)
    @State private var pulseActive = false
    #endif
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
                            #if os(macOS)
                            LGPulseHaloLayerView(
                                color: resolvedTint,
                                duration: 1.4 * overrides.resolvedAnimationScale()
                            )
                            .frame(width: dot ? 10 : 18, height: dot ? 10 : 18)
                            #else
                            Circle()
                                .fill(resolvedTint.opacity(pulseActive ? 0 : 0.42))
                                .frame(width: dot ? 10 : 18, height: dot ? 10 : 18)
                                .scaleEffect(pulseActive ? 2.1 : 1.0)
                                .onAppear {
                                    withAnimation(.easeOut(duration: 1.4 * overrides.resolvedAnimationScale()).repeatForever(autoreverses: false)) {
                                        pulseActive = true
                                    }
                                }
                            #endif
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

#if os(macOS)
/// CoreAnimation-backed pulse ring executing entirely on WindowServer's GPU Render Server
/// so continuous badge pulses incur zero main-thread SwiftUI layout/body invalidation.
private struct LGPulseHaloLayerView: NSViewRepresentable {
    let color: Color
    let duration: CFTimeInterval

    final class PulseView: NSView {
        private let haloLayer = CAShapeLayer()
        private var currentColor: NSColor?
        private var currentDuration: CFTimeInterval = 0
        private var lastBounds: CGRect = .zero

        override init(frame frameRect: NSRect) {
            super.init(frame: frameRect)
            let rootLayer = CALayer()
            rootLayer.masksToBounds = false
            haloLayer.opacity = 0
            haloLayer.actions = [
                "position": NSNull(),
                "bounds": NSNull(),
                "path": NSNull(),
                "fillColor": NSNull(),
            ]
            rootLayer.addSublayer(haloLayer)
            self.layer = rootLayer
            self.wantsLayer = true
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func layout() {
            super.layout()
            updateGeometryIfNeeded()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if window != nil {
                applyFillColor()
                if haloLayer.animation(forKey: "lg.badge.pulse") == nil, currentDuration > 0 {
                    restartAnimation()
                }
            } else {
                haloLayer.removeAnimation(forKey: "lg.badge.pulse")
            }
        }

        override func viewDidChangeEffectiveAppearance() {
            super.viewDidChangeEffectiveAppearance()
            applyFillColor()
        }

        func configure(color: NSColor, duration: CFTimeInterval) {
            let safeDuration = max(0.2, duration)
            let colorChanged = currentColor != color
            let durationChanged = abs(currentDuration - safeDuration) > 0.001
            currentColor = color
            currentDuration = safeDuration
            updateGeometryIfNeeded()
            if colorChanged {
                applyFillColor()
            }
            if window != nil, (durationChanged || haloLayer.animation(forKey: "lg.badge.pulse") == nil) {
                restartAnimation()
            }
        }

        private func applyFillColor() {
            guard let color = currentColor else { return }
            effectiveAppearance.performAsCurrentDrawingAppearance {
                self.haloLayer.fillColor = color.cgColor
            }
        }

        private func updateGeometryIfNeeded() {
            guard bounds != lastBounds, bounds.width > 0, bounds.height > 0 else { return }
            lastBounds = bounds
            let rect = CGRect(origin: .zero, size: bounds.size)
            haloLayer.bounds = rect
            haloLayer.position = CGPoint(x: bounds.midX, y: bounds.midY)
            haloLayer.path = CGPath(ellipseIn: rect, transform: nil)
        }

        private func restartAnimation() {
            haloLayer.removeAnimation(forKey: "lg.badge.pulse")

            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 1.0
            scale.toValue = 2.1

            let opacity = CABasicAnimation(keyPath: "opacity")
            opacity.fromValue = 0.42
            opacity.toValue = 0.0

            let group = CAAnimationGroup()
            group.animations = [scale, opacity]
            group.duration = currentDuration
            group.repeatCount = .infinity
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            group.isRemovedOnCompletion = false

            haloLayer.add(group, forKey: "lg.badge.pulse")
        }
    }

    func makeNSView(context: Context) -> PulseView {
        let view = PulseView()
        view.configure(color: NSColor(color), duration: duration)
        return view
    }

    func updateNSView(_ nsView: PulseView, context: Context) {
        nsView.configure(color: NSColor(color), duration: duration)
    }
}
#endif
