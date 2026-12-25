import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

private struct KitEmployeeRow: Identifiable, Sendable {
    let id: String
    let name: String
    let team: String
    let region: String
    let latencyMs: Int
    let completion: Double
    let notes: String
}

// MARK: - 1. 布局原语与响应式三栏应用壳（嵌入「总览与快速上手」）

public struct GalleryLayoutShellDemo: View {
    @State private var shellSidebarOpen = true
    @State private var shellInspectorOpen = true

    public init() {}

    public var body: some View {
        GalleryDemoCard(
            title: "响应式三栏应用壳",
            api: "LGAppShell · LGSimpleGrid",
            subtitle: "导航栏、内容画布与检查器自动响应断点折叠，适用于工作台与后台应用。"
        ) {
            HStack(spacing: LG.Space.xs) {
                LGToggleButton(isOn: $shellSidebarOpen, title: "左侧栏", systemImage: "sidebar.leading", controlSize: .small)
                LGToggleButton(isOn: $shellInspectorOpen, title: "右侧检查器", systemImage: "sidebar.trailing", controlSize: .small)
            }
        } content: {
            LGAppShell(
                isSidebarPresented: $shellSidebarOpen,
                isInspectorPresented: $shellInspectorOpen,
                sidebarWidth: 180,
                inspectorWidth: 200,
                compactBreakpoint: 620,
                embedded: true
            ) {
                LGStack(spacing: .xs) {
                    Text("工作区导航")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Label("总览", systemImage: "square.grid.2x2")
                    Label("数据报告", systemImage: "doc.text")
                    Label("偏好设置", systemImage: "gearshape")
                }
                .font(LG.Font.callout)
                .padding(LG.Space.md)
            } content: {
                LGCenter {
                    LGStack(spacing: .xs, alignment: .center) {
                        LGText("平静内容画布区", style: .callout)
                        LGText("宽度低于断点时，侧栏与检查器会自动折叠为抽屉。", style: .caption, tone: .secondary)
                    }
                    .padding(LG.Space.md)
                }
            } inspector: {
                LGStack(spacing: .xs) {
                    LGText("属性检查器", style: .callout)
                    LGText("用于展示当前选中项的上下文属性与元信息。", style: .caption, tone: .secondary)
                }
                .padding(LG.Space.md)
            }
            .frame(height: 205)
            .clipShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
            .lgPanelGlass(radius: LG.Radius.md)
        }
    }
}

// MARK: - 2. 进阶选择、双月区间与分段时钟控件（供「表单组件」复用）

public struct GalleryKitFormsDemo: View {
    @State private var viewMode: String = "board"
    @State private var textFormats: Set<String> = ["bold"]
    @State private var alignmentChoice: String = "leading"
    @State private var pinnedToggle: Bool = true
    @State private var selectedTags: [String] = ["swift", "macos", "design"]
    @State private var dateRange: LGDateRange? = LGDateRangePreset.last7Days.resolve()
    @State private var meetingTime = LGTimeValue(hour: 14, minute: 30, second: 0)
    @State private var uses24HourTime = true

    @Environment(\.lgThemeTokens) private var theme

    private var multiOptions: [LGMultiSelectOption<String>] {
        [
            .init(value: "swift", label: "严格并发引擎", subtitle: "原生零依赖架构", systemImage: "swift", tint: theme.accent),
            .init(value: "macos", label: "桌面端适配", subtitle: "原生窗口与悬停交互", systemImage: "laptopcomputer", tint: theme.accentSecondary),
            .init(value: "ios", label: "移动端适配", subtitle: "自适应触控手势", systemImage: "iphone", tint: theme.chartTertiary),
            .init(value: "design", label: "语义设计令牌", subtitle: "16 套矿彩、撞色与淡雅色系", systemImage: "paintpalette", tint: theme.chartQuaternary),
            .init(value: "a11y", label: "全链路无障碍", subtitle: "旁白与减弱动效降级", systemImage: "accessibility", tint: theme.success),
            .init(value: "legacy", label: "已归档接口", subtitle: "当前不可选", systemImage: "archivebox", isDisabled: true),
        ]
    }

