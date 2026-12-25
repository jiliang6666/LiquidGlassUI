import Foundation
import LiquidGlassCore
import Observation
import SwiftUI

// MARK: - Chart Palette & Dual-Channel Encoding

/// Perceptually separated 8-color chart palette with light, dark, and increased-contrast variants.
///
/// Hue angles are spaced around the perceptual color wheel so adjacent series maintain >= 3:1
/// visual contrast against solid content surfaces without relying on color alone.
public enum LGChartPalette {
    /// Returns the 8 perceptually separated colors tuned for the active appearance.
    public static func colors(for scheme: ColorScheme, highContrast: Bool = false) -> [Color] {
        if scheme == .dark {
            if highContrast {
                return [
                    Color(red: 0.42, green: 0.72, blue: 1.00), // Azure
                    Color(red: 0.34, green: 0.90, blue: 0.64), // Emerald
                    Color(red: 1.00, green: 0.74, blue: 0.32), // Amber
                    Color(red: 0.80, green: 0.56, blue: 1.00), // Violet
                    Color(red: 1.00, green: 0.48, blue: 0.54), // Coral
                    Color(red: 0.32, green: 0.88, blue: 0.92), // Cyan
                    Color(red: 1.00, green: 0.58, blue: 0.82), // Magenta
                    Color(red: 0.76, green: 0.88, blue: 0.36), // Lime
                ]
            }
            return [
                Color(red: 0.36, green: 0.66, blue: 0.98), // Azure
                Color(red: 0.28, green: 0.82, blue: 0.58), // Emerald
                Color(red: 0.96, green: 0.68, blue: 0.28), // Amber
                Color(red: 0.74, green: 0.50, blue: 0.98), // Violet
                Color(red: 0.96, green: 0.44, blue: 0.50), // Coral
                Color(red: 0.26, green: 0.80, blue: 0.86), // Cyan
                Color(red: 0.95, green: 0.52, blue: 0.76), // Magenta
                Color(red: 0.68, green: 0.80, blue: 0.34), // Lime
            ]
        } else {
            if highContrast {
                return [
                    Color(red: 0.04, green: 0.38, blue: 0.82), // Deep Azure
                    Color(red: 0.05, green: 0.52, blue: 0.32), // Deep Emerald
                    Color(red: 0.78, green: 0.44, blue: 0.02), // Deep Amber
                    Color(red: 0.46, green: 0.22, blue: 0.78), // Deep Violet
                    Color(red: 0.80, green: 0.16, blue: 0.24), // Deep Coral
                    Color(red: 0.02, green: 0.48, blue: 0.56), // Deep Teal
                    Color(red: 0.74, green: 0.16, blue: 0.48), // Deep Magenta
                    Color(red: 0.36, green: 0.50, blue: 0.06), // Deep Olive
                ]
            }
            return [
                Color(red: 0.12, green: 0.48, blue: 0.92), // Azure
                Color(red: 0.11, green: 0.64, blue: 0.43), // Emerald
                Color(red: 0.88, green: 0.54, blue: 0.10), // Amber
                Color(red: 0.55, green: 0.32, blue: 0.86), // Violet
                Color(red: 0.86, green: 0.26, blue: 0.33), // Coral
                Color(red: 0.06, green: 0.60, blue: 0.68), // Teal
                Color(red: 0.82, green: 0.28, blue: 0.58), // Magenta
                Color(red: 0.48, green: 0.62, blue: 0.14), // Olive
            ]
        }
    }

    /// Returns the palette color at `index`, wrapping cleanly modulo 8.
    public static func color(at index: Int, scheme: ColorScheme, highContrast: Bool = false) -> Color {
        let list = colors(for: scheme, highContrast: highContrast)
        guard !list.isEmpty else { return .accentColor }
        let safeIndex = ((index % list.count) + list.count) % list.count
        return list[safeIndex]
    }

    /// Returns 8 theme-harmonized mineral/glass chart colors derived purely from the active `LGThemeTokens`.
    public static func colors(for scheme: ColorScheme, theme: LGThemeTokens, highContrast: Bool = false) -> [Color] {
        if highContrast {
            let minimum = 4.5
            let bg = theme.resolved.windowBase
            let r = theme.resolved
            let raw = [r.accent, r.accentSecondary, r.chartTertiary, r.chartQuaternary, r.highlight, r.success, r.info, r.danger]
            return raw.map { $0.adjustedForContrast(against: bg, minimum: minimum).color }
        }
        return theme.chartSeriesColors
    }

    /// Returns the theme-harmonized palette color at `index`, wrapping cleanly modulo 8.
    public static func color(at index: Int, scheme: ColorScheme, theme: LGThemeTokens, highContrast: Bool = false) -> Color {
        let list = colors(for: scheme, theme: theme, highContrast: highContrast)
        guard !list.isEmpty else { return theme.accent }
        let safeIndex = ((index % list.count) + list.count) % list.count
        return list[safeIndex]
    }
}

/// Monochromatic hue choices for `LGHeatMap` continuous luminance ramps.
public enum LGChartHeatTone: String, CaseIterable, Sendable {
    case blue
    case green
    case amber
    case red
    case purple

    /// Base accent color for this tone.
    public func baseColor(for scheme: ColorScheme) -> Color {
        switch self {
        case .blue:
            scheme == .dark ? Color(red: 0.34, green: 0.65, blue: 0.98) : Color(red: 0.10, green: 0.46, blue: 0.90)
        case .green:
            scheme == .dark ? Color(red: 0.26, green: 0.82, blue: 0.56) : Color(red: 0.09, green: 0.60, blue: 0.38)
        case .amber:
            scheme == .dark ? Color(red: 0.96, green: 0.68, blue: 0.24) : Color(red: 0.86, green: 0.50, blue: 0.06)
        case .red:
            scheme == .dark ? Color(red: 0.96, green: 0.42, blue: 0.46) : Color(red: 0.84, green: 0.22, blue: 0.28)
        case .purple:
            scheme == .dark ? Color(red: 0.74, green: 0.48, blue: 0.98) : Color(red: 0.52, green: 0.28, blue: 0.84)
        }
    }

    /// 6-step monochromatic luminance ramp from low to high intensity (never rainbow).
    public func rampColor(normalized t: Double, scheme: ColorScheme, highContrast: Bool = false) -> Color {
        let clamped = min(max(t.isFinite ? t : 0, 0), 1)
        let base = baseColor(for: scheme)
        let minOpacity = scheme == .dark ? (highContrast ? 0.16 : 0.12) : (highContrast ? 0.14 : 0.09)
        let maxOpacity = highContrast ? 1.0 : 0.94
        return base.opacity(minOpacity + clamped * (maxOpacity - minOpacity))
    }
}

/// Line dash pattern used as a secondary non-color channel in multi-series charts.
public enum LGChartDashStyle: String, CaseIterable, Sendable {
    case solid
    case dashed
    case dotted
    case dashDot
    case longDash

    public var dashPattern: [CGFloat] {
        switch self {
        case .solid: []
        case .dashed: [6, 4]
        case .dotted: [2, 3.5]
        case .dashDot: [8, 3.5, 2, 3.5]
        case .longDash: [11, 4.5]
        }
    }

    public static func defaultForSeries(at index: Int) -> LGChartDashStyle {
        let order: [LGChartDashStyle] = [.solid, .dashed, .dashDot, .dotted, .longDash]
        let safe = ((index % order.count) + order.count) % order.count
        return order[safe]
    }
}

/// Point symbol geometry used as a secondary non-color channel for color-blind safety.
public enum LGChartSymbolShape: String, CaseIterable, Sendable {
    case circle
    case square
    case triangle
    case diamond
    case ring
    case cross

    public static func defaultForSeries(at index: Int) -> LGChartSymbolShape {
        let order: [LGChartSymbolShape] = [.circle, .square, .triangle, .diamond, .ring, .cross]
        let safe = ((index % order.count) + order.count) % order.count
        return order[safe]
    }

    /// Constructs the symbol path centered at `center` with outer `radius`.
    public func path(centeredAt center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        let r = max(1, radius)
        switch self {
        case .circle, .ring:
            path.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        case .square:
            let s = r * 1.72
            path.addRoundedRect(
                in: CGRect(x: center.x - s / 2, y: center.y - s / 2, width: s, height: s),
                cornerSize: CGSize(width: max(1, r * 0.35), height: max(1, r * 0.35))
            )
        case .triangle:
            path.move(to: CGPoint(x: center.x, y: center.y - r * 1.15))
            path.addLine(to: CGPoint(x: center.x + r * 1.05, y: center.y + r * 0.85))
            path.addLine(to: CGPoint(x: center.x - r * 1.05, y: center.y + r * 0.85))
            path.closeSubpath()
        case .diamond:
            path.move(to: CGPoint(x: center.x, y: center.y - r * 1.15))
            path.addLine(to: CGPoint(x: center.x + r * 1.15, y: center.y))
            path.addLine(to: CGPoint(x: center.x, y: center.y + r * 1.15))
            path.addLine(to: CGPoint(x: center.x - r * 1.15, y: center.y))
            path.closeSubpath()
        case .cross:
            let arm = r * 0.95
            path.move(to: CGPoint(x: center.x - arm, y: center.y - arm))
            path.addLine(to: CGPoint(x: center.x + arm, y: center.y + arm))
            path.move(to: CGPoint(x: center.x + arm, y: center.y - arm))
            path.addLine(to: CGPoint(x: center.x - arm, y: center.y + arm))
        }
        return path
    }
}

/// Complete dual-channel visual style for a chart series (color + dash + symbol).
public struct LGChartSeriesStyle: Sendable {
    public let color: Color
    public let dash: LGChartDashStyle
    public let symbol: LGChartSymbolShape

    public init(
        color: Color,
        dash: LGChartDashStyle = .solid,
        symbol: LGChartSymbolShape = .circle
    ) {
        self.color = color
        self.dash = dash
        self.symbol = symbol
    }

    public static func resolved(
        at index: Int,
        overrideColor: Color? = nil,
        overrideDash: LGChartDashStyle? = nil,
        overrideSymbol: LGChartSymbolShape? = nil,
        scheme: ColorScheme,
        theme: LGThemeTokens? = nil,
        highContrast: Bool = false,
        enableDashChannel: Bool = true
    ) -> LGChartSeriesStyle {
        let color = overrideColor ?? (
            theme.map { LGChartPalette.color(at: index, scheme: scheme, theme: $0, highContrast: highContrast) }
                ?? LGChartPalette.color(at: index, scheme: scheme, highContrast: highContrast)
        )
        let dash = overrideDash ?? (enableDashChannel ? LGChartDashStyle.defaultForSeries(at: index) : .solid)
        let symbol = overrideSymbol ?? LGChartSymbolShape.defaultForSeries(at: index)
        return LGChartSeriesStyle(color: color, dash: dash, symbol: symbol)
    }
}

