import CoreGraphics
import Foundation
import LiquidGlassUI
import SwiftUI
import Testing

struct ChartsTests {
    // MARK: - Monotone Cubic Spline (Fritsch-Carlson)

    @Test("Monotone cubic spline never overshoots adjacent segment Y bounds even on sharp spikes")
    func monotoneCubicNoOvershootInvariant() {
        // Sharp spike and flat plateau — standard Catmull-Rom or natural cubic splines overshoot wildly here.
        let controlInput: [CGPoint] = [
            CGPoint(x: 0, y: 100),
            CGPoint(x: 40, y: 100),
            CGPoint(x: 80, y: 10),
            CGPoint(x: 120, y: 10),
            CGPoint(x: 160, y: 95),
            CGPoint(x: 200, y: 20),
            CGPoint(x: 240, y: 100),
        ]
        let samplesPerSeg = 20
        let sampled = LGChartMath.monotoneCubicPoints(controlInput, samplesPerSegment: samplesPerSeg)
        #expect(sampled.count == (controlInput.count - 1) * samplesPerSeg + 1)

        let globalMinY = controlInput.map(\.y).min()!
        let globalMaxY = controlInput.map(\.y).max()!

        for seg in 0..<(controlInput.count - 1) {
            let p0 = controlInput[seg]
            let p1 = controlInput[seg + 1]
            let segMinY = min(p0.y, p1.y)
            let segMaxY = max(p0.y, p1.y)
            for s in 0...samplesPerSeg {
                let pt = sampled[seg * samplesPerSeg + s]
                #expect(pt.x.isFinite && pt.y.isFinite)
                #expect(pt.y >= segMinY - 1e-4)
                #expect(pt.y <= segMaxY + 1e-4)
                #expect(pt.y >= globalMinY - 1e-4)
                #expect(pt.y <= globalMaxY + 1e-4)
            }
        }
    }

    @Test("Monotone cubic spline handles empty, single, and two-point inputs safely")
    func monotoneCubicEdgeCases() {
        #expect(LGChartMath.monotoneCubicPoints([]).isEmpty)
        let single = [CGPoint(x: 12, y: 34)]
        #expect(LGChartMath.monotoneCubicPoints(single) == single)
        let pair = [CGPoint(x: 0, y: 50), CGPoint(x: 100, y: 10)]
        let sampled = LGChartMath.monotoneCubicPoints(pair, samplesPerSegment: 8)
        #expect(sampled.first == pair.first)
        #expect(sampled.last == pair.last)
        #expect(sampled.allSatisfy { $0.y >= 10 - 1e-4 && $0.y <= 50 + 1e-4 })
    }

    // MARK: - Histogram & KDE

    @Test("Histogram binning accounts for every finite observation and ignores NaN/Infinity")
    func histogramBinningAccuracy() {
        let values: [Double] = [
            12, 14, 15, 18, 19, 21, 22, 23, 25, 27, 29, 31, 35, 42, 48, 52, .nan, .infinity, -.infinity,
        ]
        let bins = LGChartMath.histogramBins(values: values)
        #expect(!bins.isEmpty)
        let totalCount = bins.reduce(0) { $0 + $1.count }
        #expect(totalCount == 16)
        let totalFreq = bins.reduce(0.0) { $0 + $1.frequency }
        #expect(abs(totalFreq - 1.0) < 1e-9)
        for i in 1..<bins.count {
            #expect(abs(bins[i].lowerBound - bins[i - 1].upperBound) < 1e-9)
        }

        // Custom bin count request
        let custom = LGChartMath.histogramBins(values: Array(1...100).map(Double.init), binCount: 10)
        #expect(custom.reduce(0) { $0 + $1.count } == 100)

        // Constant values & empty array
        let constant = LGChartMath.histogramBins(values: [42, 42, 42])
        #expect(constant.count == 1)
        #expect(constant[0].count == 3)
        #expect(LGChartMath.histogramBins(values: []).isEmpty)
        #expect(LGChartMath.histogramBins(values: [.nan, .infinity]).isEmpty)

        // Exact-multiple upper boundary must not spawn a spurious empty trailing bin
        let exactMultiples = LGChartMath.histogramBins(values: [0, 10, 20, 30, 40], binCount: 4)
        #expect(exactMultiples.count == 4)
        #expect(exactMultiples.reduce(0) { $0 + $1.count } == 5)
        #expect((exactMultiples.last?.count ?? 0) > 0)

        // Single-bin request and extreme finite magnitude overflow guard
        let singleBin = LGChartMath.histogramBins(values: [0, 10, 20, 30], binCount: 1)
        #expect(singleBin.count == 1)
        #expect(singleBin[0].count == 4)

        let extremeBins = LGChartMath.histogramBins(values: [-1e308, 1e308])
        #expect(!extremeBins.isEmpty)
        #expect(extremeBins.reduce(0) { $0 + $1.count } == 2)
    }