    public init() {}

    public var body: some View {
        GalleryDemoCard(
            title: "分段切换、多选下拉、双月区间与时钟",
            api: "LGSegmentedControl · LGMultiSelect · LGDateRangePicker · LGTimeInput",
            subtitle: "适合视图切换、标签筛选、报表周期选择以及精确时间录入。"
        ) {
            LGSimpleGrid(minItemWidth: 280, spacing: .md) {
                VStack(alignment: .leading, spacing: LG.Space.sm) {
                    LGText("泛型分段控件与切换按钮组", style: .callout)
                    LGSegmentedControl(
                        options: [
                            .init(value: "board", label: "看板", systemImage: "rectangle.split.3x1"),
                            .init(value: "list", label: "列表", systemImage: "list.bullet"),
                            .init(value: "timeline", label: "已锁定", systemImage: "lock", isDisabled: true),
                        ],
                        selection: $viewMode,
                        shape: .pill
                    )
                    LGGroup(spacing: .sm, wrap: true) {
                        LGToggleButton(isOn: $pinnedToggle, title: "置顶", systemImage: "pin.fill", isPill: true)
                        LGToggleGroup(
                            options: [
                                .init(value: "leading", systemImage: "text.alignleft", accessibilityLabel: "左对齐"),
                                .init(value: "center", systemImage: "text.aligncenter", accessibilityLabel: "居中对齐"),
                                .init(value: "trailing", systemImage: "text.alignright", accessibilityLabel: "右对齐"),
                            ],
                            selection: $alignmentChoice,
                            layoutStyle: .attached
                        )
                        LGToggleGroup(
                            options: [
                                .init(value: "bold", title: "粗", accessibilityLabel: "加粗"),
                                .init(value: "italic", title: "斜", accessibilityLabel: "斜体"),
                                .init(value: "underline", title: "线", accessibilityLabel: "下划线"),
                            ],
                            selection: $textFormats,
                            layoutStyle: .separated
                        )
                    }
                }
                .padding(LG.Space.md)
                .lgSubtleFill(radius: LG.Radius.md)

                VStack(alignment: .leading, spacing: LG.Space.sm) {
                    LGText("搜索多选、双月日期区间与分段时钟", style: .callout)
                    LGMultiSelect(
                        options: multiOptions,
                        selection: $selectedTags,
                        maxDisplayedTags: 2
                    )
                    LGDateRangePicker(range: $dateRange)
                    HStack(spacing: LG.Space.sm) {
                        LGTimeInput(value: $meetingTime, showsSeconds: true, uses24Hour: uses24HourTime)
                        LGToggleButton(isOn: $uses24HourTime, title: uses24HourTime ? "24 小时制" : "12 小时制", controlSize: .small)
                    }
                }
                .padding(LG.Space.md)
                .lgSubtleFill(radius: LG.Radius.md)
            }
        }
    }
}

// MARK: - 3. 滚动指标、仪表盘、活动圆环、头像堆叠与高密度数据网格（嵌入「数据与图表」）

public struct GalleryKitDataDemo: View {
    @State private var revenueValue: Double = 128_450.50
    @State private var revenueSparkline: [Double] = [94, 102, 108, 114, 121, 128]
    @State private var gaugeLoad: Double = 68
    @State private var moveRing: Double = 1.32
    @State private var focusRing: Double = 0.84
    @State private var standRing: Double = 0.62
    @State private var unreadCount: Int = 128

    @State private var gridDensity: LGGridDensity = .regular
    @State private var gridStriped = true
    @State private var gridSelection: Set<String> = ["e2"]
    @State private var gridSort = LGGridSortState(columnID: "latency", direction: .ascending)

    @Environment(\.lgThemeTokens) private var theme

