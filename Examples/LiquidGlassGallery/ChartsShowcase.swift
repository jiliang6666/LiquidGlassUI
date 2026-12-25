import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

/// Liquid Glass 12-chart showcase embedded inside the 「数据与图表」 section.
/// Curve style, Y-axis position, and visual finish are driven from 「外观与定制」.
public struct GalleryChartsShowcase: View {
    private enum ChartCategory: String, CaseIterable {
        case trend = "trend"
        case comparison = "comparison"
        case distribution = "distribution"
        case all = "all"

        var title: String {
            switch self {
            case .trend: "趋势与序列"
            case .comparison: "对比与构成"
            case .distribution: "分布与统计"
            case .all: "全部 12 类"
            }
        }
    }

    public var curveStyle: LGChartCurveStyle
    public var axisPosition: LGChartAxisPosition

    @State private var category: ChartCategory = .trend
    @State private var syncGroup = LGChartSyncGroup()
    @State private var barLayout: LGBarChart.Layout = .stacked
    @State private var barOrientation: LGChartOrientation = .vertical
    @State private var areaStacked = true
    @State private var donutAsPie = false
    @State private var rangeOrientation: LGChartOrientation = .horizontal
    @State private var heatRoleKey: String = "accent"
    @State private var boxOrientation: LGChartOrientation = .vertical

    private var heatTint: Color {
        switch heatRoleKey {
        case "secondary": theme.accentSecondary
        case "chart3": theme.chartTertiary
        case "chart4": theme.chartQuaternary
        default: theme.accent
        }
    }

    @Environment(\.lgThemeTokens) private var theme

    public init(
        curveStyle: LGChartCurveStyle = .monotone,
        axisPosition: LGChartAxisPosition = .trailing
    ) {
        self.curveStyle = curveStyle
        self.axisPosition = axisPosition
    }

    private let days = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    private let months = ["1月", "2月", "3月", "4月", "5月", "6月", "7月", "8月"]

