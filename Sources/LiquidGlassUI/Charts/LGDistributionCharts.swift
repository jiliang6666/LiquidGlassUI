import LiquidGlassCore
import SwiftUI

// MARK: - LGScatterChart

/// Single X/Y observation for `LGScatterChart`, with optional bubble `size` channel.
public struct LGScatterPoint: Identifiable, Sendable {
    public let id: String
    public let x: Double
    public let y: Double
    public var size: Double?
    public var label: String?

    public init(id: String? = nil, x: Double, y: Double, size: Double? = nil, label: String? = nil) {
        self.id = id ?? (label ?? "\(x)-\(y)")
        self.x = x
        self.y = y
        self.size = size
        self.label = label
    }
}

/// Named group of scatter/bubble points with dual-channel symbol & color encoding.
public struct LGScatterSeries: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let points: [LGScatterPoint]
    public var color: Color?
    public var symbol: LGChartSymbolShape?

    public init(
        id: String? = nil,
        name: String,
        points: [LGScatterPoint],
        color: Color? = nil,
        symbol: LGChartSymbolShape? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.points = points
        self.color = color
        self.symbol = symbol
    }
}

/// Interactive X/Y scatter and bubble chart with area-proportional bubble scaling (`sqrt`),
/// distinct per-series symbol shapes, optional OLS linear regression trend line,
/// X/Y quadrant reference lines, nearest-point callout, keyboard navigation, and data table.
public struct LGScatterChart: View {
    public let series: [LGScatterSeries]
    public var height: CGFloat
    public var yAxisPosition: LGChartAxisPosition
    public var includeZeroX: Bool
    public var includeZeroY: Bool
    public var bubbleRadiusRange: ClosedRange<CGFloat>
    public var showsTrendLine: Bool
    public var xReferenceLines: [LGChartReferenceLine]
    public var yReferenceLines: [LGChartReferenceLine]
    public var xLabel: String?
    public var yLabel: String?
    public var title: String?
    public var subtitle: String?
    public var showsDataTableToggle: Bool

