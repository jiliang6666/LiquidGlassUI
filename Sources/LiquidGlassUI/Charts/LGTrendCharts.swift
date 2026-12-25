import LiquidGlassCore
import SwiftUI

// MARK: - LGLineSeries & LGLineChart

/// Named data series for `LGLineChart` with optional dual-channel dash and symbol overrides.
public struct LGLineSeries: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let values: [Double]
    public var color: Color?
    public var showsArea: Bool
    public var dash: LGChartDashStyle?
    public var symbol: LGChartSymbolShape?
    public var unit: String?

    public init(
        id: String? = nil,
        name: String,
        values: [Double],
        color: Color? = nil,
        showsArea: Bool = true,
        dash: LGChartDashStyle? = nil,
        symbol: LGChartSymbolShape? = nil,
        unit: String? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.values = values
        self.color = color
        self.showsArea = showsArea
        self.dash = dash
        self.symbol = symbol
        self.unit = unit
    }
}

/// Multi-series line chart with monotone cubic interpolation, trailing Y-axis alignment,
/// dual-channel dash + symbol encoding, reference lines/bands, crosshair scrubbing,
/// multi-chart sync, keyboard navigation, and an accessible data table toggle.
public struct LGLineChart: View {
    public let labels: [String]
    public let series: [LGLineSeries]
    public var height: CGFloat
    public var lineWidth: CGFloat
    public var includeZero: Bool
    public var curve: LGChartCurveStyle
    public var yAxisPosition: LGChartAxisPosition
    public var fixedDomain: ClosedRange<Double>?
    public var showsSymbols: Bool?
    public var enableDashChannel: Bool
    public var referenceLines: [LGChartReferenceLine]
    public var thresholdBands: [LGChartThresholdBand]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool
    public var syncID: String?