// MARK: - Chart Configuration Enums & Models

/// Placement of the numeric Y-axis. Defaults to `.trailing` so the plot's leading edge aligns
/// cleanly with titles and surrounding views.
public enum LGChartAxisPosition: String, CaseIterable, Sendable {
    case trailing
    case leading
    case hidden
}

/// Interpolation curve style for continuous line and area charts.
public enum LGChartCurveStyle: String, CaseIterable, Sendable {
    case monotone
    case linear
    case step
}

/// Primary layout axis for bar, range-bar, and box-plot charts.
public enum LGChartOrientation: String, CaseIterable, Sendable {
    case vertical
    case horizontal
}

/// Reference threshold or annotation rule line overlaid on a chart plot area.
public struct LGChartReferenceLine: Identifiable, Sendable {
    public let id: String
    public let value: Double
    public let label: String?
    public let color: Color?
    public let dash: LGChartDashStyle

    public init(
        id: String? = nil,
        value: Double,
        label: String? = nil,
        color: Color? = nil,
        dash: LGChartDashStyle = .dashed
    ) {
        self.id = id ?? (label ?? "ref-\(value)")
        self.value = value
        self.label = label
        self.color = color
        self.dash = dash
    }
}

/// Shaded threshold band spanning `[lower, upper]` along the value axis.
public struct LGChartThresholdBand: Identifiable, Sendable {
    public let id: String
    public let lower: Double
    public let upper: Double
    public let label: String?
    public let color: Color?

    public init(
        id: String? = nil,
        lower: Double,
        upper: Double,
        label: String? = nil,
        color: Color? = nil
    ) {
        self.id = id ?? (label ?? "band-\(lower)-\(upper)")
        self.lower = min(lower, upper)
        self.upper = max(lower, upper)
        self.label = label
        self.color = color
    }
}

/// Single labeled value datum used across `LGBarChart` and `LGDonutChart`.
public struct LGChartDataPoint: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let value: Double
    public var color: Color?

    public init(id: String? = nil, label: String, value: Double, color: Color? = nil) {
        self.id = id ?? label
        self.label = label
        self.value = value
        self.color = color
    }
}

/// Single step item for `LGWaterfallChart`.
public struct LGWaterfallItem: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let value: Double
    public let isTotal: Bool
    public let color: Color?

    public init(
        id: String? = nil,
        label: String,
        value: Double,
        isTotal: Bool = false,
        color: Color? = nil
    ) {
        self.id = id ?? label
        self.label = label
        self.value = value
        self.isTotal = isTotal
        self.color = color
    }
}

// MARK: - Chart Math Engine

/// Pure math helpers for chart scales, curves, statistical summaries, binning, and navigation.
public enum LGChartMath {
    public struct AxisScale: Equatable, Sendable {
        public let minValue: Double
        public let maxValue: Double
        public let ticks: [Double]

        public init(minValue: Double, maxValue: Double, ticks: [Double]) {
            self.minValue = minValue
            self.maxValue = maxValue
            self.ticks = ticks
        }
    }

    public struct HistogramBin: Identifiable, Equatable, Sendable {
        public let id: Int
        public let index: Int
        public let lowerBound: Double
        public let upperBound: Double
        public let count: Int
        public let frequency: Double
        public let density: Double

        public init(
            index: Int,
            lowerBound: Double,
            upperBound: Double,
            count: Int,
            frequency: Double,
            density: Double
        ) {
            self.id = index
            self.index = index
            self.lowerBound = lowerBound
            self.upperBound = upperBound
            self.count = count
            self.frequency = frequency
            self.density = density
        }
    }

    public struct BoxPlotStats: Equatable, Sendable {
        public let count: Int
        public let min: Double
        public let q1: Double
        public let median: Double
        public let q3: Double
        public let max: Double
        public let mean: Double
        public let iqr: Double
        public let lowerWhisker: Double
        public let upperWhisker: Double
        public let outliers: [Double]

        public init(
            count: Int,
            min: Double,
            q1: Double,
            median: Double,
            q3: Double,
            max: Double,
            mean: Double,
            iqr: Double,
            lowerWhisker: Double,
            upperWhisker: Double,
            outliers: [Double]
        ) {
            self.count = count
            self.min = min
            self.q1 = q1
            self.median = median
            self.q3 = q3
            self.max = max
            self.mean = mean
            self.iqr = iqr
            self.lowerWhisker = lowerWhisker
            self.upperWhisker = upperWhisker
            self.outliers = outliers
        }
    }

    public struct WaterfallStep: Identifiable, Equatable, Sendable {
        public let id: String
        public let index: Int
        public let label: String
        public let delta: Double
        public let start: Double
        public let end: Double
        public let isTotal: Bool
        public let isPositive: Bool

        public init(
            id: String,
            index: Int,
            label: String,
            delta: Double,
            start: Double,
            end: Double,
            isTotal: Bool,
            isPositive: Bool
        ) {
            self.id = id
            self.index = index
            self.label = label
            self.delta = delta
            self.start = start
            self.end = end
            self.isTotal = isTotal
            self.isPositive = isPositive
        }
    }

    public struct LinearRegression: Equatable, Sendable {
        public let slope: Double
        public let intercept: Double
        public let rSquared: Double

        public func evaluate(at x: Double) -> Double {
            slope * x + intercept
        }
    }

    /// Computes clean axis bounds and familiar 1/2/5 × 10^n ticks for any set of values.
    public static func niceScale(for values: [Double], tickCount: Int = 4, includeZero: Bool = true) -> AxisScale {
        let count = max(2, tickCount)
        let finite = values.filter(\.isFinite)
        guard let rawMin = finite.min(), let rawMax = finite.max() else {
            return AxisScale(minValue: 0, maxValue: 1, ticks: [0, 0.5, 1])
        }
        var lower = includeZero ? min(0, rawMin) : rawMin
        var upper = includeZero ? max(0, rawMax) : rawMax
        let magnitude = max(abs(lower), abs(upper))
        let zeroSpanThreshold = max(1e-12, magnitude * 1e-9)
        if abs(upper - lower) <= zeroSpanThreshold {
            if includeZero && lower == 0 {
                upper = 1
            } else {
                let pad = abs(lower) > 1e-12 ? abs(lower) * 0.1 : 0.5
                lower -= pad
                upper += pad
            }
        }
        let span = upper - lower
        guard span.isFinite, span > 0 else {
            // Overflow guard when bounds approach ±Double.greatestFiniteMagnitude
            let mid = lower * 0.5 + upper * 0.5
            return AxisScale(minValue: lower, maxValue: upper, ticks: [lower, mid, upper])
        }
        let roughStep = span / Double(count - 1)
        let power = pow(10.0, floor(log10(roughStep)))
        guard power.isFinite, power > 0 else {
            return AxisScale(minValue: lower, maxValue: upper, ticks: [lower, upper])
        }
        let fraction = roughStep / power
        let niceFraction: Double
        if fraction <= 1 {
            niceFraction = 1
        } else if fraction <= 2 {
            niceFraction = 2
        } else if fraction <= 5 {
            niceFraction = 5
        } else {
            niceFraction = 10
        }
        let step = niceFraction * power
        guard step.isFinite, step > 0 else {
            return AxisScale(minValue: lower, maxValue: upper, ticks: [lower, upper])
        }
        let nextLower = floor(lower / step) * step
        let nextUpper = ceil(upper / step) * step
        if nextLower.isFinite && nextUpper.isFinite && (nextUpper - nextLower).isFinite {
            lower = nextLower
            upper = nextUpper
        }
        let rawTickCount = ((upper - lower) / step).rounded()
        let tickTotal = rawTickCount.isFinite ? min(64, max(1, Int(min(64, max(1, rawTickCount))))) : 2
        var ticks: [Double] = []
        for i in 0...tickTotal {
            let value = lower + step * Double(i)
            if value.isFinite {
                ticks.append(abs(value) < step * 1e-9 ? 0 : value)
            }
        }
        if ticks.count < 2 {
            ticks = [lower, upper]
        }
        return AxisScale(minValue: ticks.first ?? lower, maxValue: ticks.last ?? upper, ticks: ticks)
    }

    /// Computes an axis scale honoring an optional fixed domain (e.g., `0...100` for percentages).
    public static func niceScale(
        for values: [Double],
        fixedDomain: ClosedRange<Double>?,
        tickCount: Int = 4,
        includeZero: Bool = true
    ) -> AxisScale {
        if let domain = fixedDomain,
           domain.lowerBound.isFinite,
           domain.upperBound.isFinite,
           domain.upperBound > domain.lowerBound {
            let count = max(2, tickCount)
            let span = domain.upperBound - domain.lowerBound
            let roughStep = span / Double(count - 1)
            let power = pow(10.0, floor(log10(roughStep)))
            let fraction = roughStep / power
            let niceFraction: Double = fraction <= 1 ? 1 : (fraction <= 2 ? 2 : (fraction <= 5 ? 5 : 10))
            let step = niceFraction * power
            var ticks: [Double] = [domain.lowerBound]
            var cursor = ceil(domain.lowerBound / step) * step
            if abs(cursor - domain.lowerBound) < step * 0.2 {
                cursor += step
            }
            var guardCount = 0
            while cursor < domain.upperBound - step * 0.2 && guardCount < 60 {
                ticks.append(abs(cursor) < step * 1e-9 ? 0 : cursor)
                cursor += step
                guardCount += 1
            }
            ticks.append(domain.upperBound)
            return AxisScale(minValue: domain.lowerBound, maxValue: domain.upperBound, ticks: ticks)
        }
        return niceScale(for: values, tickCount: tickCount, includeZero: includeZero)
    }