    @State private var hiddenSeriesIDs: Set<String> = []
    @State private var hoveredFlatIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        series: [LGScatterSeries],
        height: CGFloat = 210,
        yAxisPosition: LGChartAxisPosition = .trailing,
        includeZeroX: Bool = false,
        includeZeroY: Bool = false,
        bubbleRadiusRange: ClosedRange<CGFloat> = 4.5...15,
        showsTrendLine: Bool = false,
        xReferenceLines: [LGChartReferenceLine] = [],
        yReferenceLines: [LGChartReferenceLine] = [],
        xLabel: String? = nil,
        yLabel: String? = nil,
        title: String? = nil,
        subtitle: String? = nil,
        showsDataTableToggle: Bool = true
    ) {
        self.series = series
        self.height = height
        self.yAxisPosition = yAxisPosition
        self.includeZeroX = includeZeroX
        self.includeZeroY = includeZeroY
        self.bubbleRadiusRange = bubbleRadiusRange
        self.showsTrendLine = showsTrendLine
        self.xReferenceLines = xReferenceLines
        self.yReferenceLines = yReferenceLines
        self.xLabel = xLabel
        self.yLabel = yLabel
        self.title = title
        self.subtitle = subtitle
        self.showsDataTableToggle = showsDataTableToggle
    }

    private var visibleSeries: [(offset: Int, element: LGScatterSeries)] {
        Array(series.enumerated()).filter { !hiddenSeriesIDs.contains($0.element.id) }
    }

    private func styleFor(_ idx: Int, _ item: LGScatterSeries) -> LGChartSeriesStyle {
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

    private struct FlattenedPoint {
        let seriesOffset: Int
        let seriesName: String
        let style: LGChartSeriesStyle
        let point: LGScatterPoint
    }

    public var body: some View {
        let flat: [FlattenedPoint] = visibleSeries.flatMap { offset, item in
            let style = styleFor(offset, item)
            return item.points
                .filter { $0.x.isFinite && $0.y.isFinite }
                .map { FlattenedPoint(seriesOffset: offset, seriesName: item.name, style: style, point: $0) }
        }
        let xScale = LGChartMath.niceScale(
            for: flat.map(\.point.x) + xReferenceLines.map(\.value),
            tickCount: 5,
            includeZero: includeZeroX
        )
        let yScale = LGChartMath.niceScale(
            for: flat.map(\.point.y) + yReferenceLines.map(\.value),
            tickCount: 4,
            includeZero: includeZeroY
        )
        let xSpan = max(0.0001, xScale.maxValue - xScale.minValue)
        let ySpan = max(0.0001, yScale.maxValue - yScale.minValue)
        let sizes = flat.compactMap { $0.point.size }.filter { $0.isFinite && $0 >= 0 }
        let minSize = sizes.min() ?? 0
        let maxSize = sizes.max() ?? 1
        let sizeSpan = max(0.0001, maxSize - minSize)
        let hasSizeChannel = !sizes.isEmpty
        let regression = showsTrendLine ? LGChartMath.linearRegression(points: flat.map { ($0.point.x, $0.point.y) }) : nil
        let plotHeight = max(100, height - 34)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let scatterMetric: (value: String?, caption: String?) = {
            if let idx = hoveredFlatIndex, idx < flat.count {
                let fp = flat[idx]
                return ("(\(LGChartMath.formatAxisValue(fp.point.x)), \(LGChartMath.formatAxisValue(fp.point.y)))", fp.point.label ?? fp.seriesName)
            }
            if let reg = regression {
                return (String(format: "R² = %.2f", reg.rSquared), LGStrings.text("lg.chart.trendLine", defaultValue: "趋势线"))
            }
            return (nil, nil)
        }()

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: scatterMetric.value,
                metricCaption: scatterMetric.caption,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if series.count > 1 {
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
                LGChartLegendStrip(entries: entries, trailingHint: nil) { toggledID in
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
                scatterDataTable(flat: flat, hasSizeChannel: hasSizeChannel)
            } else if flat.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: yScale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            scatterPlotCanvas(
                                size: geo.size,
                                flat: flat,
                                xScale: xScale,
                                yScale: yScale,
                                xSpan: xSpan,
                                ySpan: ySpan,
                                hasSizeChannel: hasSizeChannel,
                                regression: regression,
                                seamColor: seamColor,
                                radiusFor: { sizeVal in
                                    bubbleRadius(for: sizeVal, hasSizeChannel: hasSizeChannel, minSize: minSize, sizeSpan: sizeSpan)
                                }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(itemCount: flat.count, activeIndex: $hoveredFlatIndex)

                        LGChartXAxisLabels(
                            labels: xScale.ticks.map(LGChartMath.formatAxisValue),
                            slotCount: xScale.ticks.count,
                            highlightedIndex: nil
                        )
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: yScale, position: .trailing, height: plotHeight)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.scatterChart", defaultValue: "散点图")
        )
    }

    private func bubbleRadius(for sizeVal: Double?, hasSizeChannel: Bool, minSize: Double, sizeSpan: Double) -> CGFloat {
        guard hasSizeChannel, let s = sizeVal, s.isFinite else { return 4.5 }
        // Strict area-proportional scaling via sqrt so bubbles never exaggerate differences.
        let norm = max(0, min(1, (s - minSize) / sizeSpan))
        return bubbleRadiusRange.lowerBound + CGFloat(sqrt(norm)) * (bubbleRadiusRange.upperBound - bubbleRadiusRange.lowerBound)
    }

    private func scatterDataTable(flat: [FlattenedPoint], hasSizeChannel: Bool) -> some View {
        var cols = [
            LGStrings.text("lg.chart.series", defaultValue: "系列"),
            xLabel ?? LGStrings.text("lg.chart.xAxis", defaultValue: "横轴"),
            yLabel ?? LGStrings.text("lg.chart.yAxis", defaultValue: "纵轴"),
        ]
        if hasSizeChannel {
            cols.append(LGStrings.text("lg.chart.size", defaultValue: "规模"))
        }
        let rows: [LGChartTableRow] = flat.enumerated().map { idx, fp in
            var cells = [
                fp.point.label ?? fp.seriesName,
                LGChartMath.formatAxisValue(fp.point.x),
                LGChartMath.formatAxisValue(fp.point.y),
            ]
            if hasSizeChannel {
                cells.append(fp.point.size.map(LGChartMath.formatAxisValue) ?? "—")
            }
            return LGChartTableRow(id: "\(idx)-\(fp.point.id)", cells: cells)
        }
        return LGChartDataTable(columns: cols, rows: rows)
    }

    private func scatterPlotCanvas(
        size: CGSize,
        flat: [FlattenedPoint],
        xScale: LGChartMath.AxisScale,
        yScale: LGChartMath.AxisScale,
        xSpan: Double,
        ySpan: Double,
        hasSizeChannel: Bool,
        regression: LGChartMath.LinearRegression?,
        seamColor: Color,
        radiusFor: @escaping (Double?) -> CGFloat
    ) -> some View {
        let pad: CGFloat = hasSizeChannel ? bubbleRadiusRange.upperBound + 2 : 8
        let innerW = max(1, size.width - pad * 2)
        let innerH = max(1, size.height - pad * 2)

        func screenPoint(x: Double, y: Double) -> CGPoint {
            let sx = pad + innerW * CGFloat((x - xScale.minValue) / xSpan)
            let sy = pad + innerH * (1 - CGFloat((y - yScale.minValue) / ySpan))
            return CGPoint(x: sx, y: sy)
        }

        return ZStack(alignment: .topLeading) {
            LGChartHorizontalGridlines(scale: yScale, size: size)
            LGChartHorizontalAnnotations(scale: yScale, size: size, referenceLines: yReferenceLines, thresholdBands: [])

            Canvas { ctx, canvasSize in
                for ref in xReferenceLines where ref.value.isFinite {
                    let rx = pad + innerW * CGFloat((ref.value - xScale.minValue) / xSpan)
                    if rx >= 0 && rx <= canvasSize.width {
                        var p = Path()
                        p.move(to: CGPoint(x: rx, y: 0))
                        p.addLine(to: CGPoint(x: rx, y: canvasSize.height))
                        ctx.stroke(
                            p,
                            with: .color((ref.color ?? theme.warning).opacity(0.75)),
                            style: StrokeStyle(lineWidth: 1.1, dash: ref.dash.dashPattern)
                        )
                    }
                }

                if let regression {
                    let p0 = screenPoint(x: xScale.minValue, y: regression.evaluate(at: xScale.minValue))
                    let p1 = screenPoint(x: xScale.maxValue, y: regression.evaluate(at: xScale.maxValue))
                    var line = Path()
                    line.move(to: p0)
                    line.addLine(to: p1)
                    ctx.stroke(
                        line,
                        with: .color(overrides.resolvedTint(fallback: theme.accent).opacity(0.65)),
                        style: StrokeStyle(lineWidth: 1.4, dash: [5, 4])
                    )
                }

                for (idx, fp) in flat.enumerated() {
                    let pt = screenPoint(x: fp.point.x, y: fp.point.y)
                    let r = radiusFor(fp.point.size)
                    let isHovered = hoveredFlatIndex == idx
                    if hasSizeChannel {
                        LGChartCanvasDraw.drawGlassOrb(
                            center: pt,
                            radius: r,
                            color: fp.style.color,
                            scheme: scheme,
                            style: effectiveChartStyle,
                            emphasized: isHovered,
                            in: &ctx
                        )
                    } else {
                        LGChartCanvasDraw.drawSymbol(
                            fp.style.symbol,
                            at: pt,
                            radius: r,
                            color: fp.style.color,
                            seamColor: seamColor,
                            in: &ctx,
                            emphasized: isHovered
                        )
                    }
                }
            }

            if let idx = hoveredFlatIndex, idx < flat.count {
                let fp = flat[idx]
                let pt = screenPoint(x: fp.point.x, y: fp.point.y)
                scatterCalloutView(fp: fp, anchor: pt, plotSize: size)
            }
        }
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let loc):
                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                let next = nearestFlatPoint(to: loc, flat: flat, screenPoint: screenPoint)
                if hoveredFlatIndex != next { hoveredFlatIndex = next }
            case .ended:
                if hoveredFlatIndex != nil { hoveredFlatIndex = nil }
            }
        }
        .lgChartScrubGesture(
            onScrub: { location in
                let next = nearestFlatPoint(to: location, flat: flat, screenPoint: screenPoint)
                if hoveredFlatIndex != next { hoveredFlatIndex = next }
            },
            onEnd: { if hoveredFlatIndex != nil { hoveredFlatIndex = nil } }
        )
    }

    private func scatterCalloutView(fp: FlattenedPoint, anchor: CGPoint, plotSize: CGSize) -> some View {
        var items: [LGChartCalloutItem] = [
            LGChartCalloutItem(
                id: "x",
                label: xLabel ?? LGStrings.text("lg.chart.xAxis", defaultValue: "横轴"),
                value: LGChartMath.formatAxisValue(fp.point.x),
                style: fp.style
            ),
            LGChartCalloutItem(
                id: "y",
                label: yLabel ?? LGStrings.text("lg.chart.yAxis", defaultValue: "纵轴"),
                value: LGChartMath.formatAxisValue(fp.point.y)
            ),
        ]
        if let sz = fp.point.size, sz.isFinite {
            items.append(LGChartCalloutItem(
                id: "sz",
                label: LGStrings.text("lg.chart.size", defaultValue: "规模"),
                value: LGChartMath.formatAxisValue(sz)
            ))
        }
        return LGChartCallout(
            title: fp.point.label ?? fp.seriesName,
            items: items,
            anchorX: anchor.x,
            anchorY: anchor.y,
            plotSize: plotSize
        )
    }

    private func nearestFlatPoint(
        to location: CGPoint,
        flat: [FlattenedPoint],
        screenPoint: (Double, Double) -> CGPoint
    ) -> Int? {
        var bestIdx: Int?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (idx, fp) in flat.enumerated() {
            let pt = screenPoint(fp.point.x, fp.point.y)
            let d = hypot(pt.x - location.x, pt.y - location.y)
            if d < bestDist {
                bestDist = d
                bestIdx = idx
            }
        }
        return bestDist <= 42 ? bestIdx : nil
    }
}