    @State private var hiddenSeriesIDs: Set<String> = []
    @State private var localHoveredIndex: Int?
    @State private var showDataTable = false
    @State private var focusedSeriesCursor = 0

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartSyncGroup) private var syncGroup
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        labels: [String],
        series: [LGLineSeries],
        height: CGFloat = 190,
        lineWidth: CGFloat = 2.0,
        includeZero: Bool = true,
        curve: LGChartCurveStyle = .monotone,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        showsSymbols: Bool? = nil,
        enableDashChannel: Bool = true,
        referenceLines: [LGChartReferenceLine] = [],
        thresholdBands: [LGChartThresholdBand] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = false,
        syncID: String? = nil
    ) {
        self.labels = labels
        self.series = series
        self.height = height
        self.lineWidth = lineWidth
        self.includeZero = includeZero
        self.curve = curve
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.showsSymbols = showsSymbols
        self.enableDashChannel = enableDashChannel
        self.referenceLines = referenceLines
        self.thresholdBands = thresholdBands
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
        self.syncID = syncID
    }

    private var chartSourceID: String {
        syncID ?? title ?? "line-\(series.map(\.id).joined(separator: "-"))"
    }

    private var activeIndex: Int? {
        if let synced = syncGroup?.activeIndex {
            return synced
        }
        return localHoveredIndex
    }

    private var visibleSeries: [(offset: Int, element: LGLineSeries)] {
        Array(series.enumerated()).filter { !hiddenSeriesIDs.contains($0.element.id) }
    }

    private func styleFor(_ idx: Int, _ item: LGLineSeries) -> LGChartSeriesStyle {
        LGChartSeriesStyle.resolved(
            at: idx,
            overrideColor: item.color ?? (idx == 0 ? overrides.tint : nil),
            overrideDash: item.dash,
            overrideSymbol: item.symbol,
            scheme: scheme,
            theme: theme,
            highContrast: contrast == .increased,
            enableDashChannel: enableDashChannel && series.count > 1
        )
    }

    private func updateHover(_ index: Int?, maxPoints: Int) {
        let clamped = index.map { min(max(0, $0), max(0, maxPoints - 1)) }
        guard clamped != localHoveredIndex else { return }
        localHoveredIndex = clamped
        if let syncGroup {
            if let clamped {
                let label = clamped < labels.count ? labels[clamped] : "#\(clamped + 1)"
                let primaryVal = visibleSeries.first.flatMap { clamped < $0.element.values.count ? $0.element.values[clamped] : nil }
                syncGroup.update(index: clamped, label: label, value: primaryVal, sourceID: chartSourceID)
            } else {
                syncGroup.clear(sourceID: chartSourceID)
            }
        }
    }

    public var body: some View {
        let maxPoints = max(labels.count, series.map(\.values.count).max() ?? 0)
        let refValues = referenceLines.map(\.value) + thresholdBands.flatMap { [$0.lower, $0.upper] }
        let allValues = visibleSeries.flatMap { $0.element.values } + refValues
        let scale = LGChartMath.niceScale(for: allValues, fixedDomain: fixedDomain, tickCount: 4, includeZero: includeZero)
        let clampedActive = activeIndex.flatMap { $0 < maxPoints ? $0 : nil }
        let renderSymbols = showsSymbols ?? (effectiveChartStyle != .liquidGlass && maxPoints <= 16)
        let plotHeight = max(84, height - 34)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let liveMetric: (value: String?, caption: String?) = {
            guard let primary = visibleSeries.first, !primary.element.values.isEmpty else {
                return (nil, nil)
            }
            let suffix = primary.element.unit ?? unit ?? ""
            if let idx = clampedActive, idx < primary.element.values.count {
                let xLabel = idx < labels.count ? labels[idx] : "#\(idx + 1)"
                let formatted = LGChartMath.formatAxisValue(primary.element.values[idx]) + (suffix.isEmpty ? "" : " \(suffix)")
                return (formatted, "\(xLabel) · \(primary.element.name)")
            }
            let lastIdx = primary.element.values.count - 1
            let xLabel = lastIdx < labels.count ? labels[lastIdx] : "#\(lastIdx + 1)"
            let formatted = LGChartMath.formatAxisValue(primary.element.values[lastIdx]) + (suffix.isEmpty ? "" : " \(suffix)")
            return (formatted, "\(xLabel) · \(primary.element.name)")
        }()

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: liveMetric.value,
                metricCaption: liveMetric.caption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if !series.isEmpty {
                let entries = series.enumerated().map { idx, item in
                    LGChartLegendEntry(
                        id: item.id,
                        title: item.name,
                        style: styleFor(idx, item),
                        showsDash: true,
                        showsSymbol: renderSymbols,
                        isHidden: hiddenSeriesIDs.contains(item.id)
                    )
                }
                let hint: String? = clampedActive.map { idx in
                    idx < labels.count ? labels[idx] : "#\(idx + 1)"
                }
                LGChartLegendStrip(entries: entries, trailingHint: hint) { toggledID in
                    withAnimation(LGChartMotion.transition(base: 0.16, config: config, overrides: overrides, reduceMotion: reduceMotion)) {
                        if hiddenSeriesIDs.contains(toggledID) {
                            hiddenSeriesIDs.remove(toggledID)
                        } else if visibleSeries.count > 1 {
                            hiddenSeriesIDs.insert(toggledID)
                        }
                    }
                }
            }

            if showDataTable {
                LGChartDataTable(
                    columns: [LGStrings.text("lg.chart.category", defaultValue: "类别")] + series.map(\.name),
                    rows: (0..<maxPoints).map { idx in
                        let label = idx < labels.count ? labels[idx] : "#\(idx + 1)"
                        let vals = series.map { s in
                            idx < s.values.count ? LGChartMath.formatAxisValue(s.values[idx]) : "—"
                        }
                        return LGChartTableRow(id: "\(idx)-\(label)", cells: [label] + vals)
                    }
                )
            } else if maxPoints == 0 || visibleSeries.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: scale, size: size)
                                LGChartHorizontalAnnotations(
                                    scale: scale,
                                    size: size,
                                    referenceLines: referenceLines,
                                    thresholdBands: thresholdBands
                                )

                                Canvas { ctx, canvasSize in
                                    let strokeW = contrast == .increased ? lineWidth + 0.6 : lineWidth
                                    for (idx, item) in visibleSeries {
                                        let style = styleFor(idx, item)
                                        let points = LGChartMath.plotPoints(
                                            values: item.values,
                                            minValue: scale.minValue,
                                            maxValue: scale.maxValue,
                                            size: canvasSize,
                                            slotCount: maxPoints
                                        )

                                        if points.count >= 2 {
                                            if item.showsArea {
                                                let area = LGChartMath.areaPath(
                                                    points: points,
                                                    baselineY: canvasSize.height,
                                                    style: curve
                                                )
                                                LGChartCanvasDraw.fillGlassArea(
                                                    path: area,
                                                    bottomY: canvasSize.height,
                                                    color: style.color,
                                                    scheme: scheme,
                                                    style: effectiveChartStyle,
                                                    stacked: false,
                                                    in: &ctx
                                                )
                                            }
                                            let path = LGChartMath.curvePath(points: points, style: curve)
                                            LGChartCanvasDraw.drawGlassLine(
                                                path: path,
                                                color: style.color,
                                                lineWidth: strokeW,
                                                dash: style.dash.dashPattern,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                in: &ctx
                                            )
                                        }

                                        if renderSymbols || points.count == 1 {
                                            for (pIdx, pt) in points.enumerated() {
                                                let isHighlighted = clampedActive == pIdx
                                                LGChartCanvasDraw.drawSymbol(
                                                    style.symbol,
                                                    at: pt,
                                                    radius: isHighlighted ? 4.2 : 3.2,
                                                    color: style.color,
                                                    seamColor: seamColor,
                                                    in: &ctx,
                                                    emphasized: isHighlighted
                                                )
                                            }
                                        } else if let idxHover = clampedActive, idxHover < points.count {
                                            LGChartCanvasDraw.drawSymbol(
                                                style.symbol,
                                                at: points[idxHover],
                                                radius: 4.2,
                                                color: style.color,
                                                seamColor: seamColor,
                                                in: &ctx,
                                                emphasized: true
                                            )
                                        }
                                    }

                                    // Vertical scrub crosshair
                                    if let idxHover = clampedActive, maxPoints >= 1 {
                                        let x = maxPoints > 1
                                            ? canvasSize.width * CGFloat(idxHover) / CGFloat(maxPoints - 1)
                                            : canvasSize.width * 0.5
                                        LGChartCanvasDraw.drawGlassCrosshair(
                                            x: x,
                                            height: canvasSize.height,
                                            accent: overrides.resolvedTint(fallback: theme.accent),
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            in: &ctx
                                        )
                                    }
                                }

                                if let idxHover = clampedActive {
                                    let x = maxPoints > 1
                                        ? size.width * CGFloat(idxHover) / CGFloat(maxPoints - 1)
                                        : size.width * 0.5
                                    let calloutItems: [LGChartCalloutItem] = visibleSeries.compactMap { idx, item in
                                        guard idxHover < item.values.count else { return nil }
                                        let style = styleFor(idx, item)
                                        let sUnit = item.unit ?? unit ?? ""
                                        let formatted = LGChartMath.formatAxisValue(item.values[idxHover]) + (sUnit.isEmpty ? "" : " \(sUnit)")
                                        return LGChartCalloutItem(id: item.id, label: item.name, value: formatted, style: style)
                                    }
                                    let titleText = idxHover < labels.count ? labels[idxHover] : "#\(idxHover + 1)"
                                    LGChartCallout(
                                        title: titleText,
                                        items: calloutItems,
                                        anchorX: x,
                                        anchorY: 36,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let location):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    updateHover(LGChartMath.nearestIndex(forX: location.x, in: size.width, count: maxPoints), maxPoints: maxPoints)
                                case .ended:
                                    updateHover(nil, maxPoints: maxPoints)
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    updateHover(LGChartMath.nearestIndex(forX: location.x, in: size.width, count: maxPoints), maxPoints: maxPoints)
                                },
                                onEnd: {
                                    updateHover(nil, maxPoints: maxPoints)
                                }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(
                            itemCount: maxPoints,
                            activeIndex: $localHoveredIndex,
                            onIndexChange: { updateHover($0, maxPoints: maxPoints) },
                            onVerticalStep: { delta in
                                guard !visibleSeries.isEmpty else { return }
                                focusedSeriesCursor = ((focusedSeriesCursor + delta) % visibleSeries.count + visibleSeries.count) % visibleSeries.count
                            }
                        )

                        LGChartXAxisLabels(labels: labels, slotCount: maxPoints, highlightedIndex: clampedActive)
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
                    }
                }
                .lgChartPlotWell()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityOverview(scale: scale, maxPoints: maxPoints))
        .accessibilityValue(accessibilityActiveAnnouncement(index: clampedActive))
    }

    private func accessibilityOverview(scale: LGChartMath.AxisScale, maxPoints: Int) -> String {
        let kind = LGStrings.text("lg.chart.a11y.lineChart", defaultValue: "折线图")
        let head = title.map { "\($0), \(kind)" } ?? kind
        let range = LGStrings.formatted(
            "lg.chart.a11y.rangeSummary",
            defaultValue: "范围 %@ 至 %@",
            LGChartMath.formatAxisValue(scale.minValue),
            LGChartMath.formatAxisValue(scale.maxValue)
        )
        let count = LGStrings.formatted("lg.chart.a11y.itemsCount", defaultValue: "共 %d 项", maxPoints)
        return "\(head), \(range), \(count)"
    }

    private func accessibilityActiveAnnouncement(index: Int?) -> String {
        guard let index else { return "" }
        let xLabel = index < labels.count ? labels[index] : "#\(index + 1)"
        let parts = visibleSeries.compactMap { _, item -> String? in
            guard index < item.values.count else { return nil }
            let suffix = item.unit ?? unit ?? ""
            let val = LGChartMath.formatAxisValue(item.values[index])
            return suffix.isEmpty ? "\(item.name) \(val)" : "\(item.name) \(val) \(suffix)"
        }
        return parts.isEmpty ? xLabel : "\(xLabel), \(parts.joined(separator: ", "))"
    }
}