    /// Maps a series of values into normalized coordinates inside `size`.
    public static func plotPoints(
        values: [Double],
        minValue: Double,
        maxValue: Double,
        size: CGSize,
        slotCount: Int? = nil
    ) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let span = max(0.0001, maxValue - minValue)
        let slots = max(slotCount ?? values.count, values.count)
        if slots == 1 {
            let safe = values[0].isFinite ? values[0] : minValue
            let y = size.height * (1 - CGFloat((safe - minValue) / span))
            return [CGPoint(x: size.width * 0.5, y: y)]
        }
        return values.enumerated().map { index, raw in
            let val = raw.isFinite ? raw : minValue
            let x = size.width * CGFloat(index) / CGFloat(slots - 1)
            let clamped = min(max(val, minValue), maxValue)
            let y = size.height * (1 - CGFloat((clamped - minValue) / span))
            return CGPoint(x: x, y: y)
        }
    }

    /// Computes Fritsch-Carlson monotone cubic Hermite Bezier control points for each segment.
    ///
    /// Guarantees local monotonicity with zero overshoot beyond `[min(y_i, y_{i+1}), max(y_i, y_{i+1})]`.
    public static func monotoneCubicControlPoints(_ points: [CGPoint]) -> [(cp1: CGPoint, cp2: CGPoint)] {
        let n = points.count
        guard n >= 2 else { return [] }

        var h = [Double](repeating: 0, count: n - 1)
        var delta = [Double](repeating: 0, count: n - 1)
        for i in 0..<(n - 1) {
            let dx = Double(points[i + 1].x - points[i].x)
            let dy = Double(points[i + 1].y - points[i].y)
            h[i] = dx
            delta[i] = abs(dx) > 1e-9 ? dy / dx : 0
        }

        var tangents = [Double](repeating: 0, count: n)
        tangents[0] = delta[0]
        tangents[n - 1] = delta[n - 2]

        if n > 2 {
            for i in 1..<(n - 1) {
                if delta[i - 1] * delta[i] <= 0 {
                    tangents[i] = 0
                } else {
                    let w1 = 2 * h[i] + h[i - 1]
                    let w2 = h[i] + 2 * h[i - 1]
                    if abs(w1 + w2) > 1e-9 {
                        tangents[i] = (w1 + w2) / (w1 / delta[i - 1] + w2 / delta[i])
                    } else {
                        tangents[i] = 0
                    }
                }
            }
        }

        // Clamp endpoint tangents so the first/last segments never overshoot either.
        if n > 2 {
            if abs(delta[0]) < 1e-9 {
                tangents[0] = 0
            } else if tangents[0] * delta[0] < 0 {
                tangents[0] = 0
            } else if abs(tangents[0]) > 3 * abs(delta[0]) {
                tangents[0] = 3 * delta[0]
            }

            if abs(delta[n - 2]) < 1e-9 {
                tangents[n - 1] = 0
            } else if tangents[n - 1] * delta[n - 2] < 0 {
                tangents[n - 1] = 0
            } else if abs(tangents[n - 1]) > 3 * abs(delta[n - 2]) {
                tangents[n - 1] = 3 * delta[n - 2]
            }
        }

        // Fritsch-Carlson alpha/beta circle constraint guarantees strict monotonicity.
        for i in 0..<(n - 1) {
            let d = delta[i]
            if abs(d) < 1e-9 {
                tangents[i] = 0
                tangents[i + 1] = 0
            } else {
                let alpha = tangents[i] / d
                let beta = tangents[i + 1] / d
                let hypotSq = alpha * alpha + beta * beta
                if hypotSq > 9.0 {
                    let tau = 3.0 / sqrt(hypotSq)
                    tangents[i] = tau * alpha * d
                    tangents[i + 1] = tau * beta * d
                }
            }
        }

        var result: [(cp1: CGPoint, cp2: CGPoint)] = []
        result.reserveCapacity(n - 1)
        for i in 0..<(n - 1) {
            let dx = h[i]
            let p0 = points[i]
            let p1 = points[i + 1]
            let minY = min(p0.y, p1.y)
            let maxY = max(p0.y, p1.y)
            let rawY1 = Double(p0.y) + tangents[i] * dx / 3.0
            let rawY2 = Double(p1.y) - tangents[i + 1] * dx / 3.0
            let cp1 = CGPoint(
                x: p0.x + CGFloat(dx / 3.0),
                y: min(max(CGFloat(rawY1), minY), maxY)
            )
            let cp2 = CGPoint(
                x: p1.x - CGFloat(dx / 3.0),
                y: min(max(CGFloat(rawY2), minY), maxY)
            )
            result.append((cp1, cp2))
        }
        return result
    }

    /// Evaluates sampled polyline points along the Fritsch-Carlson monotone cubic spline.
    ///
    /// Every sampled point satisfies `y ∈ [min(y_i, y_{i+1}), max(y_i, y_{i+1})]` on its segment.
    public static func monotoneCubicPoints(_ points: [CGPoint], samplesPerSegment: Int = 12) -> [CGPoint] {
        guard points.count >= 2 else { return points }
        let controls = monotoneCubicControlPoints(points)
        let steps = max(2, samplesPerSegment)
        var sampled: [CGPoint] = [points[0]]
        sampled.reserveCapacity((points.count - 1) * steps + 1)

        for i in 0..<(points.count - 1) {
            let p0 = points[i]
            let p1 = points[i + 1]
            let (c1, c2) = controls[i]
            for s in 1...steps {
                let t = CGFloat(s) / CGFloat(steps)
                let u = 1 - t
                let x = u * u * u * p0.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * p1.x
                let y = u * u * u * p0.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * p1.y
                sampled.append(CGPoint(x: x, y: y))
            }
        }
        return sampled
    }

    /// Builds a SwiftUI `Path` connecting `points` using the selected `LGChartCurveStyle`.
    public static func curvePath(points: [CGPoint], style: LGChartCurveStyle) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count >= 2 else { return path }

        switch style {
        case .linear:
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        case .step:
            for i in 1..<points.count {
                let prev = points[i - 1]
                let curr = points[i]
                let midX = (prev.x + curr.x) * 0.5
                path.addLine(to: CGPoint(x: midX, y: prev.y))
                path.addLine(to: CGPoint(x: midX, y: curr.y))
                path.addLine(to: curr)
            }
        case .monotone:
            let controls = monotoneCubicControlPoints(points)
            for i in 0..<(points.count - 1) {
                let (cp1, cp2) = controls[i]
                path.addCurve(to: points[i + 1], control1: cp1, control2: cp2)
            }
        }
        return path
    }

    /// Builds a closed area path between `upper` curve points and a flat `baselineY`.
    public static func areaPath(points: [CGPoint], baselineY: CGFloat, style: LGChartCurveStyle) -> Path {
        guard let first = points.first, let last = points.last, points.count >= 2 else { return Path() }
        var path = curvePath(points: points, style: style)
        path.addLine(to: CGPoint(x: last.x, y: baselineY))
        path.addLine(to: CGPoint(x: first.x, y: baselineY))
        path.closeSubpath()
        return path
    }

    /// Builds a closed stacked area band between `upper` and `lower` curves (same point count).
    public static func bandPath(upper: [CGPoint], lower: [CGPoint], style: LGChartCurveStyle) -> Path {
        guard upper.count >= 2, upper.count == lower.count else { return Path() }
        var path = curvePath(points: upper, style: style)
        let reversedLower = Array(lower.reversed())
        path.addLine(to: reversedLower[0])
        switch style {
        case .linear:
            for point in reversedLower.dropFirst() {
                path.addLine(to: point)
            }
        case .step:
            for i in 1..<reversedLower.count {
                let prev = reversedLower[i - 1]
                let curr = reversedLower[i]
                let midX = (prev.x + curr.x) * 0.5
                path.addLine(to: CGPoint(x: midX, y: prev.y))
                path.addLine(to: CGPoint(x: midX, y: curr.y))
                path.addLine(to: curr)
            }
        case .monotone:
            let lowerControls = monotoneCubicControlPoints(lower)
            for i in stride(from: lower.count - 2, through: 0, by: -1) {
                let (cp1, cp2) = lowerControls[i]
                path.addCurve(to: lower[i], control1: cp2, control2: cp1)
            }
        }
        path.closeSubpath()
        return path
    }

    /// Bins raw numeric observations into clean histogram intervals using Sturges/Scott auto-binning when `binCount` is omitted.
    public static func histogramBins(values: [Double], binCount: Int? = nil) -> [HistogramBin] {
        let finite = values.filter(\.isFinite)
        guard !finite.isEmpty else { return [] }
        let n = finite.count
        guard let rawMin = finite.min(), let rawMax = finite.max() else { return [] }

        if abs(rawMax - rawMin) < 1e-9 {
            let lower = rawMin - 0.5
            let upper = rawMax + 0.5
            return [HistogramBin(index: 0, lowerBound: lower, upperBound: upper, count: n, frequency: 1.0, density: 1.0)]
        }

        // Guard extreme finite spans where (rawMax - rawMin) or variance overflows Double.
        let dataSpan = rawMax - rawMin
        guard dataSpan.isFinite, dataSpan > 0 else {
            let mid = rawMin * 0.5 + rawMax * 0.5
            let lowCount = finite.filter { $0 < mid }.count
            let highCount = n - lowCount
            return [
                HistogramBin(index: 0, lowerBound: rawMin, upperBound: mid, count: lowCount, frequency: Double(lowCount) / Double(n), density: 0),
                HistogramBin(index: 1, lowerBound: mid, upperBound: rawMax, count: highCount, frequency: Double(highCount) / Double(n), density: 0),
            ]
        }

        let targetBins: Int
        if let requested = binCount {
            targetBins = max(1, min(60, requested))
        } else {
            // Hybrid Scott / Sturges rule for clean, readable bins.
            let mean = finite.reduce(0, +) / Double(n)
            let variance = finite.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, n - 1))
            let sd = sqrt(max(0, variance))
            let sturges = Int(ceil(log2(Double(n)) + 1))
            if sd.isFinite && sd > 1e-9 {
                let scottWidth = 3.49 * sd / pow(Double(n), 1.0 / 3.0)
                let rawScott = scottWidth > 1e-9 ? ceil(dataSpan / scottWidth) : Double(sturges)
                let scottBins = rawScott.isFinite ? Int(min(64, max(1, rawScott))) : sturges
                targetBins = max(4, min(24, min(scottBins, max(sturges, 6))))
            } else {
                targetBins = max(4, min(20, sturges))
            }
        }

        if targetBins == 1 {
            let freq = 1.0
            let density = dataSpan > 0 ? freq / dataSpan : 0
            return [HistogramBin(index: 0, lowerBound: rawMin, upperBound: rawMax, count: n, frequency: freq, density: density)]
        }

        // Align bin width to a familiar 1/2/5 × 10^k step.
        let rawStep = dataSpan / Double(targetBins)
        let power = pow(10.0, floor(log10(rawStep)))
        let frac = rawStep / power
        let niceFrac: Double = frac <= 1 ? 1 : (frac <= 2 ? 2 : (frac <= 2.5 ? 2.5 : (frac <= 5 ? 5 : 10)))
        let binWidth = niceFrac * power
        guard binWidth.isFinite, binWidth > 0 else {
            return [HistogramBin(index: 0, lowerBound: rawMin, upperBound: rawMax, count: n, frequency: 1.0, density: 0)]
        }

        let start = floor(rawMin / binWidth) * binWidth
        var end = ceil(rawMax / binWidth) * binWidth
        if end <= start {
            end = start + binWidth
        }
        let rawActual = ((end - start) / binWidth).rounded()
        let actualCount = rawActual.isFinite ? max(1, min(64, Int(min(64, max(1, rawActual))))) : 1
        var counts = [Int](repeating: 0, count: actualCount)

        for value in finite {
            let ratio = ((value - start) / binWidth)
            let rawIdx = ratio.isFinite ? Int(floor(min(Double(actualCount), max(0, ratio)))) : 0
            let idx = min(max(0, rawIdx), actualCount - 1)
            counts[idx] += 1
        }

        return (0..<actualCount).map { i in
            let lo = start + Double(i) * binWidth
            let hi = lo + binWidth
            let c = counts[i]
            let freq = Double(c) / Double(n)
            let density = binWidth > 0 ? freq / binWidth : 0
            return HistogramBin(
                index: i,
                lowerBound: abs(lo) < binWidth * 1e-9 ? 0 : lo,
                upperBound: abs(hi) < binWidth * 1e-9 ? 0 : hi,
                count: c,
                frequency: freq,
                density: density
            )
        }
    }

    /// Evaluates a Gaussian kernel density estimate (KDE) over `[minValue, maxValue]` using Silverman's rule of thumb.
    public static func kdeBins(
        values: [Double],
        minValue: Double? = nil,
        maxValue: Double? = nil,
        steps: Int = 48
    ) -> [(x: Double, density: Double)] {
        let finite = values.filter(\.isFinite)
        guard finite.count >= 2, let dataMin = finite.min(), let dataMax = finite.max() else { return [] }
        let lo = minValue ?? dataMin
        let hi = maxValue ?? dataMax
        guard hi > lo else { return [] }

        let n = Double(finite.count)
        let mean = finite.reduce(0, +) / n
        let variance = finite.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / max(1, n - 1)
        let sd = sqrt(max(variance, 1e-9))
        let bandwidth = max(1e-6, 1.06 * sd * pow(n, -0.2))
        let normFactor = 1.0 / (n * bandwidth * sqrt(2.0 * .pi))

        let count = max(8, steps)
        return (0...count).map { i in
            let x = lo + (hi - lo) * Double(i) / Double(count)
            var sum = 0.0
            for v in finite {
                let z = (x - v) / bandwidth
                sum += exp(-0.5 * z * z)
            }
            return (x: x, density: sum * normFactor)
        }
    }

    /// Computes Tukey five-number summary, IQR whiskers (1.5 × IQR), mean, and outlier points.
    public static func boxPlotStats(values: [Double]) -> BoxPlotStats? {
        let sorted = values.filter(\.isFinite).sorted()
        guard let first = sorted.first, let last = sorted.last else { return nil }
        let n = sorted.count
        let mean = sorted.reduce(0, +) / Double(n)

        func percentile(_ p: Double) -> Double {
            guard n > 1 else { return first }
            let pos = p * Double(n - 1)
            let lo = Int(floor(pos))
            let hi = Int(ceil(pos))
            if lo == hi { return sorted[lo] }
            let weight = pos - Double(lo)
            return sorted[lo] * (1 - weight) + sorted[hi] * weight
        }

        let q1 = percentile(0.25)
        let median = percentile(0.50)
        let q3 = percentile(0.75)
        let iqr = max(0, q3 - q1)
        let lowerFence = q1 - 1.5 * iqr
        let upperFence = q3 + 1.5 * iqr

        let nonOutliers = sorted.filter { $0 >= lowerFence && $0 <= upperFence }
        let lowerWhisker = nonOutliers.first ?? first
        let upperWhisker = nonOutliers.last ?? last
        let outliers = sorted.filter { $0 < lowerFence || $0 > upperFence }

        return BoxPlotStats(
            count: n,
            min: first,
            q1: q1,
            median: median,
            q3: q3,
            max: last,
            mean: mean,
            iqr: iqr,
            lowerWhisker: lowerWhisker,
            upperWhisker: upperWhisker,
            outliers: outliers
        )
    }

    /// Computes cumulative waterfall bar bounds from a sequence of deltas and subtotal/total items.
    public static func waterfallSteps(
        items: [LGWaterfallItem],
        appendTotal: Bool = true,
        totalLabel: String? = nil
    ) -> [WaterfallStep] {
        guard !items.isEmpty else { return [] }
        var running = 0.0
        var steps: [WaterfallStep] = []
        steps.reserveCapacity(items.count + (appendTotal ? 1 : 0))

        for (index, item) in items.enumerated() {
            let safeValue = item.value.isFinite ? item.value : 0
            if item.isTotal {
                let totalValue = index == 0 ? safeValue : (safeValue != 0 ? safeValue : running)
                running = totalValue
                steps.append(WaterfallStep(
                    id: item.id,
                    index: index,
                    label: item.label,
                    delta: totalValue,
                    start: 0,
                    end: totalValue,
                    isTotal: true,
                    isPositive: totalValue >= 0
                ))
            } else {
                let start = running
                let end = running + safeValue
                running = end
                steps.append(WaterfallStep(
                    id: item.id,
                    index: index,
                    label: item.label,
                    delta: safeValue,
                    start: start,
                    end: end,
                    isTotal: false,
                    isPositive: safeValue >= 0
                ))
            }
        }

        if appendTotal, let last = items.last, !last.isTotal {
            let label = totalLabel ?? LGStrings.text("lg.chart.netTotal", defaultValue: "净值总计")
            steps.append(WaterfallStep(
                id: "__lg_waterfall_total__",
                index: steps.count,
                label: label,
                delta: running,
                start: 0,
                end: running,
                isTotal: true,
                isPositive: running >= 0
            ))
        }

        return steps
    }

    /// Computes ordinary least-squares linear regression for scatter trend lines.
    public static func linearRegression(points: [(x: Double, y: Double)]) -> LinearRegression? {
        let valid = points.filter { $0.x.isFinite && $0.y.isFinite }
        guard valid.count >= 2 else { return nil }
        let n = Double(valid.count)
        let meanX = valid.reduce(0) { $0 + $1.x } / n
        let meanY = valid.reduce(0) { $0 + $1.y } / n

        var sxx = 0.0
        var sxy = 0.0
        var syy = 0.0
        for p in valid {
            let dx = p.x - meanX
            let dy = p.y - meanY
            sxx += dx * dx
            sxy += dx * dy
            syy += dy * dy
        }
        guard sxx > 1e-12 else { return nil }
        let slope = sxy / sxx
        let intercept = meanY - slope * meanX
        let rSquared = syy > 1e-12 ? min(1, max(0, (sxy * sxy) / (sxx * syy))) : 1.0
        return LinearRegression(slope: slope, intercept: intercept, rSquared: rSquared)
    }

    /// Resolves the nearest slot index for an X position inside a plot of width `width`.
    public static func nearestIndex(forX x: CGFloat, in width: CGFloat, count: Int) -> Int? {
        guard count > 0 else { return nil }
        if count == 1 || width <= 0 { return 0 }
        let fraction = min(max(0, x / width), 1)
        return Int((fraction * CGFloat(count - 1)).rounded())
    }

    /// Resolves the nearest slot index for band/column layouts where each slot occupies `width / count`.
    public static func nearestBandIndex(forX x: CGFloat, in width: CGFloat, count: Int) -> Int? {
        guard count > 0, width > 0 else { return count > 0 ? 0 : nil }
        let raw = Int(floor((x / width) * CGFloat(count)))
        return min(max(0, raw), count - 1)
    }

    /// Computes bucketed navigation indices for keyboard and VoiceOver traversal on large (>50) datasets.
    ///
    /// Always includes index `0` and `count - 1` when `count > 0`.
    public static func bucketIndices(count: Int, maxBuckets: Int = 25) -> [Int] {
        guard count > 0 else { return [] }
        let cap = max(2, maxBuckets)
        if count <= 50 || count <= cap {
            return Array(0..<count)
        }
        var indices: [Int] = []
        indices.reserveCapacity(cap)
        for b in 0..<cap {
            let idx = Int((Double(b) * Double(count - 1) / Double(cap - 1)).rounded())
            if indices.last != idx {
                indices.append(idx)
            }
        }
        if indices.last != count - 1 {
            indices.append(count - 1)
        }
        return indices
    }

    /// Advances or rewinds an active index using bucketed steps when `count > 50`.
    public static func stepIndex(current: Int?, delta: Int, count: Int, maxBuckets: Int = 25) -> Int? {
        guard count > 0 else { return nil }
        let buckets = bucketIndices(count: count, maxBuckets: maxBuckets)
        guard !buckets.isEmpty else { return nil }
        guard let current else {
            return delta >= 0 ? buckets.first : buckets.last
        }
        let clamped = min(max(0, current), count - 1)
        if count <= 50 {
            return min(max(0, clamped + delta), count - 1)
        }
        // Find nearest bucket position and step from there.
        let nearestBucketPos = buckets.enumerated().min { abs($0.element - clamped) < abs($1.element - clamped) }?.offset ?? 0
        let nextPos = min(max(0, nearestBucketPos + delta), buckets.count - 1)
        return buckets[nextPos]
    }

    /// Formats a numeric axis value compactly (`1.2M`, `2.5k`, `12.5`, `0`).
    public static func formatAxisValue(_ value: Double) -> String {
        guard value.isFinite else { return "—" }
        let clean = abs(value) < 1e-9 ? 0 : value
        if abs(clean) >= 1_000_000 {
            return String(format: "%.1fM", clean / 1_000_000)
        }
        if abs(clean) >= 1_000 {
            return String(format: "%.1fk", clean / 1_000)
        }
        if abs(clean.truncatingRemainder(dividingBy: 1)) < 0.001 {
            return "\(Int(clean.rounded()))"
        }
        return String(format: "%.1f", clean)
    }

    /// Formats a delta with an explicit `+` or `−` sign for dual-channel clarity.
    public static func formatSignedValue(_ value: Double) -> String {
        guard value.isFinite else { return "—" }
        if value > 0 { return "+\(formatAxisValue(value))" }
        if value < 0 { return "−\(formatAxisValue(abs(value)))" }
        return "0"
    }

    /// Computes an O(N) 64-bit FNV-1a checksum over all finite `Double` bit patterns
    /// (canonicalizing `-0.0` to `+0.0`) so any element mutation accurately invalidates cached statistics.
    public static func dataChecksum(_ values: [Double]) -> UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        let prime: UInt64 = 1_099_511_628_211
        var finiteCount: UInt64 = 0
        for value in values where value.isFinite {
            finiteCount &+= 1
            let canonical = value == 0 ? 0.0 : value
            var bits = canonical.bitPattern
            for _ in 0..<8 {
                hash ^= (bits & 0xFF)
                hash &*= prime
                bits >>= 8
            }
        }
        var counts = UInt64(bitPattern: Int64(values.count)) ^ (finiteCount &<< 32)
        for _ in 0..<8 {
            hash ^= (counts & 0xFF)
            hash &*= prime
            counts >>= 8
        }
        return hash
    }
}