// MARK: - LGHeatMap

/// Single cell in a 2D `LGHeatMap` matrix.
public struct LGHeatMapCell: Identifiable, Sendable {
    public let id: String
    public let row: Int
    public let column: Int
    public let value: Double

    public init(row: Int, column: Int, value: Double) {
        self.id = "\(row)-\(column)"
        self.row = row
        self.column = column
        self.value = value
    }
}

/// 2D matrix heat map using a monochromatic 6-step luminance ramp (never rainbow),
/// rounded cells with 1.5pt gaps, hover/keyboard cell focus with callout, ramp legend, and data table.
public struct LGHeatMap: View {
    public let rowLabels: [String]
    public let columnLabels: [String]
    public let values: [[Double]]
    public var tone: LGChartHeatTone
    public var baseTint: Color?
    public var fixedDomain: ClosedRange<Double>?
    public var showsCellValues: Bool
    public var cellCornerRadius: CGFloat
    public var cellGap: CGFloat
    public var height: CGFloat
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool

    @State private var hoveredFlatIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    public init(
        rowLabels: [String],
        columnLabels: [String],
        values: [[Double]],
        tone: LGChartHeatTone = .blue,
        baseTint: Color? = nil,
        fixedDomain: ClosedRange<Double>? = nil,
        showsCellValues: Bool = false,
        cellCornerRadius: CGFloat = 5,
        cellGap: CGFloat = 1.5,
        height: CGFloat = 200,
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = true
    ) {
        self.rowLabels = rowLabels
        self.columnLabels = columnLabels
        self.values = values
        self.tone = tone
        self.baseTint = baseTint
        self.fixedDomain = fixedDomain
        self.showsCellValues = showsCellValues
        self.cellCornerRadius = cellCornerRadius
        self.cellGap = cellGap
        self.height = height
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
    }

    private func heatColor(normalized t: Double) -> Color {
        if let effectiveTint = baseTint ?? overrides.tint {
            let clamped = min(max(t.isFinite ? t : 0, 0), 1)
            let highContrast = contrast == .increased
            let minOpacity = scheme == .dark ? (highContrast ? 0.16 : 0.12) : (highContrast ? 0.14 : 0.09)
            let maxOpacity = highContrast ? 1.0 : 0.94
            return effectiveTint.opacity(minOpacity + clamped * (maxOpacity - minOpacity))
        }
        return tone.rampColor(normalized: t, scheme: scheme, highContrast: contrast == .increased)
    }