// MARK: - LGAreaChart

/// Named series for `LGAreaChart`.
public struct LGAreaSeries: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let values: [Double]
    public var color: Color?
    public var symbol: LGChartSymbolShape?
    public var unit: String?

    public init(
        id: String? = nil,
        name: String,
        values: [Double],
        color: Color? = nil,
        symbol: LGChartSymbolShape? = nil,
        unit: String? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.values = values
        self.color = color
        self.symbol = symbol
        self.unit = unit
    }
}

/// Optional min–max confidence or fluctuation range band behind `LGAreaChart` curves.
public struct LGAreaRangeBand: Sendable {
    public let label: String
    public let lowerValues: [Double]
    public let upperValues: [Double]
    public var color: Color?

    public init(label: String, lowerValues: [Double], upperValues: [Double], color: Color? = nil) {
        self.label = label
        self.lowerValues = lowerValues
        self.upperValues = upperValues
        self.color = color
    }
}

/// Area chart supporting smooth vertical gradient fills, stacked composition with 1.5pt canvas-colored seams,
/// optional min–max range bands, crosshair scrubbing, and multi-chart sync.
public struct LGAreaChart: View {
    public let labels: [String]
    public let series: [LGAreaSeries]
    public var stacked: Bool
    public var curve: LGChartCurveStyle
    public var height: CGFloat
    public var includeZero: Bool
    public var yAxisPosition: LGChartAxisPosition
    public var fixedDomain: ClosedRange<Double>?
    public var rangeBand: LGAreaRangeBand?
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool
    public var syncID: String?