    @Test("Nice scale preserves micro-decimal precision and survives extreme finite spans without overflow")
    func niceScaleMicroAndExtremeBounds() {
        let micro = LGChartMath.niceScale(for: [0.00001, 0.00005], tickCount: 5, includeZero: false)
        #expect(micro.maxValue - micro.minValue < 0.001)
        #expect(micro.minValue <= 0.00001 + 1e-12)
        #expect(micro.maxValue >= 0.00005 - 1e-12)

        let singleMicro = LGChartMath.niceScale(for: [0.00005], tickCount: 4, includeZero: false)
        #expect(singleMicro.maxValue - singleMicro.minValue < 0.001)

        // [-1e308, 1e308] previously overflowed (upper - lower) to +infinity and trapped in Int(...)
        let extreme = LGChartMath.niceScale(for: [-1e308, 1e308], tickCount: 5, includeZero: true)
        #expect(extreme.ticks.count >= 2)
        #expect(extreme.ticks.allSatisfy { $0.isFinite })
    }

    @Test("KDE density curve produces smooth non-negative finite samples")
    func kdeDensityCurve() {
        let samples = [10.0, 12, 14, 15, 15, 16, 18, 22, 25, 30]
        let curve = LGChartMath.kdeBins(values: samples, steps: 24)
        #expect(curve.count == 25)
        #expect(curve.allSatisfy { $0.x.isFinite && $0.density.isFinite && $0.density >= 0 })
        #expect(LGChartMath.kdeBins(values: [5]).isEmpty)
    }

    // MARK: - Box Plot Statistics

    @Test("Box plot computes exact quartiles, IQR, Tukey whiskers, mean, and outliers")
    func boxPlotStatistics() throws {
        // 1..9 has Q1 = 3, median = 5, Q3 = 7, IQR = 4, fences = [-3, 13]; adding 25 produces one high outlier.
        let sample: [Double] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 25, .nan]
        let stats = try #require(LGChartMath.boxPlotStats(values: sample))
        #expect(stats.count == 10)
        #expect(stats.min == 1)
        #expect(stats.max == 25)
        #expect(abs(stats.median - 5.5) < 1e-9)
        #expect(abs(stats.q1 - 3.25) < 1e-9)
        #expect(abs(stats.q3 - 7.75) < 1e-9)
        #expect(abs(stats.iqr - 4.5) < 1e-9)
        #expect(stats.lowerWhisker == 1)
        #expect(stats.upperWhisker == 9)
        #expect(stats.outliers == [25])
        #expect(abs(stats.mean - 7.0) < 1e-9)

        // Single-value distribution
        let single = try #require(LGChartMath.boxPlotStats(values: [42]))
        #expect(single.min == 42 && single.max == 42 && single.median == 42 && single.outliers.isEmpty)

