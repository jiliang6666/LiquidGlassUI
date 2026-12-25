import LiquidGlassCore
import SwiftUI

// MARK: - LGBarSeries & LGBarChart

/// Named series for multi-series grouped or stacked `LGBarChart`.
public struct LGBarSeries: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let values: [Double]
    public var color: Color?
    public var unit: String?

    public init(
        id: String? = nil,
        name: String,
        values: [Double],
        color: Color? = nil,
        unit: String? = nil
    ) {
        self.id = id ?? name
        self.name = name
        self.values = values
        self.color = color
        self.unit = unit
    }
}

/// Interactive bar chart supporting single-series and multi-series data, vertical & horizontal
/// orientations, grouped & stacked modes with 1.5pt canvas-colored seams, enforced zero baseline,
/// trailing Y-axis alignment, hover callout, sync group, and accessible data table.
public struct LGBarChart: View {
    public enum Layout: String, CaseIterable, Sendable {
        case grouped
        case stacked
    }

    public let data: [LGChartDataPoint]
    public let labels: [String]
    public let series: [LGBarSeries]
    public var orientation: LGChartOrientation
    public var layout: Layout
    public var height: CGFloat
    public var showsValues: Bool
    public var yAxisPosition: LGChartAxisPosition
    public var fixedDomain: ClosedRange<Double>?
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool
    public var syncID: String?

    private let isSingleSeriesMode: Bool