// MARK: - Multi-Chart Synchronization

/// Shared observable cursor state enabling synchronized crosshair scrubbing across multiple charts.
@Observable
@MainActor
public final class LGChartSyncGroup {
    public var activeIndex: Int?
    public var activeLabel: String?
    public var activeValue: Double?
    public var sourceID: String?

    public init() {}

    public func update(index: Int?, label: String? = nil, value: Double? = nil, sourceID: String? = nil) {
        if activeIndex == index && activeLabel == label && activeValue == value && self.sourceID == sourceID {
            return
        }
        self.activeIndex = index
        self.activeLabel = label
        self.activeValue = value
        self.sourceID = sourceID
    }

    public func clear(sourceID: String? = nil) {
        if let sourceID, self.sourceID != sourceID {
            return
        }
        if activeIndex == nil && activeLabel == nil && activeValue == nil && self.sourceID == nil {
            return
        }
        self.activeIndex = nil
        self.activeLabel = nil
        self.activeValue = nil
        self.sourceID = nil
    }
}

private struct LGChartSyncGroupKey: EnvironmentKey {
    static let defaultValue: LGChartSyncGroup? = nil
}

public extension EnvironmentValues {
    var lgChartSyncGroup: LGChartSyncGroup? {
        get { self[LGChartSyncGroupKey.self] }
        set { self[LGChartSyncGroupKey.self] = newValue }
    }
}