        // Empty or non-finite distribution returns nil
        #expect(LGChartMath.boxPlotStats(values: []) == nil)
        #expect(LGChartMath.boxPlotStats(values: [.nan, .infinity]) == nil)
    }

    // MARK: - Waterfall Cumulative Math

    @Test("Waterfall math tracks running cumulative start/end, subtotals, and auto net total")
    func waterfallCumulativeMath() {
        let items: [LGWaterfallItem] = [
            LGWaterfallItem(label: "Opening", value: 100, isTotal: true),
            LGWaterfallItem(label: "New Sales", value: 45),
            LGWaterfallItem(label: "Expansion", value: 20),
            LGWaterfallItem(label: "Churn", value: -30),
            LGWaterfallItem(label: "Subtotal", value: 0, isTotal: true),
            LGWaterfallItem(label: "Ops Cost", value: -15),
        ]
        let steps = LGChartMath.waterfallSteps(items: items, appendTotal: true, totalLabel: "Net")
        #expect(steps.count == 7)

        // Opening total
        #expect(steps[0].start == 0 && steps[0].end == 100 && steps[0].isTotal)
        // New Sales: 100 -> 145
        #expect(steps[1].start == 100 && steps[1].end == 145 && steps[1].isPositive)
        // Expansion: 145 -> 165
        #expect(steps[2].start == 145 && steps[2].end == 165)
        // Churn: 165 -> 135
        #expect(steps[3].start == 165 && steps[3].end == 135 && !steps[3].isPositive)
        // Subtotal auto-captures running 135 from 0
        #expect(steps[4].start == 0 && steps[4].end == 135 && steps[4].isTotal)
        // Ops Cost: 135 -> 120
        #expect(steps[5].start == 135 && steps[5].end == 120)
        // Auto Net Total: 0 -> 120
        #expect(steps[6].label == "Net" && steps[6].start == 0 && steps[6].end == 120 && steps[6].isTotal)

        // Empty input produces empty steps
        #expect(LGChartMath.waterfallSteps(items: []).isEmpty)
    }

    // MARK: - Linear Regression

    @Test("Linear regression recovers exact line parameters and R-squared")
    func linearRegressionAccuracy() throws {
        let pts = [(0.0, 2.0), (1.0, 5.0), (2.0, 8.0), (3.0, 11.0)]
        let fit = try #require(LGChartMath.linearRegression(points: pts))
        #expect(abs(fit.slope - 3.0) < 1e-9)
        #expect(abs(fit.intercept - 2.0) < 1e-9)
        #expect(abs(fit.rSquared - 1.0) < 1e-9)
        #expect(abs(fit.evaluate(at: 4.0) - 14.0) < 1e-9)
        // Vertical points (zero X variance) return nil safely
        #expect(LGChartMath.linearRegression(points: [(2.0, 1.0), (2.0, 5.0)]) == nil)
    }

    // MARK: - Bucketed Keyboard Navigation (>50 points)

    @Test("Bucketed navigation preserves exact indices up to 50 points and buckets larger datasets")
    func bucketedNavigation() {
        #expect(LGChartMath.bucketIndices(count: 0).isEmpty)
        #expect(LGChartMath.bucketIndices(count: 1) == [0])
        #expect(LGChartMath.bucketIndices(count: 40) == Array(0..<40))
        #expect(LGChartMath.bucketIndices(count: 50) == Array(0..<50))

        let large = LGChartMath.bucketIndices(count: 250, maxBuckets: 25)
        #expect(large.count == 25)
        #expect(large.first == 0)
        #expect(large.last == 249)
        // Strictly increasing
        for i in 1..<large.count {
            #expect(large[i] > large[i - 1])
        }

        // Stepping forward & backward across bucketed dataset
        let firstStep = LGChartMath.stepIndex(current: nil, delta: 1, count: 250, maxBuckets: 25)
        #expect(firstStep == 0)
        let secondStep = LGChartMath.stepIndex(current: firstStep, delta: 1, count: 250, maxBuckets: 25)
        #expect(secondStep == large[1])
        let backStep = LGChartMath.stepIndex(current: secondStep, delta: -1, count: 250, maxBuckets: 25)
        #expect(backStep == 0)

        // Nearest index mapping
        #expect(LGChartMath.nearestIndex(forX: -10, in: 200, count: 5) == 0)
        #expect(LGChartMath.nearestIndex(forX: 100, in: 200, count: 5) == 2)
        #expect(LGChartMath.nearestIndex(forX: 999, in: 200, count: 5) == 4)
        #expect(LGChartMath.nearestIndex(forX: 50, in: 200, count: 0) == nil)
    }

    // MARK: - Multi-Chart Sync Group

    @MainActor
    @Test("LGChartSyncGroup propagates active cursor updates and isolates clear by sourceID")
    func chartSyncGroupLifecycle() {
        let group = LGChartSyncGroup()
        #expect(group.activeIndex == nil)
        #expect(group.activeLabel == nil)

        group.update(index: 3, label: "Thu", value: 240, sourceID: "chart-a")
        #expect(group.activeIndex == 3)
        #expect(group.activeLabel == "Thu")
        #expect(group.activeValue == 240)
        #expect(group.sourceID == "chart-a")

        // Clearing from a non-owning source must not wipe active cursor from chart-a
        group.clear(sourceID: "chart-b")
        #expect(group.activeIndex == 3)

        // Owning source clears cleanly
        group.clear(sourceID: "chart-a")
        #expect(group.activeIndex == nil)
        #expect(group.activeLabel == nil)
        #expect(group.sourceID == nil)
    }

    // MARK: - Palette & Signed Formatting

    @Test("Chart palette wraps cleanly and signed value formatter adds explicit +/- signs")
    func paletteAndFormatting() {
        #expect(LGChartPalette.colors(for: .light).count == 8)
        #expect(LGChartPalette.colors(for: .dark).count == 8)
        #expect(LGChartPalette.colors(for: .dark, highContrast: true).count == 8)
        #expect(LGChartMath.formatSignedValue(42) == "+42")
        #expect(LGChartMath.formatSignedValue(-15.5) == "−15.5")
        #expect(LGChartMath.formatSignedValue(0) == "0")
        #expect(LGChartMath.formatSignedValue(.nan) == "—")
    }

    @Test("Chart style downgrades liquidGlass to solid when dynamic glass is unavailable")
    func chartStyleDynamicGlassFallback() {
        #expect(LGChartStyle.liquidGlass.resolved(usesDynamicGlass: true) == .liquidGlass)
        #expect(LGChartStyle.liquidGlass.resolved(usesDynamicGlass: false) == .solid)
        #expect(LGChartStyle.solid.resolved(usesDynamicGlass: false) == .solid)
        #expect(LGChartStyle.minimal.resolved(usesDynamicGlass: false) == .minimal)
    }

    @Test("Data checksum detects interior element mutations and canonicalizes signed zero")
    func dataChecksumDetectsInteriorMutations() {
        let base = [10.0, 20.0, 30.0, 40.0]
        let interiorChanged = [10.0, 25.0, 30.0, 40.0]
        #expect(LGChartMath.dataChecksum(base) != LGChartMath.dataChecksum(interiorChanged))
        #expect(LGChartMath.dataChecksum([0.0, 1.0]) == LGChartMath.dataChecksum([-0.0, 1.0]))
        #expect(LGChartMath.dataChecksum([1.0, .nan, 2.0]) == LGChartMath.dataChecksum([1.0, .infinity, 2.0]))
    }
}