    public var body: some View {
        let rowCount = min(rowLabels.count, values.count)
        let colCount = columnLabels.count
        let totalCells = rowCount * colCount
        let flatValues = (0..<rowCount).flatMap { r in
            (0..<colCount).map { c in
                c < values[r].count && values[r][c].isFinite ? values[r][c] : 0
            }
        }
        let minVal = fixedDomain?.lowerBound ?? (flatValues.min() ?? 0)
        let maxVal = fixedDomain?.upperBound ?? (flatValues.max() ?? 1)
        let span = max(0.0001, maxVal - minVal)
        let activeRow = hoveredFlatIndex.map { $0 / max(1, colCount) }
        let activeCol = hoveredFlatIndex.map { $0 % max(1, colCount) }

        let heatMetric: (value: String?, caption: String?) = {
            if let idx = hoveredFlatIndex, idx < flatValues.count, let r = activeRow, let c = activeCol, r < rowCount, c < colCount {
                let v = LGChartMath.formatAxisValue(flatValues[idx])
                return (unit.map { "\(v) \($0)" } ?? v, "\(rowLabels[r]) · \(columnLabels[c])")
            }
            guard let peak = flatValues.max() else { return (nil, nil) }
            let v = LGChartMath.formatAxisValue(peak)
            return (unit.map { "\(v) \($0)" } ?? v, LGStrings.text("lg.chart.max", defaultValue: "最大值"))
        }()

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: heatMetric.value,
                metricCaption: heatMetric.caption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if showDataTable {
                LGChartDataTable(
                    columns: [LGStrings.text("lg.chart.row", defaultValue: "行")] + columnLabels,
                    rows: (0..<rowCount).map { r in
                        let cells = (0..<colCount).map { c in
                            let val = c < values[r].count ? values[r][c] : 0
                            return LGChartMath.formatAxisValue(val)
                        }
                        return LGChartTableRow(id: "\(r)-\(rowLabels[r])", cells: [rowLabels[r]] + cells)
                    }
                )
            } else if rowCount == 0 || colCount == 0 {
                LGChartEmptyView(height: height)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 6) {
                        // Row labels
                        VStack(spacing: cellGap) {
                            ForEach(0..<rowCount, id: \.self) { r in
                                Text(rowLabels[r])
                                    .font(.system(size: config.scaledFont(10), weight: activeRow == r ? .semibold : .regular, design: config.fontDesign))
                                    .foregroundStyle(activeRow == r ? overrides.resolvedTint(fallback: theme.accent) : .secondary)
                                    .frame(maxHeight: .infinity, alignment: .center)
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: 48, height: max(80, height - 44), alignment: .trailing)
                        .accessibilityHidden(true)

                        // Matrix grid
                        GeometryReader { geo in
                            let size = geo.size
                            let cellW = max(4, (size.width - cellGap * CGFloat(max(0, colCount - 1))) / CGFloat(colCount))
                            let cellH = max(4, (size.height - cellGap * CGFloat(max(0, rowCount - 1))) / CGFloat(rowCount))

                            ZStack(alignment: .topLeading) {
                                Canvas { ctx, _ in
                                    for r in 0..<rowCount {
                                        for c in 0..<colCount {
                                            let flatIdx = r * colCount + c
                                            let val = flatValues[flatIdx]
                                            let t = (val - minVal) / span
                                            let fill = heatColor(normalized: t)
                                            let rect = CGRect(
                                                x: CGFloat(c) * (cellW + cellGap),
                                                y: CGFloat(r) * (cellH + cellGap),
                                                width: cellW,
                                                height: cellH
                                            )
                                            let cr = min(cellCornerRadius, min(cellW, cellH) * 0.35)
                                            LGChartCanvasDraw.fillGlassHeatCell(
                                                rect: rect,
                                                cornerRadius: cr,
                                                color: fill,
                                                scheme: scheme,
                                                style: effectiveChartStyle,
                                                emphasized: hoveredFlatIndex == flatIdx,
                                                in: &ctx
                                            )

                                            if showsCellValues && cellW >= 24 && cellH >= 16 {
                                                let textColor: Color = t > 0.55 ? .white : .primary
                                                let label = Text(LGChartMath.formatAxisValue(val))
                                                    .font(.system(size: config.scaledFont(9.5), weight: .medium).monospacedDigit())
                                                    .foregroundStyle(textColor)
                                                ctx.draw(label, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
                                            }
                                        }
                                    }
                                }

                                if let idx = hoveredFlatIndex, let r = activeRow, let c = activeCol, r < rowCount, c < colCount {
                                    let cx = CGFloat(c) * (cellW + cellGap) + cellW * 0.5
                                    let cy = CGFloat(r) * (cellH + cellGap) + cellH * 0.5
                                    let suffix = unit.map { " \($0)" } ?? ""
                                    LGChartCallout(
                                        title: "\(rowLabels[r]) · \(columnLabels[c])",
                                        items: [
                                            LGChartCalloutItem(
                                                id: "v",
                                                label: LGStrings.text("lg.chart.value", defaultValue: "数值"),
                                                value: LGChartMath.formatAxisValue(flatValues[idx]) + suffix,
                                                color: heatColor(normalized: (flatValues[idx] - minVal) / span)
                                            ),
                                        ],
                                        anchorX: cx,
                                        anchorY: cy,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    let col = min(max(0, Int(floor(loc.x / max(1, cellW + cellGap)))), colCount - 1)
                                    let row = min(max(0, Int(floor(loc.y / max(1, cellH + cellGap)))), rowCount - 1)
                                    let next = row * colCount + col
                                    if hoveredFlatIndex != next { hoveredFlatIndex = next }
                                case .ended:
                                    if hoveredFlatIndex != nil { hoveredFlatIndex = nil }
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    let col = min(max(0, Int(floor(location.x / max(1, cellW + cellGap)))), colCount - 1)
                                    let row = min(max(0, Int(floor(location.y / max(1, cellH + cellGap)))), rowCount - 1)
                                    let next = row * colCount + col
                                    if hoveredFlatIndex != next { hoveredFlatIndex = next }
                                },
                                onEnd: { if hoveredFlatIndex != nil { hoveredFlatIndex = nil } }
                            )
                        }
                        .frame(height: max(80, height - 44))
                        .lgChartKeyboardNavigation(itemCount: totalCells, activeIndex: $hoveredFlatIndex)
                    }

                    // Column labels
                    HStack(spacing: 6) {
                        Spacer().frame(width: 48)
                        LGChartXAxisLabels(labels: columnLabels, slotCount: colCount, highlightedIndex: activeCol, bandCentered: true)
                    }

                    // Continuous 6-step color ramp legend
                    HStack(spacing: 6) {
                        Spacer()
                        Text(LGStrings.text("lg.chart.low", defaultValue: "低"))
                            .font(.system(size: config.scaledFont(9.5)))
                            .foregroundStyle(.secondary)
                        Text(LGChartMath.formatAxisValue(minVal))
                            .font(.system(size: config.scaledFont(9.5)).monospacedDigit())
                            .foregroundStyle(.secondary)
                        HStack(spacing: 2) {
                            ForEach(0..<6, id: \.self) { step in
                                let t = Double(step) / 5.0
                                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                    .fill(heatColor(normalized: t))
                                    .frame(width: 14, height: 8)
                            }
                        }
                        Text(LGChartMath.formatAxisValue(maxVal))
                            .font(.system(size: config.scaledFont(9.5)).monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(LGStrings.text("lg.chart.high", defaultValue: "高"))
                            .font(.system(size: config.scaledFont(9.5)))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.heatMap", defaultValue: "热力矩阵图")
        )
    }
}

// MARK: - LGHistogram

/// Histogram automatically binning raw continuous observations with enforced zero baseline,
/// 1.5pt bin gaps, optional Gaussian KDE density curve overlay, mean/median reference markers,
/// interactive bin hover callout, and accessible data table.
public struct LGHistogram: View {
    public let values: [Double]
    public var binCount: Int?
    public var showsDensityCurve: Bool
    public var showsMeanAndMedian: Bool
    public var tint: Color?
    public var height: CGFloat
    public var yAxisPosition: LGChartAxisPosition
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var xUnit: String?
    public var countUnit: String?
    public var showsDataTableToggle: Bool

    private struct HistogramCache: Equatable {
        let checksum: UInt64
        let binCount: Int?
        let showsDensityCurve: Bool
        let bins: [LGChartMath.HistogramBin]
        let stats: LGChartMath.BoxPlotStats?
        let kdeX: [Double]
        let kdeY: [Double]
    }

    @State private var hoveredIndex: Int?
    @State private var showDataTable = false
    @State private var histogramCache: HistogramCache?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    public init(
        values: [Double],
        binCount: Int? = nil,
        showsDensityCurve: Bool = true,
        showsMeanAndMedian: Bool = true,
        tint: Color? = nil,
        height: CGFloat = 200,
        yAxisPosition: LGChartAxisPosition = .trailing,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        xUnit: String? = nil,
        countUnit: String? = nil,
        showsDataTableToggle: Bool = true
    ) {
        self.values = values
        self.binCount = binCount
        self.showsDensityCurve = showsDensityCurve
        self.showsMeanAndMedian = showsMeanAndMedian
        self.tint = tint
        self.height = height
        self.yAxisPosition = yAxisPosition
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.xUnit = xUnit
        self.countUnit = countUnit
        self.showsDataTableToggle = showsDataTableToggle
    }

    private func computeHistogramPayload(checksum: UInt64) -> (
        bins: [LGChartMath.HistogramBin],
        stats: LGChartMath.BoxPlotStats?,
        kde: [(x: Double, density: Double)]
    ) {
        if let c = histogramCache,
           c.checksum == checksum,
           c.binCount == binCount,
           c.showsDensityCurve == showsDensityCurve {
            let kde = zip(c.kdeX, c.kdeY).map { (x: $0, density: $1) }
            return (c.bins, c.stats, kde)
        }
        let bins = LGChartMath.histogramBins(values: values, binCount: binCount)
        let stats = LGChartMath.boxPlotStats(values: values)
        let loX = bins.first?.lowerBound ?? 0
        let hiX = bins.last?.upperBound ?? 1
        let kde = showsDensityCurve ? LGChartMath.kdeBins(values: values, minValue: loX, maxValue: hiX, steps: 48) : []
        return (bins, stats, kde)
    }

    private func refreshHistogramCache(checksum: UInt64) {
        let bins = LGChartMath.histogramBins(values: values, binCount: binCount)
        let stats = LGChartMath.boxPlotStats(values: values)
        let loX = bins.first?.lowerBound ?? 0
        let hiX = bins.last?.upperBound ?? 1
        let kde = showsDensityCurve ? LGChartMath.kdeBins(values: values, minValue: loX, maxValue: hiX, steps: 48) : []
        histogramCache = HistogramCache(
            checksum: checksum,
            binCount: binCount,
            showsDensityCurve: showsDensityCurve,
            bins: bins,
            stats: stats,
            kdeX: kde.map(\.x),
            kdeY: kde.map(\.density)
        )
    }

    public var body: some View {
        let checksum = LGChartMath.dataChecksum(values)
        let payload = computeHistogramPayload(checksum: checksum)
        let bins = payload.bins
        let stats = payload.stats
        let maxCount = Double(bins.map(\.count).max() ?? 1)
        let yScale = LGChartMath.niceScale(for: [0, maxCount], tickCount: 4, includeZero: true)
        let ySpan = max(0.0001, yScale.maxValue - yScale.minValue)
        let loX = bins.first?.lowerBound ?? 0
        let hiX = bins.last?.upperBound ?? 1
        let xSpan = max(0.0001, hiX - loX)
        let kde = payload.kde
        let barColor = tint ?? overrides.tint ?? LGChartPalette.color(at: 0, scheme: scheme, theme: theme, highContrast: contrast == .increased)
        let kdeColor = LGChartPalette.color(at: 1, scheme: scheme, theme: theme, highContrast: contrast == .increased)
        let plotHeight = max(92, height - 34)
        let effectiveCountUnit = countUnit ?? LGStrings.text("lg.chart.count", defaultValue: "频数")

        let histMetric: (value: String?, caption: String?) = {
            if let idx = hoveredIndex, idx < bins.count {
                let b = bins[idx]
                let suffix = xUnit.map { " \($0)" } ?? ""
                return ("\(b.count) \(effectiveCountUnit)", "\(LGChartMath.formatAxisValue(b.lowerBound))–\(LGChartMath.formatAxisValue(b.upperBound))\(suffix)")
            }
            if let s = stats {
                return (
                    LGChartMath.formatAxisValue(s.mean) + (xUnit.map { " \($0)" } ?? ""),
                    "\(LGStrings.text("lg.chart.mean", defaultValue: "均值")) · \(LGStrings.text("lg.chart.median", defaultValue: "中位数")) \(LGChartMath.formatAxisValue(s.median))"
                )
            }
            return (nil, nil)
        }()

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: histMetric.value,
                metricCaption: histMetric.caption,
                unit: xUnit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if showDataTable {
                LGChartDataTable(
                    columns: [
                        LGStrings.text("lg.chart.binRange", defaultValue: "区间"),
                        effectiveCountUnit,
                        LGStrings.text("lg.chart.frequency", defaultValue: "频率"),
                    ],
                    rows: bins.map { b in
                        LGChartTableRow(
                            id: "\(b.index)",
                            cells: [
                                "\(LGChartMath.formatAxisValue(b.lowerBound))–\(LGChartMath.formatAxisValue(b.upperBound))",
                                "\(b.count)",
                                String(format: "%.1f%%", b.frequency * 100),
                            ]
                        )
                    }
                )
            } else if bins.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: yScale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            let slotW = size.width / CGFloat(bins.count)

                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: yScale, size: size)

                                Canvas { ctx, canvasSize in
                                    let gap: CGFloat = min(1.5, slotW * 0.15)
                                    let barW = max(2, slotW - gap)

                                    for (idx, bin) in bins.enumerated() {
                                        let isHovered = hoveredIndex == idx
                                        let h = canvasSize.height * CGFloat((Double(bin.count) - yScale.minValue) / ySpan)
                                        let barH = max(bin.count > 0 ? 2 : 0, h)
                                        let x = CGFloat(idx) * slotW + gap * 0.5
                                        let y = canvasSize.height - barH
                                        let rect = CGRect(x: x, y: y, width: barW, height: barH)
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: min(5, barW * 0.35),
                                            color: barColor,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )
                                    }

                                    // KDE density curve scaled to match total count * binWidth
                                    if !kde.isEmpty, let firstBin = bins.first, let stats {
                                        let binW = max(1e-9, firstBin.upperBound - firstBin.lowerBound)
                                        let scaleFactor = Double(stats.count) * binW
                                        let pts = kde.map { sample -> CGPoint in
                                            let x = canvasSize.width * CGFloat((sample.x - loX) / xSpan)
                                            let expectedCount = sample.density * scaleFactor
                                            let y = canvasSize.height * (1 - CGFloat((expectedCount - yScale.minValue) / ySpan))
                                            return CGPoint(x: x, y: min(canvasSize.height, max(0, y)))
                                        }
                                        let curve = LGChartMath.curvePath(points: pts, style: .monotone)
                                        LGChartCanvasDraw.drawGlassLine(
                                            path: curve,
                                            color: kdeColor,
                                            lineWidth: 2.0,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            in: &ctx
                                        )
                                    }

                                    // Mean & median vertical reference markers
                                    if showsMeanAndMedian, let stats {
                                        let markers: [(value: Double, color: Color, dash: [CGFloat])] = [
                                            (stats.mean, theme.warning, [5, 3]),
                                            (stats.median, theme.success, []),
                                        ]
                                        for m in markers {
                                            let mx = canvasSize.width * CGFloat((m.value - loX) / xSpan)
                                            if mx >= 0 && mx <= canvasSize.width {
                                                var p = Path()
                                                p.move(to: CGPoint(x: mx, y: 0))
                                                p.addLine(to: CGPoint(x: mx, y: canvasSize.height))
                                                ctx.stroke(p, with: .color(m.color.opacity(0.9)), style: StrokeStyle(lineWidth: 1.3, dash: m.dash))
                                            }
                                        }
                                    }

                                    for ref in referenceLines where ref.value.isFinite {
                                        let rx = canvasSize.width * CGFloat((ref.value - loX) / xSpan)
                                        if rx >= 0 && rx <= canvasSize.width {
                                            var p = Path()
                                            p.move(to: CGPoint(x: rx, y: 0))
                                            p.addLine(to: CGPoint(x: rx, y: canvasSize.height))
                                            ctx.stroke(
                                                p,
                                                with: .color((ref.color ?? theme.danger).opacity(0.85)),
                                                style: StrokeStyle(lineWidth: 1.2, dash: ref.dash.dashPattern)
                                            )
                                        }
                                    }
                                }

                                if let idx = hoveredIndex, idx < bins.count {
                                    let bin = bins[idx]
                                    let cx = (CGFloat(idx) + 0.5) * slotW
                                    let suffix = xUnit.map { " \($0)" } ?? ""
                                    LGChartCallout(
                                        title: "\(LGChartMath.formatAxisValue(bin.lowerBound))–\(LGChartMath.formatAxisValue(bin.upperBound))\(suffix)",
                                        items: [
                                            LGChartCalloutItem(id: "c", label: effectiveCountUnit, value: "\(bin.count)", color: barColor),
                                            LGChartCalloutItem(id: "f", label: LGStrings.text("lg.chart.frequency", defaultValue: "频率"), value: String(format: "%.1f%%", bin.frequency * 100)),
                                        ],
                                        anchorX: cx,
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
                                    let next = LGChartMath.nearestBandIndex(forX: loc.x, in: size.width, count: bins.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                case .ended:
                                    if hoveredIndex != nil { hoveredIndex = nil }
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    let next = LGChartMath.nearestBandIndex(forX: location.x, in: size.width, count: bins.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                },
                                onEnd: { if hoveredIndex != nil { hoveredIndex = nil } }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(itemCount: bins.count, activeIndex: $hoveredIndex)

                        LGChartXAxisLabels(
                            labels: bins.map { LGChartMath.formatAxisValue($0.lowerBound) } + [LGChartMath.formatAxisValue(hiX)],
                            slotCount: bins.count + 1,
                            highlightedIndex: nil
                        )
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: yScale, position: .trailing, height: plotHeight)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.histogram", defaultValue: "直方图")
        )
        .onAppear { refreshHistogramCache(checksum: checksum) }
        .onChange(of: checksum) { _, next in refreshHistogramCache(checksum: next) }
        .onChange(of: binCount) { _, _ in refreshHistogramCache(checksum: checksum) }
        .onChange(of: showsDensityCurve) { _, _ in refreshHistogramCache(checksum: checksum) }
    }
}

// MARK: - LGBoxPlot

/// Named sample distribution for `LGBoxPlot`.
public struct LGBoxPlotCategory: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let values: [Double]
    public var color: Color?

    public init(id: String? = nil, label: String, values: [Double], color: Color? = nil) {
        self.id = id ?? label
        self.label = label
        self.values = values
        self.color = color
    }
}

/// Multi-category Tukey box plot rendering whiskers, Q1–Q3 box, median line, mean diamond,
/// outlier dots, reference lines, interactive five-number summary callout, and accessible data table.
public struct LGBoxPlot: View {
    public let categories: [LGBoxPlotCategory]
    public var orientation: LGChartOrientation
    public var includeZero: Bool
    public var height: CGFloat
    public var yAxisPosition: LGChartAxisPosition
    public var fixedDomain: ClosedRange<Double>?
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool

    private struct BoxPlotCategoryCache {
        let id: String
        let checksum: UInt64
        let stats: LGChartMath.BoxPlotStats?
    }

    @State private var hoveredIndex: Int?
    @State private var showDataTable = false
    @State private var boxPlotCache: [BoxPlotCategoryCache] = []

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    public init(
        categories: [LGBoxPlotCategory],
        orientation: LGChartOrientation = .vertical,
        includeZero: Bool = false,
        height: CGFloat = 215,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = true
    ) {
        self.categories = categories
        self.orientation = orientation
        self.includeZero = includeZero
        self.height = height
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
    }

    private func computeCategoriesFingerprint(_ checksums: [UInt64]) -> UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        let prime: UInt64 = 1_099_511_628_211
        for (cat, cs) in zip(categories, checksums) {
            for byte in cat.id.utf8 {
                hash ^= UInt64(byte)
                hash &*= prime
            }
            var bits = cs
            for _ in 0..<8 {
                hash ^= (bits & 0xFF)
                hash &*= prime
                bits >>= 8
            }
        }
        return hash
    }

    private func refreshBoxPlotCache(checksums: [UInt64]) {
        boxPlotCache = zip(categories, checksums).map { cat, cs in
            BoxPlotCategoryCache(
                id: cat.id,
                checksum: cs,
                stats: LGChartMath.boxPlotStats(values: cat.values)
            )
        }
    }

    public var body: some View {
        let checksums = categories.map { LGChartMath.dataChecksum($0.values) }
        let categoriesFingerprint = computeCategoriesFingerprint(checksums)
        let cacheMatches = boxPlotCache.count == categories.count && zip(boxPlotCache, zip(categories, checksums)).allSatisfy { cached, pair in
            cached.id == pair.0.id && cached.checksum == pair.1
        }
        let computed: [(category: LGBoxPlotCategory, stats: LGChartMath.BoxPlotStats, color: Color)] = categories.enumerated().compactMap { idx, cat in
            let stats = cacheMatches ? boxPlotCache[idx].stats : LGChartMath.boxPlotStats(values: cat.values)
            guard let s = stats else { return nil }
            let color = cat.color
                ?? (idx == 0 ? overrides.tint : nil)
                ?? LGChartPalette.color(at: idx, scheme: scheme, theme: theme, highContrast: contrast == .increased)
            return (cat, s, color)
        }
        let allValues = computed.flatMap { [$0.stats.min, $0.stats.max] } + referenceLines.map(\.value)
        let scale = LGChartMath.niceScale(for: allValues, fixedDomain: fixedDomain, tickCount: 4, includeZero: includeZero)
        let span = max(0.0001, scale.maxValue - scale.minValue)
        let plotHeight = max(104, height - 34)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let boxEntry = hoveredIndex.flatMap { $0 < computed.count ? computed[$0] : nil } ?? computed.first
        let boxMetricText: String? = boxEntry.map { e in
            let v = LGChartMath.formatAxisValue(e.stats.median)
            return unit.map { "\(v) \($0)" } ?? v
        }
        let boxMetricCaption: String? = boxEntry.map { e in
            "\(e.category.label) · \(LGStrings.text("lg.chart.median", defaultValue: "中位数"))"
        }

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: boxMetricText,
                metricCaption: boxMetricCaption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if showDataTable {
                LGChartDataTable(
                    columns: [
                        LGStrings.text("lg.chart.category", defaultValue: "类别"),
                        LGStrings.text("lg.chart.min", defaultValue: "最小值"),
                        LGStrings.text("lg.chart.q1", defaultValue: "下四分位"),
                        LGStrings.text("lg.chart.median", defaultValue: "中位数"),
                        LGStrings.text("lg.chart.q3", defaultValue: "上四分位"),
                        LGStrings.text("lg.chart.max", defaultValue: "最大值"),
                    ],
                    rows: computed.map { entry in
                        LGChartTableRow(
                            id: entry.category.id,
                            cells: [
                                entry.category.label,
                                LGChartMath.formatAxisValue(entry.stats.min),
                                LGChartMath.formatAxisValue(entry.stats.q1),
                                LGChartMath.formatAxisValue(entry.stats.median),
                                LGChartMath.formatAxisValue(entry.stats.q3),
                                LGChartMath.formatAxisValue(entry.stats.max),
                            ]
                        )
                    }
                )
            } else if computed.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else if orientation == .horizontal {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(computed.enumerated()), id: \.element.category.id) { idx, entry in
                        let isHovered = hoveredIndex == idx
                        HStack(spacing: 8) {
                            Text(entry.category.label)
                                .font(.system(size: config.scaledFont(11), weight: isHovered ? .semibold : .regular))
                                .foregroundStyle(isHovered ? overrides.resolvedTint(fallback: theme.accent) : .secondary)
                                .frame(width: 72, alignment: .trailing)
                                .lineLimit(1)

                            Canvas { ctx, size in
                                let midY = size.height * 0.5
                                func xFor(_ v: Double) -> CGFloat {
                                    6 + (size.width - 12) * CGFloat((v - scale.minValue) / span)
                                }
                                let xLow = xFor(entry.stats.lowerWhisker)
                                let xQ1 = xFor(entry.stats.q1)
                                let xMed = xFor(entry.stats.median)
                                let xQ3 = xFor(entry.stats.q3)
                                let xHigh = xFor(entry.stats.upperWhisker)
                                let xMean = xFor(entry.stats.mean)

                                // Whisker line + caps
                                var whisker = Path()
                                whisker.move(to: CGPoint(x: xLow, y: midY))
                                whisker.addLine(to: CGPoint(x: xHigh, y: midY))
                                whisker.move(to: CGPoint(x: xLow, y: midY - 5))
                                whisker.addLine(to: CGPoint(x: xLow, y: midY + 5))
                                whisker.move(to: CGPoint(x: xHigh, y: midY - 5))
                                whisker.addLine(to: CGPoint(x: xHigh, y: midY + 5))
                                ctx.stroke(whisker, with: .color(entry.color.opacity(0.85)), lineWidth: 1.4)

                                // Q1–Q3 translucent glass box
                                let boxRect = CGRect(x: xQ1, y: midY - 7, width: max(2, xQ3 - xQ1), height: 14)
                                LGChartCanvasDraw.fillGlassBar(
                                    rect: boxRect,
                                    cornerRadius: 4,
                                    color: entry.color,
                                    orientation: .horizontal,
                                    scheme: scheme,
                                    style: effectiveChartStyle,
                                    emphasized: isHovered,
                                    in: &ctx
                                )

                                // Median line
                                var medLine = Path()
                                medLine.move(to: CGPoint(x: xMed, y: midY - 7))
                                medLine.addLine(to: CGPoint(x: xMed, y: midY + 7))
                                ctx.stroke(medLine, with: .color(entry.color), lineWidth: 2.4)

                                // Mean diamond
                                LGChartCanvasDraw.drawSymbol(.diamond, at: CGPoint(x: xMean, y: midY), radius: 3.4, color: theme.warning, seamColor: seamColor, in: &ctx)

                                // Outliers
                                for outlier in entry.stats.outliers {
                                    let xo = xFor(outlier)
                                    LGChartCanvasDraw.drawSymbol(.ring, at: CGPoint(x: xo, y: midY), radius: 2.8, color: entry.color, seamColor: seamColor, in: &ctx)
                                }
                            }
                            .frame(height: 22)

                            Text(LGChartMath.formatAxisValue(entry.stats.median))
                                .font(.system(size: config.scaledFont(10.5), weight: .semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .trailing)
                        }
                        .contentShape(Rectangle())
                        .onHover { hovering in
                            if hovering {
                                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                if hoveredIndex != idx { hoveredIndex = idx }
                            } else if hoveredIndex == idx {
                                hoveredIndex = nil
                            }
                        }
                    }
                }
                .lgChartKeyboardNavigation(itemCount: computed.count, activeIndex: $hoveredIndex)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            let slotW = size.width / CGFloat(computed.count)
                            let boxW = min(36, max(12, slotW * 0.44))

                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: scale, size: size)
                                LGChartHorizontalAnnotations(scale: scale, size: size, referenceLines: referenceLines, thresholdBands: [])

                                Canvas { ctx, canvasSize in
                                    func yFor(_ v: Double) -> CGFloat {
                                        canvasSize.height * (1 - CGFloat((v - scale.minValue) / span))
                                    }

                                    for (idx, entry) in computed.enumerated() {
                                        let isHovered = hoveredIndex == idx
                                        let cx = (CGFloat(idx) + 0.5) * slotW
                                        let yLow = yFor(entry.stats.lowerWhisker)
                                        let yQ1 = yFor(entry.stats.q1)
                                        let yMed = yFor(entry.stats.median)
                                        let yQ3 = yFor(entry.stats.q3)
                                        let yHigh = yFor(entry.stats.upperWhisker)
                                        let yMean = yFor(entry.stats.mean)
                                        let capHalf = boxW * 0.34

                                        var whisker = Path()
                                        whisker.move(to: CGPoint(x: cx, y: yHigh))
                                        whisker.addLine(to: CGPoint(x: cx, y: yQ3))
                                        whisker.move(to: CGPoint(x: cx, y: yQ1))
                                        whisker.addLine(to: CGPoint(x: cx, y: yLow))
                                        whisker.move(to: CGPoint(x: cx - capHalf, y: yHigh))
                                        whisker.addLine(to: CGPoint(x: cx + capHalf, y: yHigh))
                                        whisker.move(to: CGPoint(x: cx - capHalf, y: yLow))
                                        whisker.addLine(to: CGPoint(x: cx + capHalf, y: yLow))
                                        ctx.stroke(whisker, with: .color(entry.color.opacity(0.85)), lineWidth: 1.4)

                                        let boxRect = CGRect(x: cx - boxW * 0.5, y: yQ3, width: boxW, height: max(2, yQ1 - yQ3))
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: boxRect,
                                            cornerRadius: 5,
                                            color: entry.color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )

                                        var medLine = Path()
                                        medLine.move(to: CGPoint(x: cx - boxW * 0.5, y: yMed))
                                        medLine.addLine(to: CGPoint(x: cx + boxW * 0.5, y: yMed))
                                        ctx.stroke(medLine, with: .color(entry.color), lineWidth: 2.5)

                                        // Mean diamond
                                        LGChartCanvasDraw.drawSymbol(.diamond, at: CGPoint(x: cx, y: yMean), radius: 3.6, color: theme.warning, seamColor: seamColor, in: &ctx)

                                        // Outliers
                                        for outlier in entry.stats.outliers {
                                            LGChartCanvasDraw.drawSymbol(.ring, at: CGPoint(x: cx, y: yFor(outlier)), radius: 3.0, color: entry.color, seamColor: seamColor, in: &ctx)
                                        }
                                    }
                                }