public extension View {
    /// Connects descendant charts to a shared `LGChartSyncGroup` so scrubbing one chart moves crosshairs in all siblings.
    func lgChartSync(_ group: LGChartSyncGroup?) -> some View {
        environment(\.lgChartSyncGroup, group)
    }
}

// MARK: - Accessible Equivalent Data Table

/// A single row rendered inside `LGChartDataTable`.
public struct LGChartTableRow: Identifiable, Sendable {
    public let id: String
    public let cells: [String]

    public init(id: String, cells: [String]) {
        self.id = id
        self.cells = cells
    }
}

/// Accessible tabular representation of any chart's dataset with tabular numerals and row-cap protection.
public struct LGChartDataTable: View {
    public let columns: [String]
    public let rows: [LGChartTableRow]
    public var maxRows: Int
    public var cornerRadius: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme

    public init(columns: [String], rows: [LGChartTableRow], maxRows: Int = 200, cornerRadius: CGFloat? = nil) {
        self.columns = columns
        self.rows = rows
        self.maxRows = max(1, maxRows)
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let visibleRows = Array(rows.prefix(maxRows))
        let isTruncated = rows.count > visibleRows.count
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let panelConfig: LGComponentConfig = {
            var next = config
            next.corners = .standard
            next.customCardRadius = explicitRadius
            return next
        }()

        let table = VStack(alignment: .leading, spacing: 0) {
            if rows.isEmpty {
                Text(LGStrings.text("lg.chart.empty", defaultValue: "暂无数据"))
                    .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .padding(LG.Space.md)
                    .frame(maxWidth: .infinity, alignment: .center)
            } else {
                ScrollView([.vertical, .horizontal]) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: LG.Space.sm) {
                            ForEach(Array(columns.enumerated()), id: \.offset) { idx, column in
                                Text(column)
                                    .font(.system(size: config.scaledFont(11), weight: .semibold, design: config.fontDesign))
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: idx == 0 ? 84 : 68, maxWidth: .infinity, alignment: idx == 0 ? .leading : .trailing)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, LG.Space.sm)
                        .padding(.vertical, 7)
                        .background(theme.border.opacity(scheme == .dark ? 0.16 : 0.12))

                        ForEach(Array(visibleRows.enumerated()), id: \.element.id) { rowIndex, row in
                            HStack(spacing: LG.Space.sm) {
                                ForEach(Array(row.cells.enumerated()), id: \.offset) { idx, cell in
                                    Text(cell)
                                        .font(.system(size: config.scaledFont(11.5), weight: idx == 0 ? .medium : .regular, design: config.fontDesign).monospacedDigit())
                                        .foregroundStyle(idx == 0 ? .primary : .secondary)
                                        .frame(minWidth: idx == 0 ? 84 : 68, maxWidth: .infinity, alignment: idx == 0 ? .leading : .trailing)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, LG.Space.sm)
                            .padding(.vertical, 6)
                            .background(rowIndex.isMultiple(of: 2) ? Color.clear : theme.border.opacity(scheme == .dark ? 0.08 : 0.06))
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel(rowAccessibilityLabel(row))
                        }
                    }
                    .frame(minWidth: CGFloat(max(columns.count, 1)) * 78)
                }
                .frame(maxHeight: 220)

                if isTruncated {
                    Text(LGStrings.formatted(
                        "lg.chart.table.truncated",
                        defaultValue: "已显示前 %d 条，共 %d 条",
                        visibleRows.count,
                        rows.count
                    ))
                    .font(.system(size: config.scaledFont(10.5), design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, LG.Space.sm)
                    .padding(.vertical, 5)
                }
            }
        }
        Group {
            if let explicitRadius {
                table.background {
                    if explicitRadius >= 2 {
                        Color.clear.lgPanelGlass(radius: explicitRadius)
                            .environment(\.lgComponentConfig, panelConfig)
                    } else {
                        let shape = RoundedRectangle(cornerRadius: explicitRadius, style: .continuous)
                        shape
                            .fill(theme.windowBase.opacity(scheme == .dark ? 0.45 : 0.72))
                            .overlay {
                                shape.strokeBorder(theme.border.opacity(0.45), lineWidth: config.borderWidth(0.6))
                            }
                    }
                }
            } else {
                table.lgPanelGlass(radius: LG.Radius.sm)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous))
    }

    private func rowAccessibilityLabel(_ row: LGChartTableRow) -> String {
        zip(columns, row.cells).map { "\($0): \($1)" }.joined(separator: ", ")
    }
}

// MARK: - Chart Header

/// Visual rendering finish for chart surfaces and data marks.
public enum LGChartStyle: String, CaseIterable, Sendable {
    /// Translucent optical glass plot wells, luminous gradient marks, specular rims, and frosted callouts.
    case liquidGlass
    /// Calm opaque/classic marks suited for dense analytical dashboards.
    case solid
    /// Frameless plot area with clean flat strokes.
    case minimal

    /// Resolves the effective style after honoring the theme's dynamic-glass and reduce-transparency gates.
    public func resolved(usesDynamicGlass: Bool) -> LGChartStyle {
        if self == .liquidGlass && !usesDynamicGlass {
            return .solid
        }
        return self
    }
}

private struct LGChartStyleKey: EnvironmentKey {
    static let defaultValue: LGChartStyle = .liquidGlass
}

public extension EnvironmentValues {
    /// Controls whether charts render with translucent Liquid Glass styling, solid surfaces, or minimal chrome.
    var lgChartStyle: LGChartStyle {
        get { self[LGChartStyleKey.self] }
        set { self[LGChartStyleKey.self] = newValue }
    }
}

public extension View {
    /// Sets the visual finish (`liquidGlass`, `solid`, or `minimal`) for descendant charts.
    func lgChartStyle(_ style: LGChartStyle) -> some View {
        environment(\.lgChartStyle, style)
    }
}