    @State private var hiddenSeriesIDs: Set<String> = []
    @State private var localHoveredIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartSyncGroup) private var syncGroup
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }

    /// Backward-compatible single-series initializer preserving `LGBarChart(data:height:showsValues:)`.
    public init(
        data: [LGChartDataPoint],
        height: CGFloat = 148,
        showsValues: Bool = true,
        orientation: LGChartOrientation = .vertical,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = false,
        syncID: String? = nil
    ) {
        self.data = data
        self.labels = data.map(\.label)
        self.series = [
            LGBarSeries(
                id: "__single__",
                name: title ?? LGStrings.text("lg.chart.value", defaultValue: "数值"),
                values: data.map(\.value)
            ),
        ]
        self.orientation = orientation
        self.layout = .grouped
        self.height = height
        self.showsValues = showsValues
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
        self.syncID = syncID
        self.isSingleSeriesMode = true
    }

    /// Multi-series grouped or stacked bar chart initializer.
    public init(
        labels: [String],
        series: [LGBarSeries],
        orientation: LGChartOrientation = .vertical,
        layout: Layout = .grouped,
        height: CGFloat = 200,
        showsValues: Bool = false,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = true,
        syncID: String? = nil
    ) {
        self.data = []
        self.labels = labels
        self.series = series
        self.orientation = orientation
        self.layout = layout
        self.height = height
        self.showsValues = showsValues
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
        self.syncID = syncID
        self.isSingleSeriesMode = false
    }

    private var chartSourceID: String {
        syncID ?? title ?? "bar-\(labels.joined(separator: "-"))"
    }

    private var activeIndex: Int? {
        syncGroup?.activeIndex ?? localHoveredIndex
    }

    private var visibleSeries: [(offset: Int, element: LGBarSeries)] {
        Array(series.enumerated()).filter { !hiddenSeriesIDs.contains($0.element.id) }
    }

    private func seriesColor(_ idx: Int, _ item: LGBarSeries) -> Color {
        item.color
            ?? (idx == 0 ? overrides.tint : nil)
            ?? LGChartPalette.color(at: idx, scheme: scheme, theme: theme, highContrast: contrast == .increased)
    }

    private func singleBarColor(at idx: Int) -> Color {
        if idx < data.count, let color = data[idx].color {
            return color
        }
        return overrides.resolvedTint(fallback: theme.accent)
    }

    private func updateHover(_ index: Int?, count: Int) {
        let clamped = index.map { min(max(0, $0), max(0, count - 1)) }
        guard clamped != localHoveredIndex else { return }
        localHoveredIndex = clamped
        if let syncGroup {
            if let clamped {
                let label = clamped < labels.count ? labels[clamped] : "#\(clamped + 1)"
                let val = visibleSeries.first.flatMap { clamped < $0.element.values.count ? $0.element.values[clamped] : nil }
                syncGroup.update(index: clamped, label: label, value: val, sourceID: chartSourceID)
            } else {
                syncGroup.clear(sourceID: chartSourceID)
            }
        }
    }

    public var body: some View {
        let slotCount = max(labels.count, series.map(\.values.count).max() ?? 0)
        let scaleValues: [Double] = {
            if layout == .stacked && !isSingleSeriesMode {
                let posTotals = (0..<slotCount).map { i in
                    visibleSeries.reduce(0.0) { acc, pair in
                        let v = i < pair.element.values.count && pair.element.values[i].isFinite ? pair.element.values[i] : 0
                        return v > 0 ? acc + v : acc
                    }
                }
                let negTotals = (0..<slotCount).map { i in
                    visibleSeries.reduce(0.0) { acc, pair in
                        let v = i < pair.element.values.count && pair.element.values[i].isFinite ? pair.element.values[i] : 0
                        return v < 0 ? acc + v : acc
                    }
                }
                return posTotals + negTotals + referenceLines.map(\.value)
            }
            return visibleSeries.flatMap { $0.element.values.filter(\.isFinite) } + referenceLines.map(\.value)
        }()
        // Bars always enforce a zero baseline per HIG so bar lengths stay strictly proportional.
        let scale = LGChartMath.niceScale(for: scaleValues, fixedDomain: fixedDomain, tickCount: 4, includeZero: true)
        let clampedActive = activeIndex.flatMap { $0 < slotCount ? $0 : nil }
        let plotHeight = max(84, height - 28)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let barDisplayIdx = clampedActive ?? (slotCount > 0 ? slotCount - 1 : nil)
        let barMetricText: String? = barDisplayIdx.flatMap { idx in
            guard !visibleSeries.isEmpty else { return nil }
            let total = visibleSeries.reduce(0.0) { acc, pair in
                let v = idx < pair.element.values.count && pair.element.values[idx].isFinite ? pair.element.values[idx] : 0
                return acc + v
            }
            let text = LGChartMath.formatAxisValue(total)
            return unit.map { "\(text) \($0)" } ?? text
        }
        let barMetricCaption: String? = barDisplayIdx.map { idx in
            let lbl = idx < labels.count ? labels[idx] : "#\(idx + 1)"
            return isSingleSeriesMode ? lbl : "\(lbl) · \(LGStrings.text("lg.chart.total", defaultValue: "总计"))"
        }

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: (title != nil || subtitle != nil) ? barMetricText : nil,
                metricCaption: (title != nil || subtitle != nil) ? barMetricCaption : nil,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if !isSingleSeriesMode && series.count > 1 {
                let entries = series.enumerated().map { idx, item in
                    LGChartLegendEntry(
                        id: item.id,
                        title: item.name,
                        style: LGChartSeriesStyle(color: seriesColor(idx, item)),
                        showsDash: false,
                        showsSymbol: false,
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
                        let vals = series.map { s in
                            idx < s.values.count ? LGChartMath.formatAxisValue(s.values[idx]) : "—"
                        }
                        return LGChartTableRow(id: "\(idx)-\(label)", cells: [label] + vals)
                    }
                )
            } else if slotCount == 0 || visibleSeries.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else if orientation == .horizontal {
                horizontalBody(slotCount: slotCount, scale: scale, clampedActive: clampedActive, seamColor: seamColor)
            } else {
                verticalBody(slotCount: slotCount, scale: scale, clampedActive: clampedActive, plotHeight: plotHeight, seamColor: seamColor)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.barChart", defaultValue: "条形图")
        )
    }

    @ViewBuilder
    private func verticalBody(
        slotCount: Int,
        scale: LGChartMath.AxisScale,
        clampedActive: Int?,
        plotHeight: CGFloat,
        seamColor: Color
    ) -> some View {
        let span = max(0.0001, scale.maxValue - scale.minValue)
        HStack(alignment: .top, spacing: 8) {
            if yAxisPosition == .leading && !isSingleSeriesMode {
                LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
            }

            VStack(spacing: 6) {
                GeometryReader { geo in
                    let size = geo.size
                    let slotW = size.width / CGFloat(max(1, slotCount))

                    ZStack(alignment: .topLeading) {
                        LGChartHorizontalGridlines(scale: scale, size: size)
                        LGChartHorizontalAnnotations(
                            scale: scale,
                            size: size,
                            referenceLines: referenceLines,
                            thresholdBands: []
                        )

                        Canvas { ctx, canvasSize in
                            let groupFraction: CGFloat = isSingleSeriesMode ? 0.62 : 0.72
                            let groupW = min(56 * CGFloat(layout == .grouped ? max(1, visibleSeries.count) : 1), slotW * groupFraction)
                            let clampedZero = min(max(0.0, scale.minValue), scale.maxValue)
                            let zeroY = canvasSize.height * (1 - CGFloat((clampedZero - scale.minValue) / span))

                            for idx in 0..<slotCount {
                                let isHovered = clampedActive == idx
                                let groupX = CGFloat(idx) * slotW + (slotW - groupW) * 0.5

                                if layout == .stacked && !isSingleSeriesMode {
                                    let seam: CGFloat = 1.5
                                    let posSegments = visibleSeries.compactMap { pair -> (offset: Int, element: LGBarSeries, value: Double)? in
                                        let v = idx < pair.element.values.count && pair.element.values[idx].isFinite ? pair.element.values[idx] : 0
                                        return v > 0 ? (pair.offset, pair.element, v) : nil
                                    }
                                    var runningPosY = zeroY
                                    for (segIdx, seg) in posSegments.enumerated() {
                                        let segH = max(2, canvasSize.height * CGFloat(seg.value / span))
                                        let drawH = segIdx > 0 ? max(1, segH - seam) : segH
                                        let topY = runningPosY - segH
                                        let rect = CGRect(x: groupX, y: topY, width: groupW, height: drawH)
                                        let color = seriesColor(seg.offset, seg.element)
                                        let isTopSegment = segIdx == posSegments.count - 1
                                        let radius: CGFloat = isTopSegment ? min(6, groupW * 0.28) : 2.0
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: radius,
                                            color: color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )
                                        runningPosY -= segH
                                    }

                                    let negSegments = visibleSeries.compactMap { pair -> (offset: Int, element: LGBarSeries, value: Double)? in
                                        let v = idx < pair.element.values.count && pair.element.values[idx].isFinite ? pair.element.values[idx] : 0
                                        return v < 0 ? (pair.offset, pair.element, abs(v)) : nil
                                    }
                                    var runningNegY = zeroY
                                    for (segIdx, seg) in negSegments.enumerated() {
                                        let segH = max(2, canvasSize.height * CGFloat(seg.value / span))
                                        let offsetSeam = segIdx > 0 ? seam : 0
                                        let drawH = segIdx > 0 ? max(1, segH - seam) : segH
                                        let rect = CGRect(x: groupX, y: runningNegY + offsetSeam, width: groupW, height: drawH)
                                        let color = seriesColor(seg.offset, seg.element)
                                        let isBottomSegment = segIdx == negSegments.count - 1
                                        let radius: CGFloat = isBottomSegment ? min(6, groupW * 0.28) : 2.0
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: radius,
                                            color: color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )
                                        runningNegY += segH
                                    }
                                } else {
                                    let count = max(1, visibleSeries.count)
                                    let interGap: CGFloat = count > 1 ? 2.5 : 0
                                    let barW = max(3, (groupW - interGap * CGFloat(count - 1)) / CGFloat(count))
                                    for (sIdx, pair) in visibleSeries.enumerated() {
                                        let raw = idx < pair.element.values.count && pair.element.values[idx].isFinite
                                            ? pair.element.values[idx]
                                            : 0
                                        let x = groupX + CGFloat(sIdx) * (barW + interGap)
                                        let yVal = canvasSize.height * (1 - CGFloat((min(max(raw, scale.minValue), scale.maxValue) - scale.minValue) / span))
                                        let barH = max(abs(raw) <= 1e-9 ? 2 : 4, abs(zeroY - yVal))
                                        let y = raw >= 0 ? min(zeroY - barH, canvasSize.height - barH) : zeroY
                                        let rect = CGRect(x: x, y: max(0, y), width: barW, height: min(canvasSize.height, barH))
                                        let color = isSingleSeriesMode ? singleBarColor(at: idx) : seriesColor(pair.offset, pair.element)
                                        let corner = min(7, barW * 0.40)
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: corner,
                                            color: color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )
                                        if showsValues && (isSingleSeriesMode || visibleSeries.count == 1) {
                                            let valueText = Text(LGChartMath.formatAxisValue(raw))
                                                .font(.system(size: config.scaledFont(9.5), weight: isHovered ? .semibold : .regular).monospacedDigit())
                                                .foregroundStyle(isHovered ? color : .secondary)
                                            let labelY = raw >= 0 ? max(7, rect.minY - 8) : min(canvasSize.height - 7, rect.maxY + 8)
                                            ctx.draw(valueText, at: CGPoint(x: x + barW * 0.5, y: labelY), anchor: .center)
                                        }
                                    }
                                }
                            }
                        }

                        if let idxHover = clampedActive, !isSingleSeriesMode || !showsValues {
                            let x = (CGFloat(idxHover) + 0.5) * slotW
                            let items: [LGChartCalloutItem] = visibleSeries.compactMap { offset, item in
                                guard idxHover < item.values.count else { return nil }
                                let color = isSingleSeriesMode ? singleBarColor(at: idxHover) : seriesColor(offset, item)
                                let suffix = item.unit ?? unit ?? ""
                                let val = LGChartMath.formatAxisValue(item.values[idxHover]) + (suffix.isEmpty ? "" : " \(suffix)")
                                return LGChartCalloutItem(id: item.id, label: item.name, value: val, color: color)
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

            if yAxisPosition == .trailing && !isSingleSeriesMode {
                LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
            }
        }
        .lgChartPlotWell()
    }

    @ViewBuilder
    private func horizontalBody(
        slotCount: Int,
        scale: LGChartMath.AxisScale,
        clampedActive: Int?,
        seamColor: Color
    ) -> some View {
        let span = max(0.0001, scale.maxValue - scale.minValue)
        VStack(alignment: .leading, spacing: 8) {
            ForEach(0..<slotCount, id: \.self) { idx in
                let label = idx < labels.count ? labels[idx] : "#\(idx + 1)"
                let isHovered = clampedActive == idx
                HStack(spacing: 8) {
                    Text(label)
                        .font(.system(size: config.scaledFont(11), weight: isHovered ? .semibold : .regular, design: config.fontDesign))
                        .foregroundStyle(isHovered ? overrides.resolvedTint(fallback: theme.accent) : .secondary)
                        .frame(width: 74, alignment: .trailing)
                        .lineLimit(1)

                    GeometryReader { geo in
                        let w = geo.size.width
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(scheme == .dark ? 0.06 : 0.04))

                            if layout == .stacked && !isSingleSeriesMode {
                                HStack(spacing: 1.5) {
                                    ForEach(visibleSeries, id: \.element.id) { offset, item in
                                        let raw = idx < item.values.count && item.values[idx].isFinite ? max(0, item.values[idx]) : 0
                                        let segW = max(0, w * CGFloat(raw / span) - 1.5)
                                        if segW > 0.5 {
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .fill(seriesColor(offset, item).opacity(isHovered ? 0.96 : 0.80))
                                                .frame(width: segW)
                                                .overlay {
                                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                        .strokeBorder(seamColor.opacity(0.6), lineWidth: 0.5)
                                                }
                                        }
                                    }
                                }
                            } else {
                                VStack(alignment: .leading, spacing: 2) {
                                    ForEach(visibleSeries, id: \.element.id) { offset, item in
                                        let raw = idx < item.values.count && item.values[idx].isFinite ? max(0, item.values[idx]) : 0
                                        let barW = max(raw > 0 ? 4 : 0, w * CGFloat(raw / span))
                                        let color = isSingleSeriesMode ? singleBarColor(at: idx) : seriesColor(offset, item)
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [color.opacity(isHovered ? 0.72 : 0.52), color.opacity(isHovered ? 0.96 : 0.80)],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                            .frame(width: barW)
                                    }
                                }
                            }
                        }
                    }
                    .frame(height: layout == .grouped && visibleSeries.count > 1 ? CGFloat(visibleSeries.count * 10 + 4) : 18)

                    let total = visibleSeries.reduce(0.0) { acc, pair in
                        let v = idx < pair.element.values.count && pair.element.values[idx].isFinite ? max(0, pair.element.values[idx]) : 0
                        return acc + v
                    }
                    Text(LGChartMath.formatAxisValue(total))
                        .font(.system(size: config.scaledFont(10.5), weight: isHovered ? .semibold : .regular).monospacedDigit())
                        .foregroundStyle(isHovered ? .primary : .secondary)
                        .frame(width: 44, alignment: .trailing)
                        .opacity((showsValues || isHovered) ? 1 : 0)
                }
                .contentShape(Rectangle())
                .onHover { hovering in
                    if hovering {
                        guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                        updateHover(idx, count: slotCount)
                    } else if localHoveredIndex == idx {
                        updateHover(nil, count: slotCount)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .lgChartKeyboardNavigation(
            itemCount: slotCount,
            activeIndex: $localHoveredIndex,
            onIndexChange: { updateHover($0, count: slotCount) }
        )
    }
}

// MARK: - LGDonutChart

/// Pure SwiftUI donut and pie chart (`innerRadiusRatio == 0` for pie, `> 0` for donut)
/// with 1.5pt canvas-colored slice gaps, hover/tap emphasis with spring pop, live center KPI,
/// interactive legend toggling, and optional accessible data table.
public struct LGDonutChart: View {
    public let segments: [LGChartDataPoint]
    public var size: CGFloat
    public var lineWidth: CGFloat
    public var innerRadiusRatio: CGFloat?
    public var centerTitle: String?
    public var centerValue: String?
    public var title: String?
    public var subtitle: String?
    public var showsDataTableToggle: Bool
    public var onSelect: ((LGChartDataPoint) -> Void)?

    @State private var hoveredID: String?
    @State private var selectedID: String?
    @State private var hiddenIDs: Set<String> = []
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }

    public init(
        segments: [LGChartDataPoint],
        size: CGFloat = 112,
        lineWidth: CGFloat = 14,
        innerRadiusRatio: CGFloat? = nil,
        centerTitle: String? = nil,
        centerValue: String? = nil,
        title: String? = nil,
        subtitle: String? = nil,
        showsDataTableToggle: Bool = false,
        onSelect: ((LGChartDataPoint) -> Void)? = nil
    ) {
        self.segments = segments
        self.size = size
        self.lineWidth = lineWidth
        self.innerRadiusRatio = innerRadiusRatio
        self.centerTitle = centerTitle
        self.centerValue = centerValue
        self.title = title
        self.subtitle = subtitle
        self.showsDataTableToggle = showsDataTableToggle
        self.onSelect = onSelect
    }

    private func paletteColor(_ index: Int, override: Color?) -> Color {
        override
            ?? (index == 0 ? overrides.tint : nil)
            ?? LGChartPalette.color(at: index, scheme: scheme, theme: theme, highContrast: contrast == .increased)
    }

    private struct SliceGeometry: Identifiable {
        let id: String
        let item: LGChartDataPoint
        let value: Double
        let fraction: Double
        let startAngle: Double
        let endAngle: Double
        let color: Color
    }

    public var body: some View {
        let activeSegments = segments.enumerated().filter { !hiddenIDs.contains($0.element.id) }
        let cleanedValues = activeSegments.map { $0.element.value.isFinite ? max(0, $0.element.value) : 0 }
        let total = cleanedValues.reduce(0, +)
        let slices: [SliceGeometry] = {
            var angle = -Double.pi / 2
            return activeSegments.enumerated().map { listIdx, pair in
                let val = cleanedValues[listIdx]
                let frac = total > 0 ? val / total : 0
                let sweep = frac * Double.pi * 2
                let start = angle
                angle += sweep
                return SliceGeometry(
                    id: pair.element.id,
                    item: pair.element,
                    value: val,
                    fraction: frac,
                    startAngle: start,
                    endAngle: angle,
                    color: paletteColor(pair.offset, override: pair.element.color)
                )
            }
        }()

        let effectiveInnerRatio: CGFloat = {
            if let explicit = innerRadiusRatio {
                return min(max(0, explicit), 0.85)
            }
            return min(max(0, 1 - (lineWidth * 2 / max(1, size))), 0.85)
        }()
        let activeID = hoveredID ?? selectedID
        let focusedSlice = slices.first { $0.id == activeID }
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if showDataTable {
                LGChartDataTable(
                    columns: [
                        LGStrings.text("lg.chart.category", defaultValue: "类别"),
                        LGStrings.text("lg.chart.value", defaultValue: "数值"),
                        LGStrings.text("lg.chart.share", defaultValue: "占比"),
                    ],
                    rows: slices.map { s in
                        LGChartTableRow(
                            id: s.id,
                            cells: [s.item.label, LGChartMath.formatAxisValue(s.value), "\(Int((s.fraction * 100).rounded()))%"]
                        )
                    }
                )
            } else {
                HStack(spacing: LG.Space.lg) {
                    ZStack {
                        Canvas { ctx, canvasSize in
                            let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
                            let outerBase = max(1, min(canvasSize.width, canvasSize.height) * 0.5 - 5)
                            let innerR = outerBase * effectiveInnerRatio

                            if total <= 0 {
                                let ring = Path(ellipseIn: CGRect(x: center.x - outerBase, y: center.y - outerBase, width: outerBase * 2, height: outerBase * 2))
                                ctx.fill(ring, with: .color(Color.primary.opacity(0.08)))
                                return
                            }

                            let visibleSliceCount = slices.filter({ $0.fraction > 0 }).count
                            let gapRad: Double = visibleSliceCount > 1 ? 0.022 : 0
                            for slice in slices where slice.fraction > 0 {
                                let emphasized = activeID == slice.id
                                let outerR = emphasized ? outerBase + 3.5 : outerBase
                                let midAngle = (slice.startAngle + slice.endAngle) * 0.5
                                let popOffset: CGFloat = emphasized && !reduceMotion ? 2.8 : 0
                                let sc = CGPoint(
                                    x: center.x + CGFloat(cos(midAngle)) * popOffset,
                                    y: center.y + CGFloat(sin(midAngle)) * popOffset
                                )
                                let insetStart = slice.startAngle + min(gapRad * 0.5, (slice.endAngle - slice.startAngle) * 0.25)
                                let insetEnd = slice.endAngle - min(gapRad * 0.5, (slice.endAngle - slice.startAngle) * 0.25)
                                var path = Path()
                                if innerR <= 0.5 {
                                    path.move(to: sc)
                                    path.addArc(center: sc, radius: outerR, startAngle: .radians(insetStart), endAngle: .radians(insetEnd), clockwise: false)
                                    path.closeSubpath()
                                } else {
                                    path.addArc(center: sc, radius: outerR, startAngle: .radians(insetStart), endAngle: .radians(insetEnd), clockwise: false)
                                    path.addArc(center: sc, radius: innerR, startAngle: .radians(insetEnd), endAngle: .radians(insetStart), clockwise: true)
                                    path.closeSubpath()
                                }
                                let alpha: Double = activeID == nil || emphasized ? 0.90 : 0.42
                                if effectiveChartStyle == .liquidGlass {
                                    ctx.fill(
                                        path,
                                        with: .radialGradient(
                                            Gradient(colors: [
                                                slice.color.opacity(alpha * 0.72),
                                                slice.color.opacity(alpha),
                                            ]),
                                            center: sc,
                                            startRadius: innerR,
                                            endRadius: outerR
                                        )
                                    )
                                    ctx.fill(
                                        path,
                                        with: .linearGradient(
                                            Gradient(colors: [
                                                Color.white.opacity(scheme == .dark ? (emphasized ? 0.28 : 0.16) : (emphasized ? 0.44 : 0.30)),
                                                Color.clear,
                                            ]),
                                            startPoint: CGPoint(x: sc.x, y: sc.y - outerR),
                                            endPoint: CGPoint(x: sc.x, y: sc.y + outerR * 0.25)
                                        )
                                    )
                                    ctx.stroke(
                                        path,
                                        with: .color(Color.white.opacity(scheme == .dark ? (emphasized ? 0.42 : 0.18) : (emphasized ? 0.78 : 0.55))),
                                        lineWidth: emphasized ? 1.1 : 0.65
                                    )
                                } else {
                                    ctx.fill(path, with: .color(slice.color.opacity(alpha)))
                                    if visibleSliceCount > 1 {
                                        ctx.stroke(path, with: .color(seamColor), lineWidth: 1.5)
                                    }
                                }
                            }
                        }
                        .contentShape(Circle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let loc):
                                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                let next = hitSlice(at: loc, in: CGSize(width: size, height: size), innerRatio: effectiveInnerRatio, slices: slices)?.id
                                if hoveredID != next { hoveredID = next }
                            case .ended:
                                if hoveredID != nil { hoveredID = nil }
                            }
                        }
                        .onTapGesture { location in
                            if let hit = hitSlice(at: location, in: CGSize(width: size, height: size), innerRatio: effectiveInnerRatio, slices: slices) {
                                withAnimation(LGChartMotion.spring(base: 0.22, config: config, overrides: overrides, reduceMotion: reduceMotion)) {
                                    selectedID = selectedID == hit.id ? nil : hit.id
                                }
                                onSelect?(hit.item)
                            }
                        }
                        .animation(LGChartMotion.spring(base: 0.22, config: config, overrides: overrides, reduceMotion: reduceMotion), value: activeID)

                        if effectiveInnerRatio >= 0.45 {
                            let displayedValue: String? = {
                                if let focusedSlice {
                                    return "\(Int((focusedSlice.fraction * 100).rounded()))%"
                                }
                                return centerValue ?? (total > 0 ? LGChartMath.formatAxisValue(total) : nil)
                            }()
                            let displayedTitle: String? = {
                                if let focusedSlice {
                                    return focusedSlice.item.label
                                }
                                return centerTitle
                            }()

                            if let displayedValue {
                                ZStack {
                                    if effectiveChartStyle == .liquidGlass {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: scheme == .dark
                                                        ? [Color.white.opacity(0.08), Color.white.opacity(0.02)]
                                                        : [Color.white.opacity(0.68), Color.white.opacity(0.24)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .overlay {
                                                Circle()
                                                    .strokeBorder(
                                                        Color.white.opacity(scheme == .dark ? 0.16 : 0.78),
                                                        lineWidth: 0.7
                                                    )
                                            }
                                            .frame(width: size * effectiveInnerRatio * 0.88, height: size * effectiveInnerRatio * 0.88)
                                    }
                                    let allowsMetricMotion = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
                                    VStack(spacing: 1) {
                                        Text(displayedValue)
                                            .font(.system(size: max(13, size * 0.145), weight: .semibold, design: .rounded).monospacedDigit())
                                            .foregroundStyle(.primary)
                                            .contentTransition(allowsMetricMotion ? .numericText() : .identity)
                                            .animation(LGChartMotion.transition(base: 0.16, config: config, overrides: overrides, reduceMotion: reduceMotion), value: displayedValue)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                        if let displayedTitle {
                                            Text(displayedTitle)
                                                .font(.system(size: max(9, size * 0.085)))
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(maxWidth: size * effectiveInnerRatio * 0.74)
                                }
                                .allowsHitTesting(false)
                            }
                        }
                    }
                    .frame(width: size, height: size)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(segments.enumerated()), id: \.element.id) { idx, item in
                            let isHidden = hiddenIDs.contains(item.id)
                            let slice = slices.first { $0.id == item.id }
                            let pct = Int(((slice?.fraction ?? 0) * 100).rounded())
                            let color = paletteColor(idx, override: item.color)
                            let emphasized = activeID == item.id
                            Button {
                                withAnimation(LGChartMotion.transition(base: 0.18, config: config, overrides: overrides, reduceMotion: reduceMotion)) {
                                    if isHidden {
                                        hiddenIDs.remove(item.id)
                                    } else if activeSegments.count > 1 {
                                        hiddenIDs.insert(item.id)
                                        if selectedID == item.id { selectedID = nil }
                                        if hoveredID == item.id { hoveredID = nil }
                                    }
                                }
                            } label: {
                                HStack(spacing: 7) {
                                    Circle()
                                        .fill(isHidden ? Color.secondary.opacity(0.35) : color)
                                        .frame(width: 8, height: 8)
                                    Text(item.label)
                                        .font(.system(size: config.scaledFont(11.5), weight: emphasized ? .semibold : .regular))
                                        .foregroundStyle(isHidden ? Color.secondary.opacity(0.45) : (emphasized ? .primary : .secondary))
                                        .strikethrough(isHidden, color: .secondary.opacity(0.45))
                                        .lineLimit(1)
                                    Spacer(minLength: 8)
                                    Text(isHidden ? "—" : "\(pct)%")
                                        .font(.system(size: config.scaledFont(11), weight: .semibold).monospacedDigit())
                                        .foregroundStyle(isHidden ? Color.secondary.opacity(0.45) : .primary)
                                }
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                if hovering {
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    if !isHidden && hoveredID != item.id {
                                        hoveredID = item.id
                                    }
                                } else if hoveredID == item.id {
                                    hoveredID = nil
                                }
                            }
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + (
                effectiveInnerRatio <= 0.01
                    ? LGStrings.text("lg.chart.a11y.pieChart", defaultValue: "饼图")
                    : LGStrings.text("lg.chart.a11y.donutChart", defaultValue: "环形图")
            )
        )
    }

    private func hitSlice(
        at point: CGPoint,
        in size: CGSize,
        innerRatio: CGFloat,
        slices: [SliceGeometry]
    ) -> SliceGeometry? {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let dx = point.x - center.x
        let dy = point.y - center.y
        let dist = hypot(dx, dy)
        let outerBase = max(1, min(size.width, size.height) * 0.5 - 5)
        let innerR = outerBase * innerRatio
        guard dist >= innerR * 0.9 && dist <= outerBase + 4 else { return nil }
        var angle = atan2(Double(dy), Double(dx))
        if angle < -Double.pi / 2 {
            angle += Double.pi * 2
        }
        return slices.first { $0.fraction > 0 && angle >= $0.startAngle && angle <= $0.endAngle }
    }
}

// MARK: - LGRangeBarChart

/// Floating interval datum for `LGRangeBarChart` (e.g., daily temperature low–high, latency p50–p99, or Gantt schedules).
public struct LGRangeBarItem: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let start: Double
    public let end: Double
    public var midpoint: Double?
    public var group: String?
    public var color: Color?

    public init(
        id: String? = nil,
        label: String,
        start: Double,
        end: Double,
        midpoint: Double? = nil,
        group: String? = nil,
        color: Color? = nil
    ) {
        self.id = id ?? label
        self.label = label
        self.start = min(start, end)
        self.end = max(start, end)
        self.midpoint = midpoint
        self.group = group
        self.color = color
    }
}

/// Floating min–max interval bar chart supporting horizontal Gantt timelines and vertical range bars,
/// midpoint markers, reference lines, hover span callout, and accessible data table.
public struct LGRangeBarChart: View {
    public let items: [LGRangeBarItem]
    public var orientation: LGChartOrientation
    public var height: CGFloat
    public var yAxisPosition: LGChartAxisPosition
    public var fixedDomain: ClosedRange<Double>?
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsMidpoint: Bool
    public var showsDataTableToggle: Bool

    @State private var hoveredIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }

    public init(
        items: [LGRangeBarItem],
        orientation: LGChartOrientation = .horizontal,
        height: CGFloat = 200,
        yAxisPosition: LGChartAxisPosition = .trailing,
        fixedDomain: ClosedRange<Double>? = nil,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsMidpoint: Bool = true,
        showsDataTableToggle: Bool = true
    ) {
        self.items = items
        self.orientation = orientation
        self.height = height
        self.yAxisPosition = yAxisPosition
        self.fixedDomain = fixedDomain
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsMidpoint = showsMidpoint
        self.showsDataTableToggle = showsDataTableToggle
    }

    private var groupOrder: [String] {
        var seen: [String] = []
        for item in items {
            if let g = item.group, !seen.contains(g) {
                seen.append(g)
            }
        }
        return seen
    }

    private func colorFor(_ item: LGRangeBarItem, index: Int) -> Color {
        if let color = item.color { return color }
        if let group = item.group, let groupIdx = groupOrder.firstIndex(of: group) {
            if groupIdx == 0, let overrideTint = overrides.tint { return overrideTint }
            return LGChartPalette.color(at: groupIdx, scheme: scheme, theme: theme, highContrast: contrast == .increased)
        }
        return overrides.tint ?? LGChartPalette.color(at: 0, scheme: scheme, theme: theme, highContrast: contrast == .increased)
    }

    public var body: some View {
        let values = items.flatMap { [$0.start, $0.end] } + referenceLines.map(\.value)
        let scale = LGChartMath.niceScale(for: values, fixedDomain: fixedDomain, tickCount: 4, includeZero: false)
        let span = max(0.0001, scale.maxValue - scale.minValue)
        let plotHeight = max(100, height - 30)
        let seamColor = LGChartCanvasDraw.seamColor(theme: theme, scheme: scheme)

        let rangeDisplayItem: LGRangeBarItem? = hoveredIndex.flatMap { $0 < items.count ? items[$0] : nil }
        let rangeMetricText: String? = {
            if let it = rangeDisplayItem {
                let s = "\(LGChartMath.formatAxisValue(it.start)) – \(LGChartMath.formatAxisValue(it.end))"
                return unit.map { "\(s) \($0)" } ?? s
            }
            guard let lo = items.map(\.start).min(), let hi = items.map(\.end).max() else { return nil }
            let s = "\(LGChartMath.formatAxisValue(lo)) – \(LGChartMath.formatAxisValue(hi))"
            return unit.map { "\(s) \($0)" } ?? s
        }()
        let rangeMetricCaption: String? = {
            if let it = rangeDisplayItem {
                let d = LGChartMath.formatAxisValue(it.end - it.start)
                return "\(it.label) · \(LGStrings.text("lg.chart.span", defaultValue: "跨度")) \(d)"
            }
            guard let lo = items.map(\.start).min(), let hi = items.map(\.end).max() else { return nil }
            let d = LGChartMath.formatAxisValue(hi - lo)
            return "\(LGStrings.text("lg.chart.span", defaultValue: "跨度")) \(d)"
        }()

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: rangeMetricText,
                metricCaption: rangeMetricCaption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if !groupOrder.isEmpty {
                let entries = groupOrder.enumerated().map { idx, name in
                    LGChartLegendEntry(
                        id: name,
                        title: name,
                        style: LGChartSeriesStyle(color: LGChartPalette.color(at: idx, scheme: scheme, theme: theme, highContrast: contrast == .increased)),
                        showsDash: false,
                        showsSymbol: false,
                        isHidden: false
                    )
                }
                LGChartLegendStrip(entries: entries, trailingHint: nil, onToggle: nil)
            }

            if showDataTable {
                LGChartDataTable(
                    columns: [
                        LGStrings.text("lg.chart.category", defaultValue: "类别"),
                        LGStrings.text("lg.chart.start", defaultValue: "起点"),
                        LGStrings.text("lg.chart.end", defaultValue: "终点"),
                        LGStrings.text("lg.chart.span", defaultValue: "跨度"),
                    ],
                    rows: items.map { it in
                        LGChartTableRow(
                            id: it.id,
                            cells: [
                                it.label,
                                LGChartMath.formatAxisValue(it.start),
                                LGChartMath.formatAxisValue(it.end),
                                LGChartMath.formatAxisValue(it.end - it.start),
                            ]
                        )
                    }
                )
            } else if items.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else if orientation == .horizontal {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                        let isHovered = hoveredIndex == idx
                        let color = colorFor(item, index: idx)
                        let mid = item.midpoint ?? (item.start + item.end) * 0.5
                        HStack(spacing: 8) {
                            Text(item.label)
                                .font(.system(size: config.scaledFont(11), weight: isHovered ? .semibold : .regular, design: config.fontDesign))
                                .foregroundStyle(isHovered ? overrides.resolvedTint(fallback: theme.accent) : .secondary)
                                .frame(width: 82, alignment: .trailing)
                                .lineLimit(1)

                            GeometryReader { geo in
                                let w = geo.size.width
                                let x0 = w * CGFloat((item.start - scale.minValue) / span)
                                let x1 = w * CGFloat((item.end - scale.minValue) / span)
                                let barW = max(6, x1 - x0)
                                let xm = w * CGFloat((mid - scale.minValue) / span)

                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(Color.primary.opacity(scheme == .dark ? 0.06 : 0.04))

                                    ForEach(referenceLines) { ref in
                                        let rx = w * CGFloat((ref.value - scale.minValue) / span)
                                        if rx >= 0 && rx <= w {
                                            Rectangle()
                                                .fill((ref.color ?? theme.warning).opacity(0.65))
                                                .frame(width: 1)
                                                .offset(x: rx)
                                        }
                                    }

                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    color.opacity(isHovered ? 0.94 : 0.78),
                                                    color.opacity(isHovered ? 0.68 : 0.48),
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .overlay {
                                            Capsule()
                                                .strokeBorder(
                                                    Color.white.opacity(scheme == .dark ? (isHovered ? 0.50 : 0.25) : (isHovered ? 0.80 : 0.55)),
                                                    lineWidth: 0.75
                                                )
                                        }
                                        .frame(width: barW, height: 12)
                                        .offset(x: x0)

                                    if showsMidpoint {
                                        Circle()
                                            .fill(seamColor)
                                            .frame(width: 5, height: 5)
                                            .offset(x: max(0, xm - 2.5))
                                    }
                                }
                            }
                            .frame(height: 18)

                            Text("\(LGChartMath.formatAxisValue(item.start))–\(LGChartMath.formatAxisValue(item.end))")
                                .font(.system(size: config.scaledFont(10), weight: isHovered ? .semibold : .regular).monospacedDigit())
                                .foregroundStyle(isHovered ? .primary : .secondary)
                                .frame(width: 64, alignment: .trailing)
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

                    // Bottom numeric axis ticks
                    HStack(spacing: 8) {
                        Spacer().frame(width: 82)
                        GeometryReader { geo in
                            ForEach(Array(scale.ticks.enumerated()), id: \.offset) { _, tick in
                                let x = geo.size.width * CGFloat((tick - scale.minValue) / span)
                                Text(LGChartMath.formatAxisValue(tick))
                                    .font(.system(size: config.scaledFont(9.5)).monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .fixedSize()
                                    .position(x: min(max(12, x), max(12, geo.size.width - 12)), y: 7)
                            }
                        }
                        .frame(height: 14)
                        .accessibilityHidden(true)
                        Spacer().frame(width: 64)
                    }
                }
                .lgChartKeyboardNavigation(itemCount: items.count, activeIndex: $hoveredIndex)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            let slotW = size.width / CGFloat(max(1, items.count))

                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: scale, size: size)
                                LGChartHorizontalAnnotations(scale: scale, size: size, referenceLines: referenceLines, thresholdBands: [])

                                Canvas { ctx, canvasSize in
                                    let barW = min(26, max(8, slotW * 0.44))
                                    for (idx, item) in items.enumerated() {
                                        let isHovered = hoveredIndex == idx
                                        let color = colorFor(item, index: idx)
                                        let yTop = canvasSize.height * (1 - CGFloat((item.end - scale.minValue) / span))
                                        let yBot = canvasSize.height * (1 - CGFloat((item.start - scale.minValue) / span))
                                        let barH = max(6, yBot - yTop)
                                        let cx = (CGFloat(idx) + 0.5) * slotW
                                        let rect = CGRect(x: cx - barW * 0.5, y: yTop, width: barW, height: barH)
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: barW * 0.5,
                                            color: color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )
                                        if showsMidpoint {
                                            let mid = item.midpoint ?? (item.start + item.end) * 0.5
                                            let ym = canvasSize.height * (1 - CGFloat((mid - scale.minValue) / span))
                                            LGChartCanvasDraw.drawSymbol(.circle, at: CGPoint(x: cx, y: ym), radius: 2.8, color: seamColor, seamColor: color, in: &ctx)
                                        }
                                    }
                                }

                                if let idx = hoveredIndex, idx < items.count {
                                    let it = items[idx]
                                    let cx = (CGFloat(idx) + 0.5) * slotW
                                    let suffix = unit.map { " \($0)" } ?? ""
                                    LGChartCallout(
                                        title: it.label,
                                        items: [
                                            LGChartCalloutItem(id: "s", label: LGStrings.text("lg.chart.start", defaultValue: "起点"), value: LGChartMath.formatAxisValue(it.start) + suffix, color: colorFor(it, index: idx)),
                                            LGChartCalloutItem(id: "e", label: LGStrings.text("lg.chart.end", defaultValue: "终点"), value: LGChartMath.formatAxisValue(it.end) + suffix, color: colorFor(it, index: idx)),
                                            LGChartCalloutItem(id: "d", label: LGStrings.text("lg.chart.span", defaultValue: "跨度"), value: LGChartMath.formatAxisValue(it.end - it.start) + suffix),
                                        ],
                                        anchorX: cx,
                                        anchorY: 40,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    let next = LGChartMath.nearestBandIndex(forX: loc.x, in: size.width, count: items.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                case .ended:
                                    if hoveredIndex != nil { hoveredIndex = nil }
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    let next = LGChartMath.nearestBandIndex(forX: location.x, in: size.width, count: items.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                },
                                onEnd: { if hoveredIndex != nil { hoveredIndex = nil } }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(itemCount: items.count, activeIndex: $hoveredIndex)

                        LGChartXAxisLabels(labels: items.map(\.label), slotCount: items.count, highlightedIndex: hoveredIndex, bandCentered: true)
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.rangeBarChart", defaultValue: "区间条形图")
        )
    }
}

// MARK: - LGWaterfallChart

/// Waterfall bridge chart visualizing cumulative positive/negative deltas and subtotals/totals,
/// with dashed horizontal connector hairlines, explicit `+`/`−` dual-channel labels, and enforced zero baseline.
public struct LGWaterfallChart: View {
    public let items: [LGWaterfallItem]
    public var appendTotal: Bool
    public var totalLabel: String?
    public var showsConnectors: Bool
    public var height: CGFloat
    public var yAxisPosition: LGChartAxisPosition
    public var referenceLines: [LGChartReferenceLine]
    public var title: String?
    public var subtitle: String?
    public var unit: String?
    public var showsDataTableToggle: Bool

    @State private var hoveredIndex: Int?
    @State private var showDataTable = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgChartStyle) private var chartStyle
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var effectiveChartStyle: LGChartStyle {
        chartStyle.resolved(usesDynamicGlass: theme.usesDynamicGlass(reduceTransparency: reduceTransparency))
    }

    public init(
        items: [LGWaterfallItem],
        appendTotal: Bool = true,
        totalLabel: String? = nil,
        showsConnectors: Bool = true,
        height: CGFloat = 210,
        yAxisPosition: LGChartAxisPosition = .trailing,
        referenceLines: [LGChartReferenceLine] = [],
        title: String? = nil,
        subtitle: String? = nil,
        unit: String? = nil,
        showsDataTableToggle: Bool = true
    ) {
        self.items = items
        self.appendTotal = appendTotal
        self.totalLabel = totalLabel
        self.showsConnectors = showsConnectors
        self.height = height
        self.yAxisPosition = yAxisPosition
        self.referenceLines = referenceLines
        self.title = title
        self.subtitle = subtitle
        self.unit = unit
        self.showsDataTableToggle = showsDataTableToggle
    }

    private func colorFor(_ step: LGChartMath.WaterfallStep) -> Color {
        if let custom = items.first(where: { $0.id == step.id })?.color {
            return custom
        }
        if step.isTotal {
            return overrides.resolvedTint(fallback: theme.accent)
        }
        return step.isPositive ? theme.success : theme.danger
    }

    public var body: some View {
        let steps = LGChartMath.waterfallSteps(items: items, appendTotal: appendTotal, totalLabel: totalLabel)
        let values = steps.flatMap { [$0.start, $0.end] } + referenceLines.map(\.value)
        let scale = LGChartMath.niceScale(for: values, tickCount: 4, includeZero: true)
        let span = max(0.0001, scale.maxValue - scale.minValue)
        let plotHeight = max(92, height - 34)

        let wfStep = hoveredIndex.flatMap { $0 < steps.count ? steps[$0] : nil } ?? steps.last
        let wfMetricText: String? = wfStep.map { s in
            let v = s.isTotal ? LGChartMath.formatAxisValue(s.end) : LGChartMath.formatSignedValue(s.delta)
            return unit.map { "\(v) \($0)" } ?? v
        }
        let wfMetricCaption: String? = wfStep.map { s in
            s.isTotal ? s.label : "\(s.label) · \(LGStrings.text("lg.chart.cumulative", defaultValue: "累计")) \(LGChartMath.formatAxisValue(s.end))"
        }

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGChartHeader(
                title: title,
                subtitle: subtitle,
                metricText: wfMetricText,
                metricCaption: wfMetricCaption,
                unit: unit,
                reservesMetricSlot: title != nil || subtitle != nil,
                showDataTable: showsDataTableToggle ? $showDataTable : nil
            )

            if showDataTable {
                LGChartDataTable(
                    columns: [
                        LGStrings.text("lg.chart.category", defaultValue: "类别"),
                        LGStrings.text("lg.chart.delta", defaultValue: "变动"),
                        LGStrings.text("lg.chart.cumulative", defaultValue: "累计"),
                    ],
                    rows: steps.map { step in
                        LGChartTableRow(
                            id: step.id,
                            cells: [
                                step.label,
                                step.isTotal ? LGChartMath.formatAxisValue(step.end) : LGChartMath.formatSignedValue(step.delta),
                                LGChartMath.formatAxisValue(step.end),
                            ]
                        )
                    }
                )
            } else if steps.isEmpty {
                LGChartEmptyView(height: plotHeight)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    if yAxisPosition == .leading {
                        LGChartYAxisLabels(scale: scale, position: .leading, height: plotHeight)
                    }

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            let size = geo.size
                            let slotW = size.width / CGFloat(max(1, steps.count))
                            let barW = min(38, max(10, slotW * 0.56))

                            ZStack(alignment: .topLeading) {
                                LGChartHorizontalGridlines(scale: scale, size: size)
                                LGChartHorizontalAnnotations(scale: scale, size: size, referenceLines: referenceLines, thresholdBands: [])

                                Canvas { ctx, canvasSize in
                                    func yFor(_ v: Double) -> CGFloat {
                                        canvasSize.height * (1 - CGFloat((v - scale.minValue) / span))
                                    }

                                    // Connector hairlines between consecutive step ends
                                    if showsConnectors && steps.count >= 2 {
                                        for i in 0..<(steps.count - 1) {
                                            let curr = steps[i]
                                            let y = yFor(curr.end)
                                            let x1 = (CGFloat(i) + 0.5) * slotW + barW * 0.5
                                            let x2 = (CGFloat(i + 1) + 0.5) * slotW - barW * 0.5
                                            if x2 > x1 {
                                                var connector = Path()
                                                connector.move(to: CGPoint(x: x1, y: y))
                                                connector.addLine(to: CGPoint(x: x2, y: y))
                                                ctx.stroke(
                                                    connector,
                                                    with: .color(theme.border.opacity(scheme == .dark ? 0.65 : 0.75)),
                                                    style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                                                )
                                            }
                                        }
                                    }

                                    for (idx, step) in steps.enumerated() {
                                        let isHovered = hoveredIndex == idx
                                        let yStart = yFor(step.start)
                                        let yEnd = yFor(step.end)
                                        let topY = min(yStart, yEnd)
                                        let barH = max(3, abs(yEnd - yStart))
                                        let cx = (CGFloat(idx) + 0.5) * slotW
                                        let rect = CGRect(x: cx - barW * 0.5, y: topY, width: barW, height: barH)
                                        let color = colorFor(step)
                                        LGChartCanvasDraw.fillGlassBar(
                                            rect: rect,
                                            cornerRadius: 6,
                                            color: color,
                                            orientation: .vertical,
                                            scheme: scheme,
                                            style: effectiveChartStyle,
                                            emphasized: isHovered,
                                            in: &ctx
                                        )

                                        let labelStr = step.isTotal
                                            ? LGChartMath.formatAxisValue(step.end)
                                            : LGChartMath.formatSignedValue(step.delta)
                                        let text = Text(labelStr)
                                            .font(.system(size: config.scaledFont(9.5), weight: isHovered ? .semibold : .medium).monospacedDigit())
                                            .foregroundStyle(isHovered ? color : .secondary)
                                        ctx.draw(text, at: CGPoint(x: cx, y: max(7, topY - 8)), anchor: .center)
                                    }
                                }

                                if let idx = hoveredIndex, idx < steps.count {
                                    let step = steps[idx]
                                    let cx = (CGFloat(idx) + 0.5) * slotW
                                    let suffix = unit.map { " \($0)" } ?? ""
                                    LGChartCallout(
                                        title: step.label,
                                        items: [
                                            LGChartCalloutItem(
                                                id: "delta",
                                                label: step.isTotal
                                                    ? LGStrings.text("lg.chart.total", defaultValue: "总计")
                                                    : LGStrings.text("lg.chart.delta", defaultValue: "变动"),
                                                value: (step.isTotal ? LGChartMath.formatAxisValue(step.end) : LGChartMath.formatSignedValue(step.delta)) + suffix,
                                                color: colorFor(step)
                                            ),
                                            LGChartCalloutItem(
                                                id: "cum",
                                                label: LGStrings.text("lg.chart.cumulative", defaultValue: "累计"),
                                                value: LGChartMath.formatAxisValue(step.end) + suffix
                                            ),
                                        ],
                                        anchorX: cx,
                                        anchorY: 40,
                                        plotSize: size
                                    )
                                }
                            }
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                                    let next = LGChartMath.nearestBandIndex(forX: loc.x, in: size.width, count: steps.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                case .ended:
                                    if hoveredIndex != nil { hoveredIndex = nil }
                                }
                            }
                            .lgChartScrubGesture(
                                onScrub: { location in
                                    let next = LGChartMath.nearestBandIndex(forX: location.x, in: size.width, count: steps.count)
                                    if hoveredIndex != next { hoveredIndex = next }
                                },
                                onEnd: { if hoveredIndex != nil { hoveredIndex = nil } }
                            )
                        }
                        .frame(height: plotHeight)
                        .lgChartKeyboardNavigation(itemCount: steps.count, activeIndex: $hoveredIndex)

                        LGChartXAxisLabels(labels: steps.map(\.label), slotCount: steps.count, highlightedIndex: hoveredIndex, bandCentered: true)
                    }

                    if yAxisPosition == .trailing {
                        LGChartYAxisLabels(scale: scale, position: .trailing, height: plotHeight)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            (title.map { "\($0), " } ?? "") + LGStrings.text("lg.chart.a11y.waterfallChart", defaultValue: "瀑布图")
        )
    }
}