    private var teamMembers: [LGAvatarGroupMember] {
        [
            .init(id: "1", name: "林语微", role: "设计系统负责人", statusColor: theme.success),
            .init(id: "2", name: "陈泽远", role: "界面引擎架构", statusColor: theme.success),
            .init(id: "3", name: "周清岚", role: "无障碍与动效", statusColor: theme.warning),
            .init(id: "4", name: "沈知行", role: "数据可视化"),
            .init(id: "5", name: "许明朗", role: "质量验收负责人", statusColor: theme.success),
            .init(id: "6", name: "苏云舒", role: "发布工程"),
        ]
    }

    private let gridRows: [KitEmployeeRow] = [
        .init(id: "e1", name: "极光渲染节点", team: "图形引擎", region: "华西", latencyMs: 18, completion: 0.96, notes: "已在降低透明度与增大对比度模式下通过全量渲染校验。"),
        .init(id: "e2", name: "增量同步服务", team: "数据存储", region: "华东", latencyMs: 42, completion: 0.88, notes: "每 30 秒批量落盘一次增量快照，支持断点续传。"),
        .init(id: "e3", name: "脉动遥测中心", team: "指标监控", region: "华南", latencyMs: 27, completion: 0.74, notes: "采用有界环形缓冲区实时汇总各端性能采样。"),
        .init(id: "e4", name: "信标检索引擎", team: "全文索引", region: "华北", latencyMs: 63, completion: 0.91, notes: "支持增量分词、模糊高亮匹配与毫秒级清空。"),
        .init(id: "e5", name: "棱镜令牌服务", team: "设计系统", region: "华中", latencyMs: 14, completion: 1.00, notes: "浅色、深色与高对比度色盘均通过对比度自动校验。"),
    ]

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            GalleryDemoCard(
                title: "滚动指标、仪表盘、活动圆环与头像堆叠",
                api: "LGStatisticCard · LGGauge · LGActivityRings · LGAvatarGroup",
                subtitle: "点击「随机刷新数值」体验等宽数字滚动、角渐变仪表弹性扫动与超额圆环动画。"
            ) {
                LGPillButton("随机刷新数值", systemImage: "arrow.triangle.2.circlepath", tone: .accent) {
                    revenueValue = max(48_000, revenueValue + Double.random(in: -3500...7800))
                    revenueSparkline = Array(revenueSparkline.dropFirst()) + [revenueValue / 1000]
                    gaugeLoad = Double.random(in: 14...96)
                    moveRing = Double.random(in: 0.45...1.65)
                    focusRing = Double.random(in: 0.30...1.25)
                    standRing = Double.random(in: 0.25...1.05)
                    unreadCount = unreadCount > 99 ? 8 : 128
                }
            } content: {
                LGSimpleGrid(minItemWidth: 320, spacing: .md) {
                    LGStatisticCard(
                        label: "月度经常性收入",
                        value: revenueValue,
                        precision: 2,
                        prefix: "¥",
                        trend: .up(12.8),
                        caption: "默认启用光学玻璃与迷你趋势尾点",
                        systemImage: "chart.line.uptrend.xyaxis",
                        sparkline: revenueSparkline
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

                    VStack(spacing: LG.Space.sm) {
                        HStack(spacing: LG.Space.md) {
                            LGGauge(
                                value: gaugeLoad,
                                in: 0...100,
                                size: 118,
                                lineWidth: 11,
                                label: "处理器负载",
                                valueText: "\(Int(gaugeLoad))%",
                                stops: [
                                    .init(fraction: 0.0, color: theme.success),
                                    .init(fraction: 0.65, color: theme.warning),
                                    .init(fraction: 1.0, color: theme.danger),
                                ],
                                showsTicks: true,
                                indicatorStyle: .both
                            )
                            LGGauge(
                                value: gaugeLoad / 100,
                                startAngle: .degrees(180),
                                endAngle: .degrees(360),
                                size: 112,
                                lineWidth: 10,
                                label: "健康度",
                                indicatorStyle: .endCap
                            )
                        }
                    }
                    .padding(LG.Space.md)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .lgCard(radius: LG.Radius.md)

                    VStack(alignment: .leading, spacing: LG.Space.sm) {
                        LGActivityRings(
                            rings: [
                                .init(label: "活动", progress: moveRing, startColor: theme.accent, endColor: theme.highlight, systemImage: "flame.fill"),
                                .init(label: "专注", progress: focusRing, startColor: theme.accentSecondary, endColor: theme.chartTertiary, systemImage: "bolt.fill"),
                                .init(label: "站立", progress: standRing, startColor: theme.chartQuaternary, endColor: theme.success, systemImage: "figure.stand"),
                            ],
                            size: 98,
                            showsLegend: true
                        )
                    }
                    .padding(LG.Space.md)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .lgCard(radius: LG.Radius.md)

                    VStack(alignment: .leading, spacing: LG.Space.md) {
                        LGText("协作成员与脉冲角标", style: .callout)
                        LGAvatarGroup(members: teamMembers, maxVisible: 4, size: 34)
                        LGGroup(spacing: .lg) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 18))
                                .frame(width: 34, height: 34)
                                .lgPanelGlass(radius: 10)
                                .lgBadge(count: unreadCount, maxCount: 99, pulse: true)

                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 16))
                                .frame(width: 34, height: 34)
                                .lgPanelGlass(radius: 10)
                                .lgBadge(dot: true, pulse: true, tint: theme.success, offset: CGSize(width: 2, height: -2))
                        }
                    }
                    .padding(LG.Space.md)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .lgCard(radius: LG.Radius.md)
                }
            }

            GalleryDemoCard(
                title: "通用操作卡与任务进度卡",
                api: "LGActionCard · LGTaskProgressCard · LGStatPill",
                subtitle: "适用于插件目录、资源构建队列与实时同步任务状态展示。"
            ) {
                LGSimpleGrid(minItemWidth: 260, spacing: .md) {
                    LGActionCard(
                        title: "色彩令牌同步器",
                        subtitle: "v1.2.0",
                        tagText: "工具",
                        statusText: "已就绪",
                        statusTint: theme.success,
                        systemImage: "paintpalette",
                        accessibilityHint: "查看模块详情"
                    ) {}
                    LGTaskProgressCard(
                        title: "资源构建",
                        isActive: true,
                        statusText: "运行中",
                        current: 18,
                        total: 24,
                        activeItemName: "liquid-glass.css",
                        detail: "正在校验浅/深色对比度"
                    ) {
                        HStack(spacing: LG.Space.sm) {
                            LGStatPill(count: 16, label: "成功", color: theme.success)
                            LGStatPill(count: 2, label: "警告", color: theme.warning)
                            LGStatPill(count: 0, label: "失败", color: theme.danger)
                        }
                    }
                }
            }

            dataGridView
        }
    }

    private var dataGridView: some View {
        let columns: [LGDataGridColumn<KitEmployeeRow>] = [
            LGDataGridColumn(
                id: "name",
                title: "服务名称",
                width: 150,
                isSortable: true,
                comparator: { $0.name.localizedCompare($1.name) }
            ) { row in
                Text(row.name).font(LG.Font.callout)
            },
            LGDataGridColumn(
                id: "team",
                title: "所属团队",
                width: 110,
                isSortable: true,
                comparator: { $0.team.localizedCompare($1.team) }
            ) { row in
                Text(row.team).font(LG.Font.caption).foregroundStyle(.secondary)
            },
            LGDataGridColumn(id: "region", title: "大区", width: 92) { row in
                LGStatusChip(text: row.region, tint: theme.accent, compact: true)
            },
            LGDataGridColumn(
                id: "latency",
                title: "95 分位延迟",
                width: 115,
                alignment: .trailing,
                isSortable: true,
                comparator: { $0.latencyMs < $1.latencyMs ? .orderedAscending : ($0.latencyMs > $1.latencyMs ? .orderedDescending : .orderedSame) }
            ) { row in
                Text("\(row.latencyMs) 毫秒").font(LG.Font.caption.monospacedDigit())
            },
            LGDataGridColumn(id: "completion", title: "达标率", width: 90, alignment: .trailing) { row in
                Text("\(Int((row.completion * 100).rounded()))%").font(LG.Font.caption.monospacedDigit())
            },
        ]

        return GalleryDemoCard(
            title: "高密度虚拟化数据网格",
            api: "LGDataGrid",
            subtitle: "支持三态排序、行展开详情、三种密度与 Shift 区间连选。"
        ) {
            HStack(spacing: LG.Space.xs) {
                LGSegmentedControl(
                    options: [
                        .init(value: LGGridDensity.compact, label: "紧凑"),
                        .init(value: LGGridDensity.regular, label: "标准"),
                        .init(value: LGGridDensity.comfortable, label: "宽松"),
                    ],
                    selection: $gridDensity,
                    controlSize: .small
                )
                LGToggleButton(isOn: $gridStriped, title: "斑马纹", controlSize: .small)
            }
        } content: {
            LGDataGrid(
                rows: gridRows,
                columns: columns,
                density: gridDensity,
                striped: gridStriped,
                selectionMode: .multiple,
                selection: $gridSelection,
                sortState: $gridSort,
                maxHeight: 280
            ) { row in
                HStack(spacing: LG.Space.sm) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text(row.notes)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                }
            } footer: {
                HStack {
                    Text("共 \(gridRows.count) 项服务")
                    Spacer()
                    Text("已选中：\(gridSelection.count) 项（支持按住 Shift 区间连选）")
                }
            }
        }
    }
}