/// Consistent chart header presenting title, subtitle, live scrubbed KPI in tabular numerals,
/// optional unit label, optional accessible data table toggle, and optional trailing controls.
public struct LGChartHeader<Trailing: View>: View {
    public let title: String?
    public let subtitle: String?
    public let metricText: String?
    public let metricCaption: String?
    public let unit: String?
    public var reservesMetricSlot: Bool
    public var showDataTable: Binding<Bool>?
    public var tint: Color?
    private let trailing: Trailing

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        title: String? = nil,
        subtitle: String? = nil,
        metricText: String? = nil,
        metricCaption: String? = nil,
        unit: String? = nil,
        reservesMetricSlot: Bool = false,
        showDataTable: Binding<Bool>? = nil,
        tint: Color? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.metricText = metricText
        self.metricCaption = metricCaption
        self.unit = unit
        self.reservesMetricSlot = reservesMetricSlot
        self.showDataTable = showDataTable
        self.tint = tint
        self.trailing = trailing()
    }

    public var body: some View {
        let hasText = title != nil || subtitle != nil || metricText != nil || reservesMetricSlot || unit != nil
        let resolvedAccent = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let scale = overrides.resolvedAnimationScale()
        let toggleAnimation: Animation? = (reduceMotion || config.motion == .instant || scale == 0)
            ? nil
            : LGMotion.easeOut(overrides.scaledDuration(0.16))
        if hasText || showDataTable != nil || Trailing.self != EmptyView.self {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: LG.Space.sm) {
                    VStack(alignment: .leading, spacing: 2) {
                        if let title {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(title)
                                    .font(.system(size: config.scaledFont(14), weight: .semibold, design: config.fontDesign))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                if let unit, !unit.isEmpty {
                                    Text("(\(unit))")
                                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        } else if let unit, !unit.isEmpty {
                            Text(unit)
                                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        if let subtitle {
                            Text(subtitle)
                                .font(.system(size: config.scaledFont(11.5), design: config.fontDesign))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: LG.Space.sm)

                    HStack(spacing: 6) {
                        trailing
                        if let showDataTable {
                            let isTable = showDataTable.wrappedValue
                            Button {
                                withAnimation(toggleAnimation) {
                                    showDataTable.wrappedValue.toggle()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: isTable ? "chart.xyaxis.line" : "tablecells")
                                        .font(.system(size: 10.5, weight: .medium))
                                    Text(
                                        isTable
                                            ? LGStrings.text("lg.chart.table.hide", defaultValue: "图表")
                                            : LGStrings.text("lg.chart.table.show", defaultValue: "数据表")
                                    )
                                    .font(.system(size: config.scaledFont(10.5), weight: .medium, design: config.fontDesign))
                                }
                                .foregroundStyle(isTable ? resolvedAccent : .secondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background {
                                    Capsule()
                                        .fill(
                                            isTable
                                                ? resolvedAccent.opacity(scheme == .dark ? 0.22 : 0.14)
                                                : (chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency)) == .liquidGlass
                                                    ? Color.white.opacity(scheme == .dark ? 0.08 : 0.42)
                                                    : Color.primary.opacity(0.06))
                                        )
                                        .overlay {
                                            Capsule()
                                                .strokeBorder(
                                                    isTable
                                                        ? resolvedAccent.opacity(0.45)
                                                        : Color.white.opacity(scheme == .dark ? 0.16 : 0.65),
                                                    lineWidth: config.borderWidth(0.6)
                                                )
                                        }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(LGStrings.text("lg.chart.table.toggle.a11y", defaultValue: "切换无障碍数据表"))
                        }
                    }
                }

                // Fixed-height single-line KPI readout slot: never shifts page layout when hovering/selecting.
                if reservesMetricSlot || metricText != nil {
                    let allowsMetricTransition = !reduceMotion && config.motion != .instant && scale > 0
                    let metricAnimation: Animation? = allowsMetricTransition
                        ? LGMotion.easeOut(overrides.scaledDuration(0.16))
                        : nil
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(metricText ?? "—")
                            .font(.system(size: config.scaledFont(17), weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(metricText == nil ? .secondary : .primary)
                            .contentTransition(allowsMetricTransition ? .numericText() : .identity)
                            .animation(metricAnimation, value: metricText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        if let metricCaption, !metricCaption.isEmpty {
                            Text(metricCaption)
                                .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(height: config.scaledFont(23), alignment: .leading)
                    .opacity(metricText == nil ? 0.45 : 1)
                }
            }
        }
    }
}

public extension LGChartHeader where Trailing == EmptyView {
    init(
        title: String? = nil,
        subtitle: String? = nil,
        metricText: String? = nil,
        metricCaption: String? = nil,
        unit: String? = nil,
        reservesMetricSlot: Bool = false,
        showDataTable: Binding<Bool>? = nil,
        tint: Color? = nil
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            metricText: metricText,
            metricCaption: metricCaption,
            unit: unit,
            reservesMetricSlot: reservesMetricSlot,
            showDataTable: showDataTable,
            tint: tint,
            trailing: { EmptyView() }
        )
    }
}

// MARK: - Shared Internal Plot Chrome

/// Shared legend item descriptor for dual-channel interactive chart legends.
struct LGChartLegendEntry: Identifiable {
    let id: String
    let title: String
    let style: LGChartSeriesStyle
    let showsDash: Bool
    let showsSymbol: Bool
    let isHidden: Bool
}

/// Interactive horizontal legend strip with dual-channel indicators (color + dash/symbol).
struct LGChartLegendStrip: View {
    let entries: [LGChartLegendEntry]
    let trailingHint: String?
    let onToggle: ((String) -> Void)?

    @Environment(\.lgComponentConfig) private var config

    var body: some View {
        HStack(spacing: LG.Space.md) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: LG.Space.md) {
                    ForEach(entries) { entry in
                        let labelView = HStack(spacing: 5) {
                            LGChartStyleSwatch(
                                style: entry.style,
                                showsDash: entry.showsDash,
                                showsSymbol: entry.showsSymbol,
                                dimmed: entry.isHidden
                            )
                            Text(entry.title)
                                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                                .foregroundStyle(entry.isHidden ? Color.secondary.opacity(0.45) : .secondary)
                                .strikethrough(entry.isHidden, color: .secondary.opacity(0.45))
                                .lineLimit(1)
                        }
                        if let onToggle {
                            Button {
                                onToggle(entry.id)
                            } label: {
                                labelView
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(
                                LGStrings.formatted("lg.chart.a11y.legendToggle", defaultValue: "切换显示系列 %@", entry.title)
                            )
                            .accessibilityValue(
                                entry.isHidden
                                    ? LGStrings.text("lg.chart.a11y.hidden", defaultValue: "已隐藏")
                                    : LGStrings.text("lg.chart.a11y.visible", defaultValue: "显示中")
                            )
                        } else {
                            labelView
                        }
                    }
                }
            }
            Text(trailingHint ?? " ")
                .font(.system(size: config.scaledFont(10), weight: .semibold, design: config.fontDesign).monospacedDigit())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background {
                    Capsule()
                        .fill(Color.primary.opacity(0.06))
                }
                .fixedSize()
                .opacity((trailingHint?.isEmpty == false) ? 1 : 0)
        }
        .frame(minHeight: 22)
    }
}

/// Compact dual-channel legend swatch showing color, line dash, and/or point symbol.
struct LGChartStyleSwatch: View {
    let style: LGChartSeriesStyle
    var showsDash: Bool = true
    var showsSymbol: Bool = true
    var dimmed: Bool = false

    var body: some View {
        let tint = dimmed ? Color.secondary.opacity(0.35) : style.color
        Canvas { ctx, size in
            let midY = size.height * 0.5
            if showsDash {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: midY))
                line.addLine(to: CGPoint(x: size.width, y: midY))
                ctx.stroke(
                    line,
                    with: .color(tint),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: style.dash.dashPattern)
                )
            }
            if showsSymbol {
                let center = CGPoint(x: size.width * 0.5, y: midY)
                let symbolPath = style.symbol.path(centeredAt: center, radius: showsDash ? 2.8 : 3.6)
                switch style.symbol {
                case .ring:
                    ctx.stroke(symbolPath, with: .color(tint), lineWidth: 1.5)
                case .cross:
                    ctx.stroke(symbolPath, with: .color(tint), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                default:
                    ctx.fill(symbolPath, with: .color(tint))
                }
            } else if !showsDash {
                let rect = CGRect(x: 2, y: midY - 4, width: size.width - 4, height: 8)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(tint))
            }
        }
        .frame(width: showsDash ? 16 : 10, height: 10)
        .accessibilityHidden(true)
    }
}

/// Draws Liquid Glass–styled chart marks inside a `GraphicsContext` with crisp specular highlights.
enum LGChartCanvasDraw {
    static func drawSymbol(
        _ symbol: LGChartSymbolShape,
        at center: CGPoint,
        radius: CGFloat,
        color: Color,
        seamColor: Color,
        in context: inout GraphicsContext,
        emphasized: Bool = false
    ) {
        let r = emphasized ? radius * 1.3 : radius
        if emphasized {
            let haloR = r * 2.15
            let halo = Path(ellipseIn: CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2))
            context.fill(halo, with: .color(color.opacity(0.22)))
            context.stroke(halo, with: .color(color.opacity(0.45)), lineWidth: 0.8)
        }
        let path = symbol.path(centeredAt: center, radius: r)
        switch symbol {
        case .ring:
            context.fill(path, with: .color(seamColor))
            context.stroke(path, with: .color(color), lineWidth: emphasized ? 2.2 : 1.7)
        case .cross:
            context.stroke(path, with: .color(seamColor), style: StrokeStyle(lineWidth: emphasized ? 4.0 : 3.2, lineCap: .round))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: emphasized ? 2.2 : 1.7, lineCap: .round))
        default:
            context.fill(path, with: .color(color))
            context.stroke(path, with: .color(seamColor), lineWidth: emphasized ? 1.8 : 1.2)
        }
    }

    /// Draws a translucent Liquid Glass bar with tinted gradient body, top/leading specular glaze, and luminous rim.
    static func fillGlassBar(
        rect: CGRect,
        cornerRadius: CGFloat,
        color: Color,
        orientation: LGChartOrientation = .vertical,
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        emphasized: Bool = false,
        in context: inout GraphicsContext
    ) {
        guard rect.width > 0.5, rect.height > 0.5 else { return }
        let path = Path(roundedRect: rect, cornerRadius: cornerRadius)
        if style != .liquidGlass {
            context.fill(path, with: .color(color.opacity(emphasized ? 0.96 : 0.78)))
            return
        }

        let isDark = scheme == .dark
        let start = CGPoint(x: rect.minX, y: rect.minY)
        let end = orientation == .vertical
            ? CGPoint(x: rect.minX, y: rect.maxY)
            : CGPoint(x: rect.maxX, y: rect.minY)

        if emphasized {
            let glowRect = rect.insetBy(dx: -1.5, dy: -1.5)
            context.fill(
                Path(roundedRect: glowRect, cornerRadius: cornerRadius + 1.5),
                with: .color(color.opacity(isDark ? 0.28 : 0.18))
            )
        }

        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    color.opacity(emphasized ? (isDark ? 0.94 : 0.88) : (isDark ? 0.78 : 0.72)),
                    color.opacity(emphasized ? (isDark ? 0.66 : 0.58) : (isDark ? 0.44 : 0.40)),
                ]),
                startPoint: start,
                endPoint: end
            )
        )

        // Subtle glass specular glaze along the lit leading/top edge
        let sheenEnd = orientation == .vertical
            ? CGPoint(x: rect.minX, y: rect.minY + min(rect.height * 0.55, 28))
            : CGPoint(x: rect.minX + min(rect.width * 0.55, 28), y: rect.minY)
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(isDark ? (emphasized ? 0.30 : 0.20) : (emphasized ? 0.48 : 0.34)),
                    Color.white.opacity(0.0),
                ]),
                startPoint: start,
                endPoint: sheenEnd
            )
        )

        // Crisp translucent rim highlight
        context.stroke(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(isDark ? (emphasized ? 0.52 : 0.32) : (emphasized ? 0.85 : 0.62)),
                    color.opacity(isDark ? 0.55 : 0.35),
                ]),
                startPoint: start,
                endPoint: end
            ),
            lineWidth: emphasized ? 1.15 : 0.75
        )
    }

    /// Strokes a chart curve with a soft luminous Liquid Glass under-glow pass.
    static func drawGlassLine(
        path: Path,
        color: Color,
        lineWidth: CGFloat,
        dash: [CGFloat] = [],
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        in context: inout GraphicsContext
    ) {
        if style == .liquidGlass {
            context.stroke(
                path,
                with: .color(color.opacity(scheme == .dark ? 0.28 : 0.16)),
                style: StrokeStyle(lineWidth: lineWidth + 4.0, lineCap: .round, lineJoin: .round, dash: dash)
            )
        }
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round, dash: dash)
        )
    }

    /// Fills an area band with a multi-stop translucent Liquid Glass sheen gradient.
    static func fillGlassArea(
        path: Path,
        topY: CGFloat = 0,
        bottomY: CGFloat,
        color: Color,
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        stacked: Bool = false,
        in context: inout GraphicsContext
    ) {
        let isDark = scheme == .dark
        let stops: [Color]
        if style == .liquidGlass {
            if stacked {
                stops = [
                    color.opacity(isDark ? 0.56 : 0.46),
                    color.opacity(isDark ? 0.34 : 0.26),
                    color.opacity(isDark ? 0.16 : 0.10),
                ]
            } else {
                stops = [
                    color.opacity(isDark ? 0.38 : 0.30),
                    color.opacity(isDark ? 0.16 : 0.12),
                    color.opacity(0.01),
                ]
            }
        } else {
            stops = [
                color.opacity(stacked ? (isDark ? 0.58 : 0.48) : (isDark ? 0.28 : 0.20)),
                color.opacity(stacked ? (isDark ? 0.24 : 0.16) : 0.01),
            ]
        }
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: stops),
                startPoint: CGPoint(x: 0, y: topY),
                endPoint: CGPoint(x: 0, y: max(topY + 1, bottomY))
            )
        )
    }

    /// Draws a translucent liquid-glass droplet orb (for bubble/scatter plots).
    static func drawGlassOrb(
        center: CGPoint,
        radius: CGFloat,
        color: Color,
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        emphasized: Bool = false,
        in context: inout GraphicsContext
    ) {
        let r = emphasized ? radius * 1.16 : radius
        let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
        let circle = Path(ellipseIn: rect)
        if style != .liquidGlass {
            context.fill(circle, with: .color(color.opacity(emphasized ? 0.85 : 0.48)))
            context.stroke(circle, with: .color(color), lineWidth: emphasized ? 2.0 : 1.2)
            return
        }
        let isDark = scheme == .dark
        if emphasized {
            let halo = Path(ellipseIn: rect.insetBy(dx: -3.5, dy: -3.5))
            context.fill(halo, with: .color(color.opacity(isDark ? 0.26 : 0.18)))
        }
        let glintCenter = CGPoint(x: center.x - r * 0.32, y: center.y - r * 0.32)
        context.fill(
            circle,
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity(isDark ? 0.55 : 0.78),
                    color.opacity(emphasized ? 0.82 : 0.56),
                    color.opacity(emphasized ? 0.62 : 0.32),
                ]),
                center: glintCenter,
                startRadius: max(0.5, r * 0.08),
                endRadius: r * 1.35
            )
        )
        context.stroke(
            circle,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(isDark ? 0.65 : 0.90),
                    color.opacity(0.75),
                ]),
                startPoint: CGPoint(x: rect.minX, y: rect.minY),
                endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
            ),
            lineWidth: emphasized ? 1.8 : 1.0
        )
    }

    /// Draws a luminous vertical glass crosshair beam fading gently at top and bottom.
    static func drawGlassCrosshair(
        x: CGFloat,
        height: CGFloat,
        accent: Color,
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        in context: inout GraphicsContext
    ) {
        if style == .liquidGlass {
            let beam = Path(CGRect(x: x - 3.5, y: 0, width: 7, height: height))
            context.fill(
                beam,
                with: .linearGradient(
                    Gradient(colors: [
                        accent.opacity(0.0),
                        accent.opacity(scheme == .dark ? 0.16 : 0.11),
                        accent.opacity(0.0),
                    ]),
                    startPoint: CGPoint(x: x, y: 0),
                    endPoint: CGPoint(x: x, y: height)
                )
            )
            var core = Path()
            core.move(to: CGPoint(x: x, y: 0))
            core.addLine(to: CGPoint(x: x, y: height))
            context.stroke(
                core,
                with: .linearGradient(
                    Gradient(colors: [
                        accent.opacity(0.15),
                        accent.opacity(0.75),
                        accent.opacity(0.15),
                    ]),
                    startPoint: CGPoint(x: x, y: 0),
                    endPoint: CGPoint(x: x, y: height)
                ),
                style: StrokeStyle(lineWidth: 1.1)
            )
        } else {
            var rule = Path()
            rule.move(to: CGPoint(x: x, y: 0))
            rule.addLine(to: CGPoint(x: x, y: height))
            context.stroke(
                rule,
                with: .color(accent.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1, dash: [3, 3])
            )
        }
    }

    /// Draws a glass-beveled heatmap tile with subtle top specular sheen.
    static func fillGlassHeatCell(
        rect: CGRect,
        cornerRadius: CGFloat,
        color: Color,
        scheme: ColorScheme,
        style: LGChartStyle = .liquidGlass,
        emphasized: Bool = false,
        in context: inout GraphicsContext
    ) {
        let path = Path(roundedRect: rect, cornerRadius: cornerRadius)
        context.fill(path, with: .color(color))
        guard style == .liquidGlass else {
            if emphasized {
                context.stroke(path, with: .color(.primary.opacity(0.85)), lineWidth: 1.5)
            }
            return
        }
        let isDark = scheme == .dark
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(isDark ? 0.18 : 0.34),
                    Color.clear,
                ]),
                startPoint: CGPoint(x: rect.minX, y: rect.minY),
                endPoint: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.15)
            )
        )
        context.stroke(
            path,
            with: .color(emphasized ? Color.white.opacity(isDark ? 0.92 : 0.95) : Color.white.opacity(isDark ? 0.14 : 0.38)),
            lineWidth: emphasized ? 1.6 : 0.55
        )
    }

    static func seamColor(theme: LGThemeTokens, scheme: ColorScheme) -> Color {
        theme.windowBase.opacity(scheme == .dark ? 0.88 : 0.92)
    }
}