                                if let idx = hoveredIndex, idx < computed.count {
                                    let entry = computed[idx]
                                    let cx = (CGFloat(idx) + 0.5) * slotW
                                    let suffix = unit.map { " \($0)" } ?? ""
                                    LGChartCallout(
                                        title: "\(entry.category.label) (n=\(entry.stats.count))",
                                        items: [
                                            LGChartCalloutItem(id: "max", label: LGStrings.text("lg.chart.max", defaultValue: "最大值"), value: LGChartMath.formatAxisValue(entry.stats.max) + suffix),
                                            LGChartCalloutItem(id: "q3", label: LGStrings.text("lg.chart.q3", defaultValue: "上四分位"), value: LGChartMath.formatAxisValue(entry.stats.q3) + suffix, color: entry.color),
                                            LGChartCalloutItem(id: "med", label: LGStrings.text("lg.chart.median", defaultValue: "中位数"), value: LGChartMath.formatAxisValue(entry.stats.median) + suffix, color: entry.color),
                                            LGChartCalloutItem(id: "q1", label: LGStrings.text("lg.chart.q1", defaultValue: "下四分位"), value: LGChartMath.formatAxisValue(entry.stats.q1) + suffix, color: entry.color),
                                            LGChartCalloutItem(id: "min", label: LGStrings.text("lg.chart.min", defaultValue: "最小值"), value: LGChartMath.formatAxisValue(entry.stats.min) + suffix),
                                        ],
                                        anchorX: cx,
                                        anchorY: 54,
                                        plotSize: size,
                                        width: 156
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    let next = LGChartMath.nearestBandIndex(forX: loc.x, in: size.width, count: computed.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                case .ended:
                                    if hoveredIndex != nil { hoveredIndex = nil }
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    let next = LGChartMath.nearestBandIndex(forX: location.x, in: size.width, count: computed.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                },
                                onEnd: {
                                    if hoveredIndex != nil { hoveredIndex = nil }
                                }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(itemCount: computed.count, activeIndex: $hoveredIndex)

                        LGChartXAxisLabels(
                            labels: computed.map(\.category.label),
                            slotCount: computed.count,
                            highlightedIndex: hoveredIndex,
                            bandCentered: true
                        )
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.boxPlot", defaultValue: "箱线图")
        )
        .onAppear { refreshBoxPlotCache(checksums: checksums) }
        .onChange(of: categoriesFingerprint) { _, _ in refreshBoxPlotCache(checksums: checksums) }
    }
}