    private let latencySamples: [Double] = [
        18, 22, 24, 25, 27, 28, 29, 30, 31, 32, 32, 33, 34, 35, 36, 37,
        38, 39, 41, 42, 43, 44, 46, 48, 51, 54, 58, 63, 71, 82, 95, 112,
    ]

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            HStack(alignment: .center, spacing: LG.Space.md) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: LG.Space.sm) {
                        LGSectionHeader(title: "12 类液态玻璃数据图表", systemImage: "chart.xyaxis.line")
                        GalleryAPIBadge("LGChartKit · 12 Charts")
                    }
                    LGText("默认展示「趋势与序列」保持首屏清爽，可按场景切换查看全部 12 类图表；悬停自动联动游标与数值表。", style: .caption, tone: .secondary)
                }
                Spacer(minLength: LG.Space.sm)
                LGSegmentedTabs(
                    items: ChartCategory.allCases.map { .init(id: $0.rawValue, title: $0.title) },
                    selectedID: category.rawValue,
                    sizing: .intrinsic(horizontalPadding: 10),
                    height: 26,
                    usesOuterGlassShell: false
                ) { id in
                    if let next = ChartCategory(rawValue: id) {
                        withAnimation(LGMotion.easeOut(0.18)) { category = next }
                    }
                }
            }

            if category == .all || category == .trend {
                trendChartsGroup
            }

            if category == .all || category == .comparison {
                comparisonChartsGroup
            }

            if category == .all || category == .distribution {
                distributionChartsGroup
            }
        }
    }

    // MARK: - 趋势与同步（折线 / 面积 / 迷你图 / 组合）

    private var trendChartsGroup: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            HStack(alignment: .top, spacing: LG.Space.md) {
                LGLineChart(
                    labels: months,
                    series: [
                        LGLineSeries(name: "活跃用户", values: [1240, 1480, 1620, 1590, 1890, 2140, 2380, 2510], showsArea: true),
                        LGLineSeries(name: "回访用户", values: [860, 980, 1120, 1190, 1340, 1520, 1710, 1840], showsArea: false),
                    ],
                    height: 200,
                    includeZero: false,
                    curve: curveStyle,
                    yAxisPosition: axisPosition,
                    referenceLines: [
                        LGChartReferenceLine(value: 2000, label: "目标 2k", color: theme.success),
                    ],
                    thresholdBands: [
                        LGChartThresholdBand(lower: 1500, upper: 2000, label: "健康区间", color: theme.accent),
                    ],
                    title: "折线图 · 活跃趋势",
                    subtitle: "与右侧面积图联动游标，支持单调样条与数据表切换",
                    unit: "人",
                    showsDataTableToggle: true,
                    syncID: "sync-line"
                )
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)

                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGAreaChart(
                        labels: months,
                        series: [
                            LGAreaSeries(name: "桌面端", values: [420, 490, 560, 610, 680, 740, 810, 890]),
                            LGAreaSeries(name: "手机端", values: [510, 580, 640, 690, 790, 880, 960, 1040]),
                            LGAreaSeries(name: "平板端", values: [180, 210, 230, 240, 260, 290, 310, 340]),
                        ],
                        stacked: areaStacked,
                        curve: curveStyle,
                        height: 200,
                        yAxisPosition: axisPosition,
                        title: "面积图 · 多端流量分布",
                        subtitle: "多端流量堆叠与半透明渐变叠层",
                        unit: "次/秒",
                        showsDataTableToggle: true,
                        syncID: "sync-area"
                    )
                    HStack(spacing: 6) {
                        Spacer()
                        LGText("堆叠模式", style: .caption, tone: .secondary)
                        LGSwitch(isOn: $areaStacked)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }
            .lgChartSync(syncGroup)

            HStack(spacing: LG.Space.md) {
                sparklineCard(
                    title: "实时吞吐 · 面积",
                    value: "72 次/秒",
                    delta: "+18%",
                    values: [24, 31, 28, 42, 39, 55, 51, 64, 61, 72],
                    tint: theme.accent,
                    variant: .area,
                    baseline: 45,
                    minMax: true
                )
                sparklineCard(
                    title: "成功率 · 折线",
                    value: "94.0%",
                    delta: "+6%",
                    values: [68, 72, 65, 79, 83, 74, 88, 91, 86, 94],
                    tint: theme.success,
                    variant: .line,
                    baseline: 80,
                    minMax: false
                )
                sparklineCard(
                    title: "日构建数 · 柱状",
                    value: "60 次",
                    delta: "+12%",
                    values: [14, 22, 18, 35, 29, 44, 38, 52, 47, 60],
                    tint: theme.warning,
                    variant: .bar,
                    baseline: nil,
                    minMax: false
                )
            }

            LGComposedChart(
                labels: days,
                series: [
                    LGComposedSeries(name: "订单量", values: [140, 185, 165, 210, 260, 290, 240], mark: .bar, axis: .primary, unit: "单"),
                    LGComposedSeries(name: "转化率", values: [2.8, 3.1, 3.0, 3.5, 4.1, 4.4, 3.9], mark: .line, axis: .secondary, unit: "%"),
                    LGComposedSeries(name: "峰值采样", values: [155, 198, 172, 225, 278, 305, 250], mark: .scatter, axis: .primary),
                ],
                curve: curveStyle,
                height: 205,
                referenceLines: [LGChartReferenceLine(value: 220, label: "日目标", color: theme.success)],
                title: "组合图 · 订单量与转化率",
                subtitle: "柱状 + 折线 + 散点双 Y 轴协同对比",
                primaryUnit: "单",
                secondaryUnit: "%"
            )
            .padding(LG.Space.md)
            .lgCard(radius: LG.Radius.md)
        }
    }

    private func sparklineCard(
        title: String,
        value: String,
        delta: String,
        values: [Double],
        tint: Color,
        variant: LGSparkline.Variant,
        baseline: Double?,
        minMax: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                LGText(title, style: .caption, tone: .secondary)
                Spacer()
                LGStatusChip(text: delta, tint: tint, compact: true)
            }
            LGText(value, style: .metric, tone: .primary)
            LGSparkline(
                values: values,
                tint: tint,
                variant: variant,
                curve: curveStyle,
                showsMinMaxMarkers: minMax,
                highlightsLast: true,
                baseline: baseline,
                interactive: true
            )
            .frame(height: 38)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(LG.Space.md)
        .lgCard(radius: LG.Radius.md)
    }

    // MARK: - 对比与构成（柱状 / 环饼 / 区间 / 瀑布）

    private var comparisonChartsGroup: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            HStack(alignment: .top, spacing: LG.Space.md) {
                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGBarChart(
                        labels: ["一季度", "二季度", "三季度", "四季度"],
                        series: [
                            LGBarSeries(name: "云端", values: [42, 58, 65, 79]),
                            LGBarSeries(name: "桌面", values: [31, 36, 39, 44]),
                            LGBarSeries(name: "移动", values: [19, 25, 32, 41]),
                        ],
                        orientation: barOrientation,
                        layout: barLayout,
                        height: 200,
                        yAxisPosition: axisPosition,
                        referenceLines: [LGChartReferenceLine(value: 140, label: "季度线", color: theme.warning)],
                        title: "柱状图 · 分端营收",
                        subtitle: "支持分组 / 堆叠与纵向 / 横向切换",
                        unit: "万元",
                        showsDataTableToggle: true
                    )
                    HStack(spacing: LG.Space.sm) {
                        Spacer()
                        LGSegmentedTabs(
                            items: [
                                .init(id: LGBarChart.Layout.stacked.rawValue, title: "堆叠"),
                                .init(id: LGBarChart.Layout.grouped.rawValue, title: "分组"),
                            ],
                            selectedID: barLayout.rawValue,
                            sizing: .intrinsic(horizontalPadding: 8),
                            height: 24,
                            usesOuterGlassShell: false
                        ) { id in
                            if let next = LGBarChart.Layout(rawValue: id) { barLayout = next }
                        }
                        LGSegmentedTabs(
                            items: [
                                .init(id: LGChartOrientation.vertical.rawValue, title: "纵向"),
                                .init(id: LGChartOrientation.horizontal.rawValue, title: "横向"),
                            ],
                            selectedID: barOrientation.rawValue,
                            sizing: .intrinsic(horizontalPadding: 8),
                            height: 24,
                            usesOuterGlassShell: false
                        ) { id in
                            if let next = LGChartOrientation(rawValue: id) { barOrientation = next }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)

                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGDonutChart(
                        segments: [
                            LGChartDataPoint(label: "存储", value: 42),
                            LGChartDataPoint(label: "计算", value: 29),
                            LGChartDataPoint(label: "网络", value: 18),
                            LGChartDataPoint(label: "分析", value: 11),
                        ],
                        size: 152,
                        innerRadiusRatio: donutAsPie ? 0 : 0.64,
                        centerTitle: "总容量",
                        centerValue: "100 TB",
                        title: "环图 / 饼图 · 资源占比",
                        subtitle: "悬停扇区或点击图例即时重算占比",
                        showsDataTableToggle: true
                    )
                    HStack(spacing: 6) {
                        Spacer()
                        LGText("实心饼图", style: .caption, tone: .secondary)
                        LGSwitch(isOn: $donutAsPie)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }

            HStack(alignment: .top, spacing: LG.Space.md) {
                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGRangeBarChart(
                        items: [
                            LGRangeBarItem(label: "需求探索", start: 1, end: 3.5, midpoint: 2.2, group: "设计"),
                            LGRangeBarItem(label: "令牌系统", start: 2.5, end: 5.5, midpoint: 4.0, group: "设计"),
                            LGRangeBarItem(label: "核心引擎", start: 4, end: 8.5, midpoint: 6.5, group: "研发"),
                            LGRangeBarItem(label: "图表套件", start: 6, end: 10.5, midpoint: 8.2, group: "研发"),
                            LGRangeBarItem(label: "联调验收", start: 9.5, end: 12, midpoint: 10.8, group: "发布"),
                        ],
                        orientation: rangeOrientation,
                        height: 200,
                        yAxisPosition: axisPosition,
                        fixedDomain: 0...12,
                        referenceLines: [LGChartReferenceLine(value: 7, label: "第 7 周", color: theme.accent)],
                        title: "区间条形图 · 里程碑排期",
                        subtitle: "浮点起止区间与中点标记",
                        unit: "周"
                    )
                    HStack {
                        Spacer()
                        LGSegmentedTabs(
                            items: [
                                .init(id: LGChartOrientation.horizontal.rawValue, title: "横向"),
                                .init(id: LGChartOrientation.vertical.rawValue, title: "纵向"),
                            ],
                            selectedID: rangeOrientation.rawValue,
                            sizing: .intrinsic(horizontalPadding: 8),
                            height: 24,
                            usesOuterGlassShell: false
                        ) { id in
                            if let next = LGChartOrientation(rawValue: id) { rangeOrientation = next }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)

                LGWaterfallChart(
                    items: [
                        LGWaterfallItem(label: "三季期初", value: 420, isTotal: true),
                        LGWaterfallItem(label: "新增客户", value: 135),
                        LGWaterfallItem(label: "增购扩充", value: 72),
                        LGWaterfallItem(label: "缩减", value: -28),
                        LGWaterfallItem(label: "流失", value: -44),
                        LGWaterfallItem(label: "汇率", value: 15),
                    ],
                    appendTotal: true,
                    totalLabel: "四季期末",
                    showsConnectors: true,
                    height: 200,
                    yAxisPosition: axisPosition,
                    referenceLines: [LGChartReferenceLine(value: 550, label: "目标 550", color: theme.accent)],
                    title: "瀑布图 · 季度收入变化",
                    subtitle: "正负变动与累计连接虚线",
                    unit: "万元"
                )
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }
        }
    }

    // MARK: - 分布与矩阵（散点气泡 / 热力 / 直方 / 箱线）

    private var distributionChartsGroup: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            HStack(alignment: .top, spacing: LG.Space.md) {
                LGScatterChart(
                    series: [
                        LGScatterSeries(name: "集群 A", points: [
                            .init(x: 12, y: 34, size: 18, label: "节点 A1"),
                            .init(x: 24, y: 48, size: 32, label: "节点 A2"),
                            .init(x: 36, y: 61, size: 46, label: "节点 A3"),
                            .init(x: 48, y: 74, size: 55, label: "节点 A4"),
                        ]),
                        LGScatterSeries(name: "集群 B", points: [
                            .init(x: 18, y: 28, size: 22, label: "节点 B1"),
                            .init(x: 31, y: 52, size: 38, label: "节点 B2"),
                            .init(x: 44, y: 66, size: 62, label: "节点 B3"),
                            .init(x: 58, y: 82, size: 70, label: "节点 B4"),
                        ]),
                    ],
                    height: 205,
                    yAxisPosition: axisPosition,
                    showsTrendLine: true,
                    xReferenceLines: [LGChartReferenceLine(value: 35, label: "中位延迟", color: theme.border)],
                    yReferenceLines: [LGChartReferenceLine(value: 55, label: "基准吞吐", color: theme.border)],
                    xLabel: "延迟 (毫秒)",
                    yLabel: "吞吐 (千次/秒)",
                    title: "散点气泡图 · 吞吐相关性",
                    subtitle: "液态水滴气泡与最小二乘回归趋势线"
                )
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)

                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGHeatMap(
                        rowLabels: ["周一", "周二", "周三", "周四", "周五"],
                        columnLabels: ["00时", "04时", "08时", "12时", "16时", "20时"],
                        values: [
                            [14, 9, 46, 78, 84, 52],
                            [18, 12, 54, 88, 92, 60],
                            [16, 11, 51, 82, 86, 58],
                            [20, 14, 59, 91, 95, 64],
                            [15, 10, 48, 76, 72, 42],
                        ],
                        baseTint: heatTint,
                        fixedDomain: 0...100,
                        showsCellValues: true,
                        height: 205,
                        title: "热力矩阵 · 负载热区",
                        subtitle: "随当前组合色系联动明度阶梯玻璃瓦片",
                        unit: "%"
                    )
                    HStack {
                        Spacer()
                        LGSegmentedTabs(
                            items: [
                                .init(id: "accent", title: "主强调"),
                                .init(id: "secondary", title: "次强调"),
                                .init(id: "chart3", title: "图表三色"),
                                .init(id: "chart4", title: "图表四色"),
                            ],
                            selectedID: heatRoleKey,
                            sizing: .intrinsic(horizontalPadding: 7),
                            height: 24,
                            usesOuterGlassShell: false
                        ) { id in
                            heatRoleKey = id
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }

            HStack(alignment: .top, spacing: LG.Space.md) {
                LGHistogram(
                    values: latencySamples,
                    showsDensityCurve: true,
                    showsMeanAndMedian: true,
                    height: 205,
                    yAxisPosition: axisPosition,
                    referenceLines: [LGChartReferenceLine(value: 80, label: "红线 80 毫秒", color: theme.danger)],
                    title: "直方图 · 延迟频数分布",
                    subtitle: "自动分箱、核密度曲线与均值/中位线",
                    xUnit: "毫秒"
                )
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)

                VStack(alignment: .leading, spacing: LG.Space.xs) {
                    LGBoxPlot(
                        categories: [
                            LGBoxPlotCategory(label: "华东", values: [18, 22, 24, 26, 28, 30, 32, 35, 38, 62]),
                            LGBoxPlotCategory(label: "华北", values: [24, 28, 30, 33, 36, 39, 42, 46, 51, 78]),
                            LGBoxPlotCategory(label: "华南", values: [30, 34, 38, 41, 44, 48, 52, 55, 59, 92]),
                        ],
                        orientation: boxOrientation,
                        height: 205,
                        yAxisPosition: axisPosition,
                        referenceLines: [LGChartReferenceLine(value: 60, label: "95 分位阈值", color: theme.warning)],
                        title: "箱线图 · 区域延迟分布",
                        subtitle: "四分位玻璃箱体、须线、均值菱形与离群点",
                        unit: "毫秒"
                    )
                    HStack {
                        Spacer()
                        LGSegmentedTabs(
                            items: [
                                .init(id: LGChartOrientation.vertical.rawValue, title: "纵向"),
                                .init(id: LGChartOrientation.horizontal.rawValue, title: "横向"),
                            ],
                            selectedID: boxOrientation.rawValue,
                            sizing: .intrinsic(horizontalPadding: 8),
                            height: 24,
                            usesOuterGlassShell: false
                        ) { id in
                            if let next = LGChartOrientation(rawValue: id) { boxOrientation = next }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }
        }
    }
}
