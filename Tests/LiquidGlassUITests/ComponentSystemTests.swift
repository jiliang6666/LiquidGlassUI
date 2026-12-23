import CoreGraphics
import Foundation
import LiquidGlassCore
import LiquidGlassUI
import Testing

struct ComponentSystemTests {
    @Test("LGComponentConfig clamps extreme scales and transforms radius/space/font/border")
    func componentConfigScalingAndClamping() {
        let clamped = LGComponentConfig(
            density: .compact,
            corners: .sharp,
            motion: .snappy,
            fontScale: 2.5,
            borderWidthScale: -1.0,
            shadowIntensity: 9.0
        )
        #expect(clamped.fontScale == 1.4)
        #expect(clamped.borderWidthScale == 0.0)
        #expect(clamped.shadowIntensity == 2.0)
        #expect(clamped.scaledRadius(2) == 2.0)
        #expect(abs(clamped.scaledRadius(10) - 4.5) < 0.001)
        #expect(abs(clamped.scaledSpace(20) - 17.0) < 0.001)
        #expect(clamped.borderWidth(1.0) == 0.0)

        let lowClamped = LGComponentConfig(fontScale: 0.2, borderWidthScale: 5.0, shadowIntensity: -0.5)
        #expect(lowClamped.fontScale == 0.8)
        #expect(lowClamped.borderWidthScale == 3.0)
        #expect(lowClamped.shadowIntensity == 0.0)

        let pill = LGComponentConfig(density: .spacious, corners: .pill)
        #expect(pill.scaledRadius(600) == 999)
        #expect(abs(pill.scaledRadius(12) - 24.0) < 0.001)
        #expect(abs(pill.scaledSpace(10) - 11.8) < 0.001)
    }

    @Test("LGTextStyle enforces typographic hierarchy and monospaced digits for metrics")
    func typographyHierarchy() {
        #expect(LGTextStyle.display.baseSize > LGTextStyle.title1.baseSize)
        #expect(LGTextStyle.title1.baseSize > LGTextStyle.title2.baseSize)
        #expect(LGTextStyle.title2.baseSize > LGTextStyle.title3.baseSize)
        #expect(LGTextStyle.body.baseSize > LGTextStyle.caption.baseSize)
        #expect(LGTextStyle.overline.defaultTracking > 0)
        #expect(LGTextStyle.metricLarge.usesMonospacedDigits)
        #expect(LGTextStyle.metric.usesMonospacedDigits)
        #expect(LGTextStyle.metricSmall.usesMonospacedDigits)
        #expect(!LGTextStyle.body.usesMonospacedDigits)
    }

    @Test("LGScrollBarMath computes thumb geometry and round-trips drag offsets accurately")
    func scrollBarMathRoundTrip() {
        // No overflow case
        let fit = LGScrollBarMath.thumbMetrics(viewportHeight: 500, contentHeight: 400, scrollOffset: 0)
        #expect(fit.maxScroll == 0)
        #expect(fit.maxThumbTravel == 0)
        #expect(fit.thumbY == 0)
        #expect(LGScrollBarMath.contentOffset(forThumbY: 120, metrics: fit) == 0)

        // Normal overflow case
        let metrics = LGScrollBarMath.thumbMetrics(viewportHeight: 400, contentHeight: 1600, scrollOffset: 600, trackPadding: 4)
        #expect(metrics.maxScroll == 1200)
        #expect(abs(metrics.thumbHeight - 98) < 0.001)
        #expect(abs(metrics.thumbY - metrics.maxThumbTravel * 0.5) < 0.001)
        #expect(abs(LGScrollBarMath.contentOffset(forThumbY: metrics.thumbY, metrics: metrics) - 600) < 0.001)

        // Clamping beyond endpoints
        #expect(LGScrollBarMath.contentOffset(forThumbY: -50, metrics: metrics) == 0)
        #expect(LGScrollBarMath.contentOffset(forThumbY: 10_000, metrics: metrics) == 1200)

        // Minimum thumb height enforced on huge content
        let tiny = LGScrollBarMath.thumbMetrics(viewportHeight: 300, contentHeight: 50_000, scrollOffset: 0, minThumbHeight: 28)
        #expect(tiny.thumbHeight == 28)
    }