    @State private var hiddenSeriesIDs: Set<String> = []
    @State private var localHoveredIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartSyncGroup) private var syncGroup
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        labels: [String],
        series: [LGAreaSeries],
        stacked: Bool = false,
        curve: LGChartCurveStyle = .monotone,
        height: CGFloat = 195,
        includeZero: Bool = true,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        rangeBand: LGAreaRangeBand? = nil,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = true,
        syncID: String? = nil
    ) {
        self.labels = labels
        self.series = series
        self.stacked = stacked
        self.curve = curve
        self.height = height
        self.includeZero = stacked ? true : includeZero
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.rangeBand = rangeBand
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
        self.syncID = syncID
    }

    private var chartSourceID: String {
        syncID ?? title ?? "area-\(series.map(\.id).joined(separator: "-"))"
    }

    private var activeIndex: Int? {
        syncGroup?.activeIndex ?? localHoveredIndex
    }

    private var visibleSeries: [(offset: Int, element: LGAreaSeries)] {
        Array(series.enumerated()).filter { !hiddenSeriesIDs.contains($0.element.id) }
    }

    private func styleFor(_ idx: Int, _ item: LGAreaSeries) -> LGChartSeriesStyle {
        LGChartSeriesStyle.resolved(
            at: idx,
            overrideColor: item.color ?? (idx == 0 ? overrides.tint : nil),
            overrideSymbol: item.symbol,
            scheme: scheme,
            theme: theme,
            highContrast: contrast == .increased,
            enableDashChannel: false
        )
    }

    private func updateHover(_ index: Int?, maxPoints: Int) {
        let clamped = index.map { min(max(0, $0), max(0, maxPoints - 1)) }
        guard clamped != localHoveredIndex else { return }
        localHoveredIndex = clamped
        if let syncGroup {
            if let clamped {
                let label = clamped < labels.count ? labels[clamped] : "#\(clamped + 1)"
                let primaryVal = visibleSeries.first.flatMap { clamped < $0.element.values.count ? $0.element.values[clamped] : nil }
                syncGroup.update(index: clamped, label: label, value: primaryVal, sourceID: chartSourceID)
            } else {
                syncGroup.clear(sourceID: chartSourceID)
            }
        }
    }

    public var body: some View {
        let maxPoints = max(
            labels.count,
            max(series.map(\.values.count).max() ?? 0, rangeBand?.upperValues.count ?? 0)
        )
        let stackedBands: [(offset: Int, item: LGAreaSeries, lower: [Double], upper: [Double])] = {
            var running = [Double](repeating: 0, count: maxPoints)
            return visibleSeries.map { offset, item in
                let lows = stacked ? running : [Double](repeating: 0, count: maxPoints)
                var highs = [Double](repeating: 0, count: maxPoints)
                for i in 0..<maxPoints {
                    let raw = i < item.values.count && item.values[i].isFinite ? item.values[i] : 0
                    let val = stacked ? max(0, raw) : raw
                    highs[i] = stacked ? running[i] + val : val
                    if stacked { running[i] = highs[i] }
                }
                return (offset, item, lows, highs)
            }
        }()

        let allValues: [Double] = stackedBands.flatMap(\.upper)
            + (rangeBand?.lowerValues ?? [])
            + (rangeBand?.upperValues ?? [])
            + referenceLines.map(\.value)
        let scale = LGChartMath.niceScale(for: allValues, fixedDomain: fixedDomain, tickCount: 4, includeZero: stacked ? true : includeZero)
        let clampedActive = activeIndex.flatMap { $0 < maxPoints ? $0 : nil }
        let plotHeight = max(84, height - 34)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let displayIdx = clampedActive ?? (maxPoints > 0 ? maxPoints - 1 : nil)
        let areaMetricText: String? = displayIdx.flatMap { idx in
            guard !visibleSeries.isEmpty else { return nil }
            let total = visibleSeries.reduce(0.0) { acc, pair in
                let v = idx < pair.element.values.count && pair.element.values[idx].isFinite ? pair.element.values[idx] : 0
                return acc + v
            }
            let text = LGChartMath.formatAxisValue(stacked ? total : (visibleSeries.first.flatMap { idx < $0.element.values.count ? $0.element.values[idx] : nil } ?? 0))
            return unit.map { "\(text) \($0)" } ?? text
        }
        let areaMetricCaption: String? = displayIdx.map { idx in
            let xLabel = idx < labels.count ? labels[idx] : "#\(idx + 1)"
            return stacked ? "\(xLabel) · \(LGStrings.text("lg.chart.total", defaultValue: "总计"))" : xLabel
        }

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: areaMetricText,
                metricCaption: areaMetricCaption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if !series.isEmpty {
                let entries = series.enumerated().map { idx, item in
                    LGChartLegendEntry(
                        id: item.id,
                        title: item.name,
                        style: styleFor(idx, item),
                        showsDash: false,
                        showsSymbol: true,
                        isHidden: hiddenSeriesIDs.contains(item.id)
                    )
                }
                LGChartLegendStrip(
                    entries: entries,
                    trailingHint: clampedActive.map { $0 < labels.count ? labels[$0] : "#\($0 + 1)" }
                ) { toggledID in
                    withAnimation(LGChartMotion.transition(base: 0.16, config: config, overrides: overrides, reduceMotion: reduceMotion)) {
                        if hiddenSeriesIDs.contains(toggledID) {
                            hiddenSeriesIDs.remove(toggledID)
                        } else if visibleSeries.count > 1 {
                            hiddenSeriesIDs.insert(toggledID)
                        }
                    }
                }
            }

            if showDataTable {
                LGChartDataTable(
                    columns: [LGStrings.text("lg.chart.category", defaultValue: "类别")] + series.map(\.name),
                    rows: (0..<maxPoints).map { idx in
                        let label = idx < labels.count ? labels[idx] : "#\(idx + 1)"
                        let vals = series.map { s in
                            idx < s.values.count ? LGChartMath.formatAxisValue(s.values[idx]) : "—"
                        }
                        return LGChartTableRow(id: "\(idx)-\(label)", cells: [label] + vals)
                    }
                )
            } else if maxPoints == 0 || visibleSeries.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: scale, size: size)
                                LGChartHorizontalAnnotations(
                                    scale: scale,
                                    size: size,
                                    referenceLines: referenceLines,
                                    thresholdBands: []
                                )

                                Canvas { ctx, canvasSize in
                                    if let rangeBand,
                                       rangeBand.lowerValues.count >= 2,
                                       rangeBand.upperValues.count >= 2 {
                                        let loPts = LGChartMath.plotPoints(
                                            values: rangeBand.lowerValues,
                                            minValue: scale.minValue,
                                            maxValue: scale.maxValue,
                                            size: canvasSize,
                                            slotCount: maxPoints
                                        )
                                        let hiPts = LGChartMath.plotPoints(
                                            values: rangeBand.upperValues,
                                            minValue: scale.minValue,
                                            maxValue: scale.maxValue,
                                            size: canvasSize,
                                            slotCount: maxPoints
                                        )
                                        if loPts.count == hiPts.count {
                                            let band = LGChartMath.bandPath(upper: hiPts, lower: loPts, style: curve)
                                            let tint = rangeBand.color ?? overrides.resolvedTint(fallback: theme.accent)
                                            ctx.fill(band, with: .color(tint.opacity(scheme == .dark ? 0.18 : 0.14)))
                                        }
                                    }

                                    let baselineY = canvasSize.height * (1 - CGFloat((max(scale.minValue, 0) - scale.minValue) / max(0.0001, scale.maxValue - scale.minValue)))

                                    for band in stackedBands {
                                        let style = styleFor(band.offset, band.item)
                                        let upperPts = LGChartMath.plotPoints(
                                            values: band.upper,
                                            minValue: scale.minValue,
                                            maxValue: scale.maxValue,
                                            size: canvasSize,
                                            slotCount: maxPoints
                                        )
                                        guard upperPts.count >= 2 else { continue }

                                        if stacked {
                                            let lowerPts = LGChartMath.plotPoints(
                                                values: band.lower,
                                                minValue: scale.minValue,
                                                maxValue: scale.maxValue,
                                                size: canvasSize,
                                                slotCount: maxPoints
                                            )
                                            let fillPath = LGChartMath.bandPath(upper: upperPts, lower: lowerPts, style: curve)
                                            LGChartCanvasDraw.fillGlassArea(
                                                path: fillPath,
                                                bottomY: canvasSize.height,
                                                color: style.color,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                stacked: true,
                                                in: &ctx
                                            )
                                            // 1.5pt canvas-colored seam between adjacent stacked areas for color-blind separation
                                            let upperCurve = LGChartMath.curvePath(points: upperPts, style: curve)
                                            ctx.stroke(upperCurve, with: .color(seamColor), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                                            LGChartCanvasDraw.drawGlassLine(
                                                path: upperCurve,
                                                color: style.color,
                                                lineWidth: 1.7,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                in: &ctx
                                            )
                                        } else {
                                            let fillPath = LGChartMath.areaPath(points: upperPts, baselineY: baselineY, style: curve)
                                            LGChartCanvasDraw.fillGlassArea(
                                                path: fillPath,
                                                bottomY: canvasSize.height,
                                                color: style.color,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                stacked: false,
                                                in: &ctx
                                            )
                                            let linePath = LGChartMath.curvePath(points: upperPts, style: curve)
                                            LGChartCanvasDraw.drawGlassLine(
                                                path: linePath,
                                                color: style.color,
                                                lineWidth: 2.0,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                in: &ctx
                                            )
                                        }

                                        if let idxHover = clampedActive, idxHover < upperPts.count {
                                            LGChartCanvasDraw.drawSymbol(
                                                style.symbol,
                                                at: upperPts[idxHover],
                                                radius: 4.0,
                                                color: style.color,
                                                seamColor: seamColor,
                                                in: &ctx,
                                                emphasized: true
                                            )
                                        }
                                    }

                                    if let idxHover = clampedActive {
                                        let x = maxPoints > 1
                                            ? canvasSize.width * CGFloat(idxHover) / CGFloat(maxPoints - 1)
                                            : canvasSize.width * 0.5
                                        LGChartCanvasDraw.drawGlassCrosshair(
                                            x: x,
                                            height: canvasSize.height,
                                            accent: overrides.resolvedTint(fallback: theme.accent),
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            in: &ctx
                                        )
                                    }
                                }

                                if let idxHover = clampedActive {
                                    let x = maxPoints > 1
                                        ? size.width * CGFloat(idxHover) / CGFloat(maxPoints - 1)
                                        : size.width * 0.5
                                    let items = visibleSeries.compactMap { offset, item -> LGChartCalloutItem? in
                                        guard idxHover < item.values.count else { return nil }
                                        let style = styleFor(offset, item)
                                        let sUnit = item.unit ?? unit ?? ""
                                        let val = LGChartMath.formatAxisValue(item.values[idxHover]) + (sUnit.isEmpty ? "" : " \(sUnit)")
                                        return LGChartCalloutItem(id: item.id, label: item.name, value: val, style: style)
                                    }
                                    LGChartCallout(
                                        title: idxHover < labels.count ? labels[idxHover] : "#\(idxHover + 1)",
                                        items: items,
                                        anchorX: x,
                                        anchorY: 36,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    updateHover(LGChartMath.nearestIndex(forX: loc.x, in: size.width, count: maxPoints), maxPoints: maxPoints)
                                case .ended:
                                    updateHover(nil, maxPoints: maxPoints)
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    updateHover(LGChartMath.nearestIndex(forX: location.x, in: size.width, count: maxPoints), maxPoints: maxPoints)
                                },
                                onEnd: {
                                    updateHover(nil, maxPoints: maxPoints)
                                }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(
                            itemCount: maxPoints,
                            activeIndex: $localHoveredIndex,
                            onIndexChange: { updateHover($0, maxPoints: maxPoints) }
                        )

                        LGChartXAxisLabels(labels: labels, slotCount: maxPoints, highlightedIndex: clampedActive)
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
                    }
                }
                .lgChartPlotWell()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.areaChart", defaultValue: "面积图")
        )
    }
}