/// Translucent optical glass well wrapping a chart's plot area when `lgChartStyle == .liquidGlass`.
struct LGChartPlotWellModifier: ViewModifier {
    var radius: CGFloat = LG.Radius.sm
    var cornerRadiusOverride: CGFloat? = nil
    var padding: EdgeInsets = EdgeInsets(top: 10, leading: 10, bottom: 8, trailing: 10)

    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadiusOverride, base: radius, config: config)
        let effectivePadding = overrides.resolvedContentInsets(fallback: padding)
        let effectiveStyle = chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
        switch effectiveStyle {
        case .minimal:
            content
        case .solid:
            content
                .padding(effectivePadding)
                .background {
                    let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                    shape
                        .fill(theme.windowBase.opacity(scheme == .dark ? 0.45 : 0.55))
                        .overlay {
                            shape.strokeBorder(theme.border.opacity(0.35), lineWidth: config.borderWidth(0.6))
                        }
                }
        case .liquidGlass:
            // Borderless airy plot breathing directly inside `.lgCard()` — only an ultra-soft
            // luminous top veil so glass cards never suffer from boxy double-bordered inner frames.
            let isDark = scheme == .dark
            let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            content
                .padding(effectivePadding)
                .background {
                    if !reduceTransparency {
                        shape
                            .fill(
                                LinearGradient(
                                    colors: isDark
                                        ? [Color.white.opacity(0.035), Color.clear]
                                        : [Color.white.opacity(0.22), Color.clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}

extension View {
    func lgChartPlotWell(
        radius: CGFloat = LG.Radius.sm,
        cornerRadiusOverride: CGFloat? = nil,
        padding: EdgeInsets = EdgeInsets(top: 10, leading: 10, bottom: 8, trailing: 10)
    ) -> some View {
        modifier(LGChartPlotWellModifier(radius: radius, cornerRadiusOverride: cornerRadiusOverride, padding: padding))
    }
}

/// Subtle horizontal dashed gridlines aligned with `scale.ticks`.
struct LGChartHorizontalGridlines: View {
    let scale: LGChartMath.AxisScale
    let size: CGSize

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let span = max(0.0001, scale.maxValue - scale.minValue)
        let opacity = contrast == .increased
            ? (scheme == .dark ? 0.48 : 0.56)
            : (scheme == .dark ? 0.20 : 0.28)
        Canvas { ctx, canvasSize in
            for tick in scale.ticks {
                let y = canvasSize.height * (1 - CGFloat((tick - scale.minValue) / span))
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: canvasSize.width, y: y))
                let isZero = abs(tick) < span * 1e-6 && scale.minValue < 0 && scale.maxValue > 0
                ctx.stroke(
                    path,
                    with: .color(theme.border.opacity(isZero ? min(1, opacity * 1.6) : opacity)),
                    style: StrokeStyle(lineWidth: isZero ? 0.9 : 0.6, dash: isZero ? [] : [4, 4])
                )
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Vertical Y-axis tick labels hidden from VoiceOver and aligned cleanly to trailing (default) or leading edge.
struct LGChartYAxisLabels: View {
    let scale: LGChartMath.AxisScale
    let position: LGChartAxisPosition
    let height: CGFloat
    var formatter: ((Double) -> String)?

    @Environment(\.lgComponentConfig) private var config

    var body: some View {
        if position != .hidden {
            let span = max(0.0001, scale.maxValue - scale.minValue)
            let width: CGFloat = 40
            let labelHeight = max(12, config.scaledFont(12))
            let halfLabel = labelHeight * 0.5
            let textAlignment: Alignment = position == .trailing ? .leading : .trailing
            let stackAlignment: Alignment = position == .trailing ? .topLeading : .topTrailing

            ZStack(alignment: stackAlignment) {
                ForEach(Array(scale.ticks.enumerated()), id: \.offset) { _, tick in
                    let rawY = height * (1 - CGFloat((tick - scale.minValue) / span))
                    let yOffset = min(max(0, rawY - halfLabel), max(0, height - labelHeight))
                    let text = formatter?(tick) ?? LGChartMath.formatAxisValue(tick)
                    Text(text)
                        .font(.system(size: config.scaledFont(9.5), design: config.fontDesign).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(width: width, height: labelHeight, alignment: textAlignment)
                        .offset(y: yOffset)
                }
            }
            .frame(width: width, height: height, alignment: stackAlignment)
            .accessibilityHidden(true)
        }
    }
}

/// Horizontal X-axis labels with automatic stride thinning so labels never collide.
struct LGChartXAxisLabels: View {
    let labels: [String]
    let slotCount: Int
    let highlightedIndex: Int?
    var bandCentered: Bool = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    var body: some View {
        let resolvedAccent = overrides.resolvedTint(fallback: theme.accent)
        if !labels.isEmpty {
            GeometryReader { geo in
                let slots = max(1, max(slotCount, labels.count))
                let maxVisible = max(2, Int(floor(geo.size.width / 46)))
                let strideStep = labels.count > maxVisible ? Int(ceil(Double(labels.count) / Double(maxVisible))) : 1
                ForEach(Array(labels.enumerated()), id: \.offset) { idx, label in
                    let show = idx == 0 || idx == labels.count - 1 || idx.isMultiple(of: strideStep) || highlightedIndex == idx
                    if show {
                        let x: CGFloat = if bandCentered {
                            geo.size.width * (CGFloat(idx) + 0.5) / CGFloat(slots)
                        } else if slots > 1 {
                            geo.size.width * CGFloat(idx) / CGFloat(slots - 1)
                        } else {
                            geo.size.width * 0.5
                        }
                        Text(label)
                            .font(.system(size: config.scaledFont(9.5), weight: highlightedIndex == idx ? .semibold : .regular, design: config.fontDesign))
                            .foregroundStyle(highlightedIndex == idx ? resolvedAccent : .secondary)
                            .lineLimit(1)
                            .fixedSize()
                            .position(x: min(max(14, x), max(14, geo.size.width - 14)), y: geo.size.height * 0.5)
                    }
                }
            }
            .frame(height: 15)
            .accessibilityHidden(true)
        }
    }
}

/// Renders horizontal reference lines and threshold bands inside a plot area.
struct LGChartHorizontalAnnotations: View {
    let scale: LGChartMath.AxisScale
    let size: CGSize
    let referenceLines: [LGChartReferenceLine]
    let thresholdBands: [LGChartThresholdBand]

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    var body: some View {
        let span = max(0.0001, scale.maxValue - scale.minValue)
        let defaultBandTint = overrides.resolvedTint(fallback: theme.accent)
        ZStack(alignment: .topLeading) {
            ForEach(thresholdBands) { band in
                if band.lower.isFinite, band.upper.isFinite {
                    let yTop = size.height * (1 - CGFloat((band.upper - scale.minValue) / span))
                    let yBot = size.height * (1 - CGFloat((band.lower - scale.minValue) / span))
                    let clampedTop = min(max(0, min(yTop, yBot)), size.height)
                    let clampedBot = min(max(0, max(yTop, yBot)), size.height)
                    let bandHeight = max(0, clampedBot - clampedTop)
                    let tint = band.color ?? defaultBandTint
                    if bandHeight > 0.5 {
                        Rectangle()
                            .fill(tint.opacity(0.10))
                            .frame(width: size.width, height: bandHeight)
                            .overlay(alignment: .topLeading) {
                                if let label = band.label {
                                    Text(label)
                                        .font(.system(size: config.scaledFont(9), weight: .medium, design: config.fontDesign))
                                        .foregroundStyle(tint)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .offset(x: 4, y: 2)
                                }
                            }
                            .offset(y: clampedTop)
                    }
                }
            }

            ForEach(referenceLines) { ref in
                if ref.value.isFinite {
                    let y = size.height * (1 - CGFloat((ref.value - scale.minValue) / span))
                    if y >= -2 && y <= size.height + 2 {
                        let clampedY = min(max(0, y), size.height)
                        let tint = ref.color ?? theme.warning
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: clampedY))
                            p.addLine(to: CGPoint(x: size.width, y: clampedY))
                        }
                        .stroke(
                            tint.opacity(0.85),
                            style: StrokeStyle(lineWidth: 1.1, dash: ref.dash.dashPattern)
                        )
                        if let label = ref.label {
                            Text(label)
                                .font(.system(size: config.scaledFont(9), weight: .semibold, design: config.fontDesign))
                                .foregroundStyle(tint)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(
                                    Capsule().fill(theme.windowBase.opacity(0.88))
                                )
                                .position(x: min(max(36, size.width - 38), size.width - 10), y: max(9, clampedY - 9))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// High-contrast floating glass callout clamped inside the plot bounds.
struct LGChartCalloutItem: Identifiable {
    let id: String
    let label: String
    let value: String
    let style: LGChartSeriesStyle?
    let color: Color?

    init(id: String, label: String, value: String, style: LGChartSeriesStyle? = nil, color: Color? = nil) {
        self.id = id
        self.label = label
        self.value = value
        self.style = style
        self.color = color
    }
}

struct LGChartCallout: View {
    let title: String?
    let items: [LGChartCalloutItem]
    let anchorX: CGFloat
    let anchorY: CGFloat
    let plotSize: CGSize
    var width: CGFloat = 148
    var cornerRadius: CGFloat? = nil

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    var body: some View {
        let halfW = width * 0.5
        let clampedX: CGFloat = {
            let preferred = anchorX > plotSize.width * 0.62
                ? anchorX - halfW - 10
                : anchorX + halfW + 10
            return min(max(halfW + 4, preferred), max(halfW + 4, plotSize.width - halfW - 4))
        }()
        let estimatedH = CGFloat(24 + items.count * 17)
        let clampedY = min(max(estimatedH * 0.5 + 4, anchorY), max(estimatedH * 0.5 + 4, plotSize.height - estimatedH * 0.5 - 4))
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let popoverConfig: LGComponentConfig = {
            var next = config
            next.corners = .standard
            next.customCardRadius = explicitRadius
            return next
        }()

        let bodyStack = VStack(alignment: .leading, spacing: 3.5) {
            if let title, !title.isEmpty {
                Text(title)
                    .font(.system(size: config.scaledFont(10), weight: .semibold, design: config.fontDesign))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            ForEach(items) { item in
                HStack(spacing: 5) {
                    if let style = item.style {
                        LGChartStyleSwatch(style: style, showsDash: false, showsSymbol: true)
                    } else if let color = item.color {
                        Circle().fill(color).frame(width: 6, height: 6)
                    }
                    Text(item.label)
                        .font(.system(size: config.scaledFont(10), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(item.value)
                        .font(.system(size: config.scaledFont(10), weight: .semibold, design: config.fontDesign).monospacedDigit())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: width)

        Group {
            if let explicitRadius {
                bodyStack.background {
                    if explicitRadius >= 2 {
                        Color.clear.lgPopoverGlass(radius: explicitRadius)
                            .environment(\.lgComponentConfig, popoverConfig)
                    } else {
                        RoundedRectangle(cornerRadius: explicitRadius, style: .continuous)
                            .fill(theme.windowBase.opacity(0.96))
                    }
                }
            } else {
                bodyStack.lgPopoverGlass(radius: LG.Radius.sm)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.65), Color.white.opacity(0.12)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: config.borderWidth(0.7)
                )
                .allowsHitTesting(false)
        }
        .zIndex(LGLayer.floating)
        .position(x: clampedX, y: clampedY)
        .allowsHitTesting(false)
    }
}

/// Empty-state placeholder shown when a chart receives zero valid points.
struct LGChartEmptyView: View {
    let height: CGFloat
    @Environment(\.lgComponentConfig) private var config

    var body: some View {
        Text(LGStrings.text("lg.chart.empty", defaultValue: "暂无数据"))
            .font(.system(size: config.scaledFont(12), design: config.fontDesign))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: height)
    }
}

/// View modifier adding keyboard arrow (`←`/`→`/`Home`/`End`/`↑`/`↓`) navigation with >50 point bucketing.
struct LGChartKeyboardNavModifier: ViewModifier {
    let itemCount: Int
    @Binding var activeIndex: Int?
    let onIndexChange: ((Int?) -> Void)?
    let onVerticalStep: ((Int) -> Void)?

    @ViewBuilder
    func body(content: Content) -> some View {
        if itemCount > 0 {
            content
                .focusable()
                .focusEffectDisabled()
                .onKeyPress(keys: [.leftArrow, .rightArrow, .home, .end, .upArrow, .downArrow, .escape]) { press in
                    switch press.key {
                    case .leftArrow:
                        let next = LGChartMath.stepIndex(current: activeIndex, delta: -1, count: itemCount)
                        activeIndex = next
                        onIndexChange?(next)
                        return .handled
                    case .rightArrow:
                        let next = LGChartMath.stepIndex(current: activeIndex, delta: 1, count: itemCount)
                        activeIndex = next
                        onIndexChange?(next)
                        return .handled
                    case .home:
                        activeIndex = 0
                        onIndexChange?(0)
                        return .handled
                    case .end:
                        let last = max(0, itemCount - 1)
                        activeIndex = last
                        onIndexChange?(last)
                        return .handled
                    case .upArrow:
                        if let onVerticalStep {
                            onVerticalStep(-1)
                            return .handled
                        }
                        return .ignored
                    case .downArrow:
                        if let onVerticalStep {
                            onVerticalStep(1)
                            return .handled
                        }
                        return .ignored
                    case .escape:
                        activeIndex = nil
                        onIndexChange?(nil)
                        return .handled
                    default:
                        return .ignored
                    }
                }
        } else {
            content
        }
    }
}

extension View {
    func lgChartKeyboardNavigation(
        itemCount: Int,
        activeIndex: Binding<Int?>,
        onIndexChange: ((Int?) -> Void)? = nil,
        onVerticalStep: ((Int) -> Void)? = nil
    ) -> some View {
        modifier(LGChartKeyboardNavModifier(
            itemCount: itemCount,
            activeIndex: activeIndex,
            onIndexChange: onIndexChange,
            onVerticalStep: onVerticalStep
        ))
    }

    /// Scroll-safe plot scrubbing gesture that never traps vertical `ScrollView` flicks.
    func lgChartScrubGesture(
        onScrub: @escaping (CGPoint) -> Void,
        onEnd: @escaping () -> Void
    ) -> some View {
        modifier(LGChartScrubGestureModifier(onScrub: onScrub, onEnd: onEnd))
    }
}

/// Shared chart motion helper honoring `reduceMotion`, `LGComponentConfig.motion`, and `LGComponentOverrides.animationScale`.
enum LGChartMotion {
    static func transition(
        base: Double = 0.16,
        config: LGComponentConfig,
        overrides: LGComponentOverrides,
        reduceMotion: Bool
    ) -> Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return LGMotion.easeOut(overrides.scaledDuration(base))
    }

    static func spring(
        base: Double = 0.22,
        config: LGComponentConfig,
        overrides: LGComponentOverrides,
        reduceMotion: Bool
    ) -> Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return LGMotion.springy(overrides.scaledDuration(base))
    }
}

/// Scroll-friendly scrub gesture:
/// - macOS: pointer hover already handles immediate scrubbing; click-drag requires 8pt horizontal intent so vertical scrolls stay unblocked.
/// - iOS/iPadOS: brief 120ms long-press sequenced before drag lets vertical `ScrollView` flicks pass through unimpeded.
struct LGChartScrubGestureModifier: ViewModifier {
    let onScrub: (CGPoint) -> Void
    let onEnd: () -> Void

    #if os(macOS)
    @State private var isHorizontalScrubActive = false
    #endif

    func body(content: Content) -> some View {
        #if os(macOS)
        content.gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { drag in
                    if !isHorizontalScrubActive {
                        guard abs(drag.translation.width) >= abs(drag.translation.height) else { return }
                        isHorizontalScrubActive = true
                    }
                    onScrub(drag.location)
                }
                .onEnded { _ in
                    if isHorizontalScrubActive {
                        isHorizontalScrubActive = false
                        onEnd()
                    }
                }
        )
        #else
        content.gesture(
            LongPressGesture(minimumDuration: 0.12)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .onChanged { value in
                    if case .second(true, let drag?) = value {
                        onScrub(drag.location)
                    }
                }
                .onEnded { _ in
                    onEnd()
                }
        )
        #endif
    }
}