// MARK: - 4. 分级空状态与 300 毫秒防闪骨架组（嵌入「反馈与弹层」）

public struct GalleryKitFeedbackDemo: View {
    @State private var isSkeletonLoading = false
    @State private var skeletonStatus = "就绪 · 点击上方按钮对比 150 毫秒与 900 毫秒加载表现"

    public init() {}

    public var body: some View {
        GalleryDemoCard(
            title: "分级空状态与 300 毫秒防闪骨架组",
            api: "LGEmptyPlaceholder · LGSkeletonGroup",
            subtitle: "短时请求跳过骨架避免界面闪烁，慢速请求平滑呈现占位骨架。"
        ) {
            HStack(spacing: LG.Space.xs) {
                LGPillButton("150ms 快载", tone: .positive) {
                    skeletonStatus = "快速加载已完成（未超过 300 毫秒阈值，无闪烁）"
                    isSkeletonLoading = true
                    Task {
                        try? await Task.sleep(for: .milliseconds(150))
                        isSkeletonLoading = false
                    }
                }
                LGPillButton("900ms 慢载", tone: .accent) {
                    skeletonStatus = "慢速加载已完成"
                    isSkeletonLoading = true
                    Task {
                        try? await Task.sleep(for: .milliseconds(900))
                        isSkeletonLoading = false
                    }
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSimpleGrid(minItemWidth: 210, spacing: .md) {
                    LGEmptyPlaceholder(size: .small, systemImage: "tray", title: "小型行内空态", subtitle: "适合紧凑卡片区域。")
                        .lgSubtleFill(radius: LG.Radius.md)
                    LGEmptyPlaceholder(size: .medium, systemImage: "magnifyingglass", title: "中型面板空态", subtitle: "试试放宽筛选条件。") {
                        LGPillButton("重置筛选", tone: .accent) {}
                    }
                    .lgSubtleFill(radius: LG.Radius.md)
                    LGEmptyPlaceholder(size: .large, systemImage: "sparkles", title: "大型页面空态", subtitle: "从创建第一条项目开始。")
                        .lgSubtleFill(radius: LG.Radius.md)
                }

                LGSkeletonGroup(isLoading: isSkeletonLoading, showAfter: .milliseconds(300)) {
                    VStack(alignment: .leading, spacing: 4) {
                        LGText("已加载内容面板", style: .callout)
                        LGText(skeletonStatus, style: .caption, tone: .secondary)
                    }
                }
                .padding(LG.Space.md)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lgSubtleFill(radius: LG.Radius.md)
            }
        }
    }
}