// MARK: - LGSparkline

/// Compact inline trend sparkline supporting area, line, and bar variants, min/max/last markers,
/// optional baseline reference, and optional hover scrubbing.
public struct LGSparkline: View {
    public enum Variant: String, CaseIterable, Sendable {
        case area
        case line
        case bar
    }

    public let values: [Double]
    public var tint: Color?
    public var lineWidth: CGFloat
    public var variant: Variant
    public var curve: LGChartCurveStyle
    public var showsMinMaxMarkers: Bool
    public var highlightsLast: Bool
    public var baseline: Double?
    public var interactive: Bool
    public var accessibilitySummary: String?

    @State private var hoveredIndex: Int?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme

    public init(
        values: [Double],
        tint: Color? = nil,
        lineWidth: CGFloat = 1.8,
        variant: Variant = .area,
        curve: LGChartCurveStyle = .monotone,
        showsMinMaxMarkers: Bool = false,
        highlightsLast: Bool = false,
        baseline: Double? = nil,
        interactive: Bool = false,
        accessibilitySummary: String? = nil
    ) {
        self.values = values
        self.tint = tint
        self.lineWidth = lineWidth
        self.variant = variant
        self.curve = curve
        self.showsMinMaxMarkers = showsMinMaxMarkers
        self.highlightsLast = highlightsLast
        self.baseline = baseline
        self.interactive = interactive
        self.accessibilitySummary = accessibilitySummary
    }