    @Test("LGChartMath produces clean axis scales, plot coordinates, and compact labels")
    func chartMathUtilities() {
        let empty = LGChartMath.niceScale(for: [])
        #expect(empty.minValue == 0)
        #expect(empty.maxValue == 1)
        #expect(empty.ticks.count >= 2)

        let scale = LGChartMath.niceScale(for: [12, 185, 290], tickCount: 4, includeZero: true)
        #expect(scale.minValue == 0)
        #expect(scale.maxValue >= 290)
        #expect(scale.ticks.count >= 3)

        let points = LGChartMath.plotPoints(
            values: [0, 50, 100],
            minValue: 0,
            maxValue: 100,
            size: CGSize(width: 200, height: 100)
        )
        #expect(points.count == 3)
        #expect(points[0] == CGPoint(x: 0, y: 100))
        #expect(points[1] == CGPoint(x: 100, y: 50))
        #expect(points[2] == CGPoint(x: 200, y: 0))

        #expect(LGChartMath.plotPoints(values: [50], minValue: 0, maxValue: 100, size: CGSize(width: 100, height: 80)) == [CGPoint(x: 50, y: 40)])
        #expect(LGChartMath.formatAxisValue(0) == "0")
        #expect(LGChartMath.formatAxisValue(12.5) == "12.5")
        #expect(LGChartMath.formatAxisValue(2500) == "2.5k")
        #expect(LGChartMath.formatAxisValue(1_200_000) == "1.2M")
    }

    @MainActor
    @Test("LGMessageManager and LGNotificationManager enqueue and dismiss cleanly")
    func messageAndNotificationLifecycle() {
        let messages = LGMessageManager()
        #expect(messages.items.isEmpty)
        messages.post("First", tone: .info, duration: .zero)
        messages.post("Second", tone: .success, duration: .zero)
        #expect(messages.items.count == 2)
        let firstID = messages.items[0].id
        messages.remove(id: firstID)
        #expect(messages.items.count == 1)
        #expect(messages.items[0].text == "Second")

        let notifications = LGNotificationManager()
        #expect(notifications.items.isEmpty)
        notifications.post(title: "Sync", body: "Done", tone: .success, duration: .zero)
        #expect(notifications.items.count == 1)
        notifications.dismiss(id: notifications.items[0].id)
        #expect(notifications.items.isEmpty)
    }

    @Test("LGStrings resolves localized values and falls back to default for unknown keys")
    func localizationLookup() {
        let unknown = LGStrings.text("lg.nonexistent.key.test", defaultValue: "Fallback")
        #expect(unknown == "Fallback")
        let known = LGStrings.text("lg.scroll.pullToRefresh", defaultValue: "MISSING")
        #expect(known == "下拉刷新" || known == "Pull to refresh")
        let clear = LGStrings.text("lg.common.clear", defaultValue: "MISSING")
        #expect(clear == "清除选择" || clear == "Clear")
    }

    @Test("LGComponentOverrides enforces explicit > subtree > config > default resolution and clamps heights")
    func componentOverridesPrecedence() {
        let parent = LGComponentOverrides(controlSize: .large, controlHeight: 40, cornerRadius: 12, animationScale: 0.5)
        let child = LGComponentOverrides(controlHeight: 30)
        let merged = child.merged(over: parent)

        #expect(merged.controlSize == .large)
        #expect(merged.controlHeight == 30)
        #expect(merged.cornerRadius == 12)
        #expect(merged.animationScale == 0.5)

        // Height clamping and non-finite fallback
        #expect(merged.resolvedControlHeight(explicit: 44, fallback: 32) == 44)
        #expect(merged.resolvedControlHeight(fallback: 32) == 30)
        #expect(merged.resolvedControlHeight(explicit: 8, fallback: 32) == 16)
        #expect(merged.resolvedControlHeight(explicit: .nan, fallback: 32) == 32)
        #expect(merged.resolvedControlHeight(explicit: .infinity, fallback: 32) == 32)
        #expect(LGComponentOverrides.empty.resolvedControlHeight(fallback: 28) == 28)

        // Corner radius: explicit (including 0) > overrides.cornerRadius > config.scaledRadius(base)
        let pillConfig = LGComponentConfig(corners: .pill)
        #expect(merged.resolvedCornerRadius(explicit: 0, base: 8, config: pillConfig) == 0)
        #expect(merged.resolvedCornerRadius(explicit: 4, base: 8, config: pillConfig) == 4)
        #expect(merged.resolvedCornerRadius(explicit: -3, base: 8, config: pillConfig) == 0)
        #expect(merged.resolvedCornerRadius(base: 8, config: pillConfig) == 12)
        #expect(LGComponentOverrides.empty.resolvedCornerRadius(base: 8, config: pillConfig) == 16)
        #expect(LGComponentOverrides.empty.resolvedCornerRadius(base: 10, config: LGComponentConfig(corners: .sharp)) == 4.5)
    }
}