    public var body: some View {
        let color = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let finite = values.map { $0.isFinite ? $0 : 0 }
        let minVal = min(finite.min() ?? 0, baseline ?? (finite.min() ?? 0))
        let maxVal = max(finite.max() ?? 1, baseline ?? (finite.max() ?? 1))
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        GeometryReader { geo in
            let size = geo.size
            let hasMarkers = highlightsLast || showsMinMaxMarkers || interactive
            let insetX: CGFloat = (variant != .bar && hasMarkers) ? 5.5 : 0
            let insetY: CGFloat = hasMarkers ? 5.5 : 3
            let outerUsableW = max(1, size.width - insetX * 2)
            let usableHeight = max(1, size.height - insetY * 2)
            let span = max(0.0001, maxVal - minVal)

            ZStack(alignment: .topLeading) {
                Canvas { ctx, canvasSize in
                    guard !finite.isEmpty else { return }
                    let usableWidth = max(1, canvasSize.width - insetX * 2)

                    if let baseline, baseline.isFinite {
                        let y = insetY + usableHeight * (1 - CGFloat((baseline - minVal) / span))
                        var basePath = Path()
                        basePath.move(to: CGPoint(x: insetX, y: y))
                        basePath.addLine(to: CGPoint(x: insetX + usableWidth, y: y))
                        ctx.stroke(
                            basePath,
                            with: .color(theme.border.opacity(0.6)),
                            style: StrokeStyle(lineWidth: 0.75, dash: [3, 3])
                        )
                    }

                    if variant == .bar {
                        let barMin = min(0, minVal)
                        let barSpan = max(0.0001, maxVal - barMin)
                        let slotW = canvasSize.width / CGFloat(max(1, finite.count))
                        let gap: CGFloat = min(2, slotW * 0.25)
                        let barW = max(1.5, slotW - gap)
                        for (idx, val) in finite.enumerated() {
                            let frac = CGFloat(max(0, (val - barMin) / barSpan))
                            let barH = max(2, usableHeight * frac)
                            let x = CGFloat(idx) * slotW + gap * 0.5
                            let y = insetY + usableHeight - barH
                            let rect = CGRect(x: x, y: y, width: barW, height: barH)
                            let emphasized = hoveredIndex == idx || (highlightsLast && idx == finite.count - 1)
                            LGChartCanvasDraw.fillGlassBar(
                                rect: rect,
                                cornerRadius: min(3.0, barW * 0.4),
                                color: color,
                                orientation: .vertical,
                                scheme: scheme,
                                style: effectiveChartStyle,
                                emphasized: emphasized,
                                in: &ctx
                            )
                        }
                    } else if finite.count >= 2 {
                        let points: [CGPoint] = finite.enumerated().map { idx, val in
                            let x = insetX + usableWidth * CGFloat(idx) / CGFloat(finite.count - 1)
                            let y = insetY + usableHeight * (1 - CGFloat((val - minVal) / span))
                            return CGPoint(x: x, y: y)
                        }

                        if variant == .area {
                            let area = LGChartMath.areaPath(points: points, baselineY: canvasSize.height, style: curve)
                            LGChartCanvasDraw.fillGlassArea(
                                path: area,
                                bottomY: canvasSize.height,
                                color: color,
                                scheme: scheme,
                                style: effectiveChartStyle,
                                stacked: false,
                                in: &ctx
                            )
                        }

                        let line = LGChartMath.curvePath(points: points, style: curve)
                        LGChartCanvasDraw.drawGlassLine(
                            path: line,
                            color: color,
                            lineWidth: lineWidth,
                            scheme: scheme,
                            style: effectiveChartStyle,
                            in: &ctx
                        )

                        if showsMinMaxMarkers,
                           let minIdx = finite.enumerated().min(by: { $0.element < $1.element })?.offset,
                           let maxIdx = finite.enumerated().max(by: { $0.element < $1.element })?.offset {
                            LGChartCanvasDraw.drawSymbol(.circle, at: points[minIdx], radius: 2.6, color: theme.danger, seamColor: seamColor, in: &ctx)
                            LGChartCanvasDraw.drawSymbol(.circle, at: points[maxIdx], radius: 2.6, color: theme.success, seamColor: seamColor, in: &ctx)
                        }

                        if highlightsLast, let lastPt = points.last {
                            LGChartCanvasDraw.drawSymbol(.circle, at: lastPt, radius: 3.0, color: color, seamColor: seamColor, in: &ctx)
                        }

                        if let hoveredIndex, hoveredIndex < points.count {
                            let pt = points[hoveredIndex]
                            var rule = Path()
                            rule.move(to: CGPoint(x: pt.x, y: 0))
                            rule.addLine(to: CGPoint(x: pt.x, y: canvasSize.height))
                            ctx.stroke(rule, with: .color(color.opacity(0.45)), style: StrokeStyle(lineWidth: 0.8))
                            LGChartCanvasDraw.drawSymbol(.circle, at: pt, radius: 3.4, color: color, seamColor: seamColor, in: &ctx, emphasized: true)
                        }
                    }
                }

                if interactive, let hoveredIndex, hoveredIndex < finite.count {
                    let x: CGFloat = finite.count > 1
                        ? insetX + outerUsableW * CGFloat(hoveredIndex) / CGFloat(finite.count - 1)
                        : size.width * 0.5
                    Text(LGChartMath.formatAxisValue(finite[hoveredIndex]))
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .lgPopoverGlass(radius: 4)
                        .position(x: min(max(22, x), max(22, size.width - 22)), y: 9)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                guard interactive else { return }
                switch phase {
                case .active(let loc):
                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                    let next = LGChartMath.nearestIndex(forX: loc.x - insetX, in: outerUsableW, count: finite.count)
                    if hoveredIndex != next { hoveredIndex = next }
                case .ended:
                    if hoveredIndex != nil { hoveredIndex = nil }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(resolvedAccessibilitySummary(finite: finite))
    }

    private func resolvedAccessibilitySummary(finite: [Double]) -> String {
        if let accessibilitySummary, !accessibilitySummary.isEmpty {
            return accessibilitySummary
        }
        let kind = LGStrings.text("lg.chart.a11y.sparkline", defaultValue: "迷你趋势图")
        guard let lo = finite.min(), let hi = finite.max(), let last = finite.last else { return kind }
        let range = LGStrings.formatted(
            "lg.chart.a11y.rangeSummary",
            defaultValue: "范围 %@ 至 %@",
            LGChartMath.formatAxisValue(lo),
            LGChartMath.formatAxisValue(hi)
        )
        return "\(kind), \(range), \(LGChartMath.formatAxisValue(last))"
    }
}

// MARK: - LGComposedChart

/// Series descriptor for `LGComposedChart`, mixing bars, areas, lines, and scatter markers on a shared X axis.
public struct LGComposedSeries: Identifiable, Sendable {
    public enum MarkType: String, CaseIterable, Sendable {
        case bar
        case line
        case area
        case scatter
    }

    public enum ValueAxis: String, Sendable {
        case primary
        case secondary
    }

    public let id: String
    public let name: String
    public let values: [Double]
    public let mark: MarkType
    public var axis: ValueAxis
    public var color: Color?
    public var dash: LGChartDashStyle?
    public var symbol: LGChartSymbolShape?
    public var unit: String?

    public init(
        id: String? = nil,
        name: String,
        values: [Double],
        mark: MarkType,
        axis: ValueAxis = .primary,
        color: Color? = nil,
        dash: LGChartDashStyle? = nil,
        symbol: LGChartSymbolShape? = nil,
        unit: String? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.values = values
        self.mark = mark
        self.axis = axis
        self.color = color
        self.dash = dash
        self.symbol = symbol
        self.unit = unit
    }
}

/// Multi-mark composed chart layering areas → bars → lines → scatter markers on a shared X axis,
/// with optional dual Y-axes, synchronized crosshair callout, reference lines, and accessible data table.
public struct LGComposedChart: View {
    public let labels: [String]
    public let series: [LGComposedSeries]
    public var curve: LGChartCurveStyle
    public var height: CGFloat
    public var includeZero: Bool?
    public var yAxisPosition: LGChartAxisPosition
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var primaryUnit: String?
    public var secondaryUnit: String?
    public var showsDataTableToggle: Bool
    public var syncID: String?

    @State private var hiddenSeriesIDs: Set<String> = []
    @State private var localHoveredIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartSyncGroup) private var syncGroup
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        labels: [String],
        series: [LGComposedSeries],
        curve: LGChartCurveStyle = .monotone,
        height: CGFloat = 210,
        includeZero: Bool? = nil,
        yAxisPosition: LGChartAxisPosition = .trailing,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        primaryUnit: String? = nil,
        secondaryUnit: String? = nil,
        showsDataTableToggle: Bool = true,
        syncID: String? = nil
    ) {
        self.labels = labels
        self.series = series
        self.curve = curve
        self.height = height
        self.includeZero = includeZero
        self.yAxisPosition = yAxisPosition
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.primaryUnit = primaryUnit
        self.secondaryUnit = secondaryUnit
        self.showsDataTableToggle = showsDataTableToggle
        self.syncID = syncID
    }

    private var chartSourceID: String {
        syncID ?? title ?? "composed-\(series.map(\.id).joined(separator: "-"))"
    }

    private var activeIndex: Int? {
        syncGroup?.activeIndex ?? localHoveredIndex
    }

    private var visibleSeries: [(offset: Int, element: LGComposedSeries)] {
        Array(series.enumerated()).filter { !hiddenSeriesIDs.contains($0.element.id) }
    }

    private func styleFor(_ idx: Int, _ item: LGComposedSeries) -> LGChartSeriesStyle {
        LGChartSeriesStyle.resolved(
            at: idx,
            overrideColor: item.color ?? (idx == 0 ? overrides.tint : nil),
            overrideDash: item.dash,
            overrideSymbol: item.symbol,
            scheme: scheme,
            theme: theme,
            highContrast: contrast == .increased,
            enableDashChannel: item.mark == .line && series.filter({ $0.mark == .line }).count > 1
        )
    }

    private func updateHover(_ index: Int?, count: Int) {
        let clamped = index.map { min(max(0, $0), max(0, count - 1)) }
        guard clamped != localHoveredIndex else { return }
        localHoveredIndex = clamped
        if let syncGroup {
            if let clamped {
                let label = clamped < labels.count ? labels[clamped] : "#\(clamped + 1)"
                syncGroup.update(index: clamped, label: label, value: nil, sourceID: chartSourceID)
            } else {
                syncGroup.clear(sourceID: chartSourceID)
            }
        }
    }

    public var body: some View {
        let slotCount = max(labels.count, series.map(\.values.count).max() ?? 0)
        let primarySeries = visibleSeries.filter { $0.element.axis == .primary }
        let secondarySeries = visibleSeries.filter { $0.element.axis == .secondary }
        let hasBar = visibleSeries.contains { $0.element.mark == .bar }
        let primaryZero = includeZero ?? hasBar
        let primaryScale = LGChartMath.niceScale(
            for: primarySeries.flatMap { $0.element.values } + referenceLines.map(\.value),
            tickCount: 4,
            includeZero: primaryZero
        )
        let hasSecondary = !secondarySeries.isEmpty
        let secondaryScale = LGChartMath.niceScale(
            for: secondarySeries.flatMap { $0.element.values },
            tickCount: 4,
            includeZero: secondarySeries.contains { $0.element.mark == .bar }
        )
        let clampedActive = activeIndex.flatMap { $0 < slotCount ? $0 : nil }
        let plotHeight = max(92, height - 34)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let composedDisplayIdx = clampedActive ?? (slotCount > 0 ? slotCount - 1 : nil)
        let composedMetricText: String? = composedDisplayIdx.flatMap { idx in
            guard let primary = visibleSeries.first, idx < primary.element.values.count else { return nil }
            let suffix = primary.element.unit ?? primaryUnit ?? ""
            let formatted = LGChartMath.formatAxisValue(primary.element.values[idx])
            return suffix.isEmpty ? formatted : "\(formatted) \(suffix)"
        }
        let composedMetricCaption: String? = composedDisplayIdx.flatMap { idx in
            guard let primary = visibleSeries.first else { return nil }
            let label = idx < labels.count ? labels[idx] : "#\(idx + 1)"
            return "\(label) · \(primary.element.name)"
        }

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: composedMetricText,
                metricCaption: composedMetricCaption,
                unit: [primaryUnit, secondaryUnit].compactMap { $0 }.joined(separator: " / "),
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if !series.isEmpty {
                let entries = series.enumerated().map { idx, item in
                    LGChartLegendEntry(
                        id: item.id,
                        title: item.name,
                        style: styleFor(idx, item),
                        showsDash: item.mark == .line,
                        showsSymbol: item.mark == .line || item.mark == .scatter,
                        isHidden: hiddenSeriesIDs.contains(item.id)
                    )
                }
                LGChartLegendStrip(
                    entries: entries,
                    trailingHint: clampedActive.map { $0 < labels.count ? labels[$0] : "#\($0 + 1)" }
                ) { toggledID in
                    withAnimation(LGChartMotion.transition(base: 0.16, config: config, overrides: overrides, reduceMotion: reduceMotion)) {
                        if hiddenSeriesIDs.contains(toggledID) {
                            hiddenSeriesIDs.remove(toggledID)
                        } else if visibleSeries.count > 1 {
                            hiddenSeriesIDs.insert(toggledID)
                        }
                    }
                }
            }

            if showDataTable {
                LGChartDataTable(
                    columns: [LGStrings.text("lg.chart.category", defaultValue: "类别")] + series.map(\.name),
                    rows: (0..<slotCount).map { idx in
                        let label = idx < labels.count ? labels[idx] : "#\(idx + 1)"
                        let cells = series.map { s in
                            idx < s.values.count ? LGChartMath.formatAxisValue(s.values[idx]) : "—"
                        }
                        return LGChartTableRow(id: "\(idx)-\(label)", cells: [label] + cells)
                    }
                )
            } else if slotCount == 0 || visibleSeries.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if hasSecondary {
                        LGChartYAxisLabels(scale: primaryScale, position: .leading, height: plotHeight)
                    } else if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: primaryScale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            let slotW = size.width / CGFloat(max(1, slotCount))

                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: primaryScale, size: size)
                                LGChartHorizontalAnnotations(
                                    scale: primaryScale,
                                    size: size,
                                    referenceLines: referenceLines,
                                    thresholdBands: []
                                )

                                Canvas { ctx, canvasSize in
                                    func bandPoints(for values: [Double], scale: LGChartMath.AxisScale) -> [CGPoint] {
                                        let span = max(0.0001, scale.maxValue - scale.minValue)
                                        return values.enumerated().map { i, raw in
                                            let val = raw.isFinite ? raw : scale.minValue
                                            let x = (CGFloat(i) + 0.5) * slotW
                                            let clamped = min(max(val, scale.minValue), scale.maxValue)
                                            let y = canvasSize.height * (1 - CGFloat((clamped - scale.minValue) / span))
                                            return CGPoint(x: x, y: y)
                                        }
                                    }

                                    // 1. Areas first
                                    for (idx, item) in visibleSeries where item.mark == .area {
                                        let style = styleFor(idx, item)
                                        let sc = item.axis == .secondary ? secondaryScale : primaryScale
                                        let pts = bandPoints(for: item.values, scale: sc)
                                        guard pts.count >= 2 else { continue }
                                        let area = LGChartMath.areaPath(points: pts, baselineY: canvasSize.height, style: curve)
                                        ctx.fill(
                                            area,
                                            with: .linearGradient(
                                                Gradient(colors: [style.color.opacity(0.28), style.color.opacity(0.02)]),
                                                startPoint: CGPoint(x: 0, y: 0),
                                                endPoint: CGPoint(x: 0, y: canvasSize.height)
                                            )
                                        )
                                        let strokePath = LGChartMath.curvePath(points: pts, style: curve)
                                        ctx.stroke(strokePath, with: .color(style.color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                                    }

                                    // 2. Bars
                                    let barSeries = visibleSeries.filter { $0.element.mark == .bar }
                                    if !barSeries.isEmpty {
                                        let groupW = slotW * 0.68
                                        let gap: CGFloat = barSeries.count > 1 ? 2 : 0
                                        let barW = max(3, (groupW - gap * CGFloat(barSeries.count - 1)) / CGFloat(barSeries.count))
                                        for (barIdx, pair) in barSeries.enumerated() {
                                            let style = styleFor(pair.offset, pair.element)
                                            let sc = pair.element.axis == .secondary ? secondaryScale : primaryScale
                                            let span = max(0.0001, sc.maxValue - sc.minValue)
                                            let zeroY = canvasSize.height * (1 - CGFloat((0 - sc.minValue) / span))
                                            for (i, raw) in pair.element.values.enumerated() {
                                                let val = raw.isFinite ? raw : 0
                                                let y = canvasSize.height * (1 - CGFloat((val - sc.minValue) / span))
                                                let topY = min(y, zeroY)
                                                let barH = max(2, abs(zeroY - y))
                                                let x = CGFloat(i) * slotW + (slotW - groupW) * 0.5 + CGFloat(barIdx) * (barW + gap)
                                                let isFocused = clampedActive == i
                                                let rect = CGRect(x: x, y: topY, width: barW, height: barH)
                                                LGChartCanvasDraw.fillGlassBar(
                                                    rect: rect,
                                                    cornerRadius: min(5, barW * 0.35),
                                                    color: style.color,
                                                    orientation: .vertical,
                                                    scheme: scheme,
                                                    style: effectiveChartStyle,
                                                    emphasized: isFocused,
                                                    in: &ctx
                                                )
                                            }
                                        }
                                    }

                                    // 3. Lines
                                    for (idx, item) in visibleSeries where item.mark == .line {
                                        let style = styleFor(idx, item)
                                        let sc = item.axis == .secondary ? secondaryScale : primaryScale
                                        let pts = bandPoints(for: item.values, scale: sc)
                                        if pts.count >= 2 {
                                            let path = LGChartMath.curvePath(points: pts, style: curve)
                                            LGChartCanvasDraw.drawGlassLine(
                                                path: path,
                                                color: style.color,
                                                lineWidth: 2.2,
                                                dash: style.dash.dashPattern,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                in: &ctx
                                            )
                                        }
                                        for (pIdx, pt) in pts.enumerated() where pts.count <= 16 || clampedActive == pIdx {
                                            LGChartCanvasDraw.drawSymbol(
                                                style.symbol,
                                                at: pt,
                                                radius: clampedActive == pIdx ? 4.2 : 3.1,
                                                color: style.color,
                                                seamColor: seamColor,
                                                in: &ctx,
                                                emphasized: clampedActive == pIdx
                                            )
                                        }
                                    }

                                    // 4. Scatter marks on top
                                    for (idx, item) in visibleSeries where item.mark == .scatter {
                                        let style = styleFor(idx, item)
                                        let sc = item.axis == .secondary ? secondaryScale : primaryScale
                                        let pts = bandPoints(for: item.values, scale: sc)
                                        for (pIdx, pt) in pts.enumerated() {
                                            LGChartCanvasDraw.drawSymbol(
                                                style.symbol,
                                                at: pt,
                                                radius: clampedActive == pIdx ? 5.0 : 3.8,
                                                color: style.color,
                                                seamColor: seamColor,
                                                in: &ctx,
                                                emphasized: clampedActive == pIdx
                                            )
                                        }
                                    }

                                    // Vertical hover rule
                                    if let idxHover = clampedActive {
                                        let x = (CGFloat(idxHover) + 0.5) * slotW
                                        LGChartCanvasDraw.drawGlassCrosshair(
                                            x: x,
                                            height: canvasSize.height,
                                            accent: overrides.resolvedTint(fallback: theme.accent),
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            in: &ctx
                                        )
                                    }
                                }

                                if let idxHover = clampedActive {
                                    let x = (CGFloat(idxHover) + 0.5) * slotW
                                    let calloutItems = visibleSeries.compactMap { idx, item -> LGChartCalloutItem? in
                                        guard idxHover < item.values.count else { return nil }
                                        let style = styleFor(idx, item)
                                        let suffix = item.unit ?? (item.axis == .secondary ? secondaryUnit : primaryUnit) ?? ""
                                        let formatted = LGChartMath.formatAxisValue(item.values[idxHover]) + (suffix.isEmpty ? "" : " \(suffix)")
                                        return LGChartCalloutItem(id: item.id, label: item.name, value: formatted, style: style)
                                    }
                                    LGChartCallout(
                                        title: idxHover < labels.count ? labels[idxHover] : "#\(idxHover + 1)",
                                        items: calloutItems,
                                        anchorX: x,
                                        anchorY: 38,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    updateHover(LGChartMath.nearestBandIndex(forX: loc.x, in: size.width, count: slotCount), count: slotCount)
                                case .ended:
                                    updateHover(nil, count: slotCount)
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    updateHover(LGChartMath.nearestBandIndex(forX: location.x, in: size.width, count: slotCount), count: slotCount)
                                },
                                onEnd: {
                                    updateHover(nil, count: slotCount)
                                }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(
                            itemCount: slotCount,
                            activeIndex: $localHoveredIndex,
                            onIndexChange: { updateHover($0, count: slotCount) }
                        )

                        LGChartXAxisLabels(labels: labels, slotCount: slotCount, highlightedIndex: clampedActive, bandCentered: true)
                    }

                    if hasSecondary {
                        LGChartYAxisLabels(scale: secondaryScale, position: .trailing, height: plotHeight)
                    } else if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: primaryScale, position: .trailing, height: plotHeight)
                    }
                }
                .lgChartPlotWell()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.composedChart", defaultValue: "组合图")
        )
    }
}
