import LiquidGlassCore
import LiquidGlassSettings
import LiquidGlassUI
import SwiftUI

#if os(macOS)
import AppKit

private final class GalleryAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

private struct GalleryCatalogRow: Identifiable, Sendable {
    let id: String
    let name: String
    let category: String
    let platforms: String
    let summary: String
}

private struct GallerySlide: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let color: Color
}

@main
struct LiquidGlassGalleryApp: App {
    @NSApplicationDelegateAdaptor(GalleryAppDelegate.self) private var appDelegate
    @State private var appearance = LGAppearanceStore(
        storage: UserDefaultsAppearanceStorage(suiteName: "com.liquidglassui.gallery"),
        customColorDescriptors: [
            LGCustomColorDescriptor(key: "tag.design", title: "设计标签", fallbackHex: "#1F8A80")!,
            LGCustomColorDescriptor(key: "tag.system", title: "系统标签", fallbackHex: "#7A5FB0")!,
        ]
    )
    @State private var toastManager = LGToastManager()
    @State private var toastCenter = LGToastCenter(maxVisible: 3)
    @State private var toastPlacement: LGToastPlacement = .topCenter
    @State private var messageManager = LGMessageManager()
    @State private var notificationManager = LGNotificationManager()
    @State private var componentConfig = LGComponentConfig.default
    @State private var globalOverrides = LGComponentOverrides()
    @State private var chartStyle: LGChartStyle = .liquidGlass

    var body: some Scene {
        WindowGroup("液态玻璃组件库预览") {
            GalleryRootView(
                appearance: appearance,
                toastManager: toastManager,
                toastCenter: toastCenter,
                toastPlacement: $toastPlacement,
                messageManager: messageManager,
                notificationManager: notificationManager,
                componentConfig: $componentConfig,
                globalOverrides: $globalOverrides,
                chartStyle: $chartStyle
            )
            .lgThemeScope(store: appearance)
            .lgComponentConfig(componentConfig)
            .lgOverrides(globalOverrides)
            .lgChartStyle(chartStyle)
            .lgFocusVisibilityScope()
            .lgToastHost(manager: toastManager)
            .lgToastOverlay(toastCenter, placement: toastPlacement)
            .lgMessageHost(manager: messageManager)
            .lgNotificationHost(manager: notificationManager)
            .focusEffectDisabled()
            .frame(minWidth: 1120, minHeight: 760)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

// MARK: - Root Shell

private struct GalleryRootView: View {
    let appearance: LGAppearanceStore
    let toastManager: LGToastManager
    let toastCenter: LGToastCenter
    @Binding var toastPlacement: LGToastPlacement
    let messageManager: LGMessageManager
    let notificationManager: LGNotificationManager
    @Binding var componentConfig: LGComponentConfig
    @Binding var globalOverrides: LGComponentOverrides
    @Binding var chartStyle: LGChartStyle

    @State private var activeSection = "overview"
    @State private var sidebarCollapsed = false
    @State private var showBacktop = false

    // 全局图表与外观覆写状态（由「外观与定制」统一控制，作用于全部分类）
    @State private var chartCurveStyle: LGChartCurveStyle = .monotone
    @State private var chartAxisPosition: LGChartAxisPosition = .trailing
    @State private var overrideTintKey: String = "default"
    @State private var overrideControlSize: LGControlSize?

    // 全局弹层状态（各分区内部表单/表格状态均下沉至独立子视图，避免输入触发整窗重绘）
    @State private var showConfirm = false
    @State private var showDialog = false
    @State private var showDrawer = false
    @State private var showLoading = false
    @State private var showTour = false
    @State private var showSheet = false
    @State private var showWatermark = false
    @State private var showLightbox = false
    @State private var lightboxIndex = 0
    @State private var showGlobalPalette = false
    @State private var globalPaletteRecents = LGCommandRecents()

    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.lgThemeTokens) private var theme

    private var effectiveGlobalOverrides: LGComponentOverrides {
        var o = globalOverrides
        o.controlSize = overrideControlSize
        switch overrideTintKey {
        case "secondary": o.tint = theme.accentSecondary
        case "highlight": o.tint = theme.highlight
        case "chart3": o.tint = theme.chartTertiary
        case "chart4": o.tint = theme.chartQuaternary
        default: o.tint = nil
        }
        return o
    }

    private var primaryItems: [LGSidebarItem] {
        [
            .init(id: "appearance", title: "外观与定制", systemImage: "paintpalette", isSelected: activeSection == "appearance") { activeSection = "appearance" },
            .init(id: "overview", title: "总览与快速上手", systemImage: "sparkles.rectangle.stack", isSelected: activeSection == "overview") { activeSection = "overview" },
            .init(id: "motion", title: "基础与动效", systemImage: "sparkles", isSelected: activeSection == "motion") { activeSection = "motion" },
            .init(id: "forms", title: "表单组件", systemImage: "slider.horizontal.3", isSelected: activeSection == "forms") { activeSection = "forms" },
            .init(id: "data", title: "数据与图表", systemImage: "chart.bar.xaxis", isSelected: activeSection == "data") { activeSection = "data" },
            .init(id: "nav", title: "导航组件", systemImage: "signpost.right", isSelected: activeSection == "nav") { activeSection = "nav" },
            .init(id: "feedback", title: "反馈与弹层", systemImage: "bell.badge", isSelected: activeSection == "feedback") { activeSection = "feedback" },
        ]
    }

    private var globalPaletteItems: [LGCommandItem] {
        [
            .init(id: "nav.overview", title: "总览与快速上手", subtitle: "实时玻璃指标、3 步接入指南、材质变体与三栏应用壳", category: "导航", systemImage: "sparkles.rectangle.stack", keywords: ["overview", "home", "start", "总览", "上手"]) { activeSection = "overview" },
            .init(id: "nav.appearance", title: "外观与定制", subtitle: "16 套色盘、透明度、圆角、密度、动效、子树覆写与图表全局设置", category: "导航", systemImage: "paintpalette", keywords: ["theme", "palette", "color", "外观", "定制", "色盘"]) { activeSection = "appearance" },
            .init(id: "nav.motion", title: "基础与动效", subtitle: "阴影层级、异步防连点按钮、惯性滑动确认与微动效", category: "导航", systemImage: "sparkles", keywords: ["motion", "slide", "action", "动效", "滑动"]) { activeSection = "motion" },
            .init(id: "nav.forms", title: "表单组件", subtitle: "文本搜索、级联树选、开关滑块评分、双月日期与文件上传", category: "导航", systemImage: "slider.horizontal.3", keywords: ["form", "input", "slider", "表单", "日期", "时钟"]) { activeSection = "forms" },
            .init(id: "nav.data", title: "数据与图表", subtitle: "12 类液态玻璃图表、仪表盘、活动圆环、可分页表格与灯箱", category: "导航", systemImage: "chart.bar.xaxis", keywords: ["chart", "graph", "data", "grid", "图表", "数据", "表格"]) { activeSection = "data" },
            .init(id: "nav.nav", title: "导航组件", subtitle: "面包屑、步骤条、标签页、独立菜单、悬浮工具栏与程序坞", category: "导航", systemImage: "signpost.right", keywords: ["nav", "toolbar", "dock", "menu", "导航", "工具栏"]) { activeSection = "nav" },
            .init(id: "nav.feedback", title: "反馈与弹层", subtitle: "6 方位堆栈通知、悬停卡片、撤销栈、空态与防闪骨架", category: "导航", systemImage: "bell.badge", keywords: ["toast", "tip", "undo", "skeleton", "反馈", "通知"]) { activeSection = "feedback" },
            .init(id: "act.dialog", title: "打开玻璃对话框", subtitle: "弹出模态对话框示例", category: "演示", systemImage: "macwindow", shortcutHint: "⌘D") { showDialog = true },
            .init(id: "act.drawer", title: "打开右侧抽屉", subtitle: "从右侧滑入抽屉面板", category: "演示", systemImage: "sidebar.right") { showDrawer = true },
            .init(id: "act.tour", title: "启动分步引导", subtitle: "展示组件库漫游指引", category: "演示", systemImage: "flag") { showTour = true },
            .init(id: "act.lightbox", title: "打开离线图片灯箱", subtitle: "预览内置光学渐变矢量画廊", category: "演示", systemImage: "photo.on.rectangle.angled") {
                lightboxIndex = 0
                showLightbox = true
            },
        ]
    }

    var body: some View {
        ZStack {
            LGPigmentBackground()
            LGWindowDragStrip()

            HStack(spacing: 0) {
                LGSidebar(
                    brandSymbol: "sparkles",
                    primaryItems: primaryItems,
                    secondarySectionTitle: "快速演练",
                    secondaryItems: [
                        .init(id: "palette", title: "命令面板 (⌘K)", systemImage: "command", action: { showGlobalPalette = true }),
                        .init(id: "dialog", title: "对话框", systemImage: "macwindow", action: { showDialog = true }),
                        .init(id: "drawer", title: "抽屉面板", systemImage: "sidebar.right", action: { showDrawer = true }),
                        .init(id: "tour", title: "分步引导", systemImage: "flag", action: { showTour = true }),
                        .init(id: "watermark", title: showWatermark ? "隐藏水印" : "显示水印", systemImage: "drop.fill", action: { showWatermark.toggle() }),
                    ],
                    isCollapsed: $sidebarCollapsed
                )

                VStack(spacing: 0) {
                    GalleryHeaderBar(
                        activeSection: activeSection,
                        sidebarCollapsed: sidebarCollapsed,
                        appearance: appearance,
                        onOpenPalette: { showGlobalPalette = true },
                        onNotify: { msg, tone in messageManager.post(msg, tone: tone) }
                    )

                    ScrollViewReader { proxy in
                        LGScrollView(
                            refreshTitle: "下拉或点击刷新",
                            onRefresh: {
                                try? await Task.sleep(for: .milliseconds(700))
                                messageManager.post("已刷新示例数据", tone: .success)
                            },
                            onScrollOffsetChange: { offset in
                                let shouldShow = offset > 160
                                if showBacktop != shouldShow {
                                    showBacktop = shouldShow
                                }
                            }
                        ) {
                            VStack(alignment: .leading, spacing: LG.Space.xl) {
                                Color.clear.frame(height: 0).id("lg.top")
                                switch activeSection {
                                case "appearance":
                                    GalleryAppearanceSection(
                                        appearance: appearance,
                                        systemScheme: systemScheme,
                                        componentConfig: $componentConfig,
                                        globalOverrides: $globalOverrides,
                                        chartStyle: $chartStyle,
                                        chartCurveStyle: $chartCurveStyle,
                                        chartAxisPosition: $chartAxisPosition,
                                        overrideTintKey: $overrideTintKey,
                                        overrideControlSize: $overrideControlSize,
                                        onNotify: { msg, tone in messageManager.post(msg, tone: tone) }
                                    )
                                case "motion":
                                    GalleryMotionSection(
                                        onToast: { msg, tone in toastCenter.post(msg, tone: tone) }
                                    )
                                case "forms":
                                    GalleryFormsSection()
                                case "data":
                                    GalleryDataSection(
                                        chartCurveStyle: chartCurveStyle,
                                        chartAxisPosition: chartAxisPosition,
                                        onOpenLightbox: { idx in
                                            lightboxIndex = idx
                                            showLightbox = true
                                        }
                                    )
                                case "nav":
                                    GalleryNavSection(
                                        onOpenPalette: { showGlobalPalette = true },
                                        onNotify: { msg, tone in messageManager.post(msg, tone: tone) },
                                        onToast: { msg, tone in toastCenter.post(msg, tone: tone) }
                                    )
                                case "feedback":
                                    GalleryFeedbackSection(
                                        toastManager: toastManager,
                                        toastCenter: toastCenter,
                                        toastPlacement: $toastPlacement,
                                        messageManager: messageManager,
                                        notificationManager: notificationManager,
                                        onShowLoading: {
                                            showLoading = true
                                            Task {
                                                try? await Task.sleep(for: .seconds(1.4))
                                                showLoading = false
                                            }
                                        },
                                        onShowDialog: { showDialog = true },
                                        onShowSheet: { showSheet = true },
                                        onShowConfirm: { showConfirm = true },
                                        onShowDrawer: { showDrawer = true },
                                        onShowTour: { showTour = true }
                                    )
                                default:
                                    GalleryOverviewSection(
                                        onNavigate: { target in
                                            withAnimation(LGMotion.easeOut(0.18)) {
                                                activeSection = target
                                            }
                                        },
                                        onNotify: { msg, tone in messageManager.post(msg, tone: tone) }
                                    )
                                }
                            }
                            .padding(.horizontal, LG.Space.xl)
                            .padding(.top, LG.Space.lg)
                            .padding(.bottom, 72)
                        }
                        .overlay(alignment: .bottomTrailing) {
                            LGBacktop(scrollOffset: showBacktop ? 200 : 0, threshold: 160) {
                                withAnimation(LG.Motion.panel) {
                                    proxy.scrollTo("lg.top", anchor: .top)
                                }
                            }
                            .padding(.trailing, LG.Space.xl)
                            .padding(.bottom, LG.Space.xl)
                        }
                        .onChange(of: activeSection) { _, _ in
                            showBacktop = false
                            proxy.scrollTo("lg.top", anchor: .top)
                        }
                    }
                }
            }

            if showWatermark {
                LGWatermark("液态玻璃组件库预览", opacity: 0.06)
            }
        }
        .ignoresSafeArea(.container, edges: .top)
        .lgOverrides(effectiveGlobalOverrides)
        .lgCommandPalette(
            isPresented: $showGlobalPalette,
            items: globalPaletteItems,
            placeholder: "搜索组件分区、控件名称或快捷演示…",
            recents: globalPaletteRecents,
            enableShortcut: true
        )
        .lgLoading(showLoading, message: "正在加载资源…", style: .dots)
        .lgConfirmationDialog(
            "确认重置示例状态？",
            isPresented: $showConfirm,
            message: "该确认框支持顶部关闭、底部取消以及返回键快捷关闭。",
            confirmTitle: "确认重置",
            cancelPlacement: .both,
            role: .destructive,
            onConfirm: { toastManager.show("已确认重置", tone: .warning) }
        )
        .lgDialog(isPresented: $showDialog, title: "自定义玻璃对话框", size: .medium, content: {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGAlert(title: "支持任意内容与底部操作栏", description: "点击背景遮罩或按下返回键即可关闭。", tone: .info)
                LGDescriptions(items: [
                    .init(label: "圆角预设", value: componentConfig.corners.rawValue),
                    .init(label: "密度", value: componentConfig.density.rawValue),
                ])
            }
        }, footer: {
            HStack(spacing: LG.Space.sm) {
                LGPillButton("取消", tone: .neutral) { showDialog = false }
                LGPillButton("确定", tone: .accent) {
                    showDialog = false
                    messageManager.post("已保存对话框更改", tone: .success)
                }
            }
        })
        .lgDrawer(isPresented: $showDrawer, edge: .trailing, title: "右侧玻璃抽屉", size: 340) {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGText("抽屉可从上下左右四个边缘滑出。", style: .callout, tone: .secondary)
                LGTimeline(items: [
                    .init(title: "设计令牌同步", detail: "16 套矿彩、撞色与淡雅色盘", timestamp: "10:00", tone: .success),
                    .init(title: "组件库升级", detail: "补齐 90+ 通用与高阶组件", timestamp: "10:35", tone: .info),
                ])
            }
        }
        .overlay {
            LGTourOverlay(isPresented: $showTour, steps: [
                .init(title: "欢迎体验 LiquidGlassUI", description: "顶栏支持随时一键切换浅/深色、液态玻璃、16 套色盘以及 ⌘K 全局搜索。"),
                .init(title: "清晰的组件卡片", description: "每张示例卡片均标注中文名称、等宽 API 徽章与一句话适用场景，上手一目了然。"),
                .init(title: "外观与定制中心", description: "在侧边栏顶部「外观与定制」中可统一调节圆角、密度、动效、字体与图表风格。"),
            ])
        }
        .overlay {
            LGImageLightbox(
                urls: GalleryOfflineArtwork.urls(),
                isPresented: $showLightbox,
                currentIndex: $lightboxIndex
            )
        }
        .sheet(isPresented: $showSheet) {
            VStack(spacing: 0) {
                LGSheetTopBar(
                    leading: { LGSheetTitle(systemImage: "sparkles", title: "统一弹窗", badge: 3) },
                    closeAction: { showSheet = false }
                )
                LGResult(tone: .success, title: "操作已完成", subtitle: "这是一张符合双轨玻璃规范的 Result 状态页。") {
                    LGPillButton("完成", tone: .accent) { showSheet = false }
                }
                .padding(LG.Space.xl)
            }
            .lgSheetBackground()
            .lgSheetFrame(.compact)
        }
    }
}

// MARK: - 1. 总览与快速上手

private struct GalleryOverviewSection: View {
    let onNavigate: (String) -> Void
    let onNotify: (String, LGStatusTone) -> Void

    @State private var activeUsers: Double = 24_860
    @State private var throughput: Double = 1_420.5
    @State private var reliability: Double = 99.94
    @State private var healthScore: Double = 0.88
    @State private var pipelineProgress: Double = 72
    @State private var userSpark: [Double] = [18, 21, 19.5, 22.8, 23.4, 24.8]
    @State private var qpsSpark: [Double] = [980, 1120, 1080, 1290, 1360, 1420]
    @State private var slaSpark: [Double] = [99.89, 99.91, 99.92, 99.93, 99.94, 99.94]

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let quickStartSnippet = """
    @State private var appearance = LGAppearanceStore()

    ContentView()
        .lgThemeScope(store: appearance)
        .lgComponentConfig(.default)
        .lgFocusVisibilityScope()
    """

    private func randomizeMetrics() {
        activeUsers = Double.random(in: 18_000...36_500).rounded()
        throughput = (Double.random(in: 820...2_450) * 10).rounded() / 10
        reliability = (Double.random(in: 99.20...99.99) * 100).rounded() / 100
        healthScore = Double.random(in: 0.68...0.98)
        pipelineProgress = Double.random(in: 36...96).rounded()
        userSpark = Array(userSpark.dropFirst()) + [activeUsers / 1000]
        qpsSpark = Array(qpsSpark.dropFirst()) + [throughput]
        slaSpark = Array(slaSpark.dropFirst()) + [reliability]
    }

    var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)

        VStack(alignment: .leading, spacing: LG.Space.xl) {
            // 1. 实时液态玻璃工作台预览
            GalleryDemoCard(
                title: "实时液态玻璃工作台预览",
                api: "LGStatisticCard · LGGauge · LGTaskProgressCard · LGProgress",
                subtitle: "开箱即用的光学玻璃指标卡、极光仪表与任务进度面板；切换顶栏「液态玻璃」即可直观对比极光流光与经典实底。"
            ) {
                LGPillButton("随机刷新指标", systemImage: "arrow.triangle.2.circlepath", tone: .accent) {
                    randomizeMetrics()
                }
            } content: {
                VStack(spacing: LG.Space.md) {
                    // Row 1: 3 equal-width KPI cards filling 100% width
                    HStack(alignment: .top, spacing: LG.Space.md) {
                        LGStatisticCard(
                            label: "实时活跃会话",
                            value: activeUsers,
                            precision: 0,
                            suffix: "人",
                            trend: .up(14.6),
                            caption: "等宽数字过渡 · 迷你趋势尾点高光",
                            systemImage: "person.2.wave.2.fill",
                            sparkline: userSpark
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        LGStatisticCard(
                            label: "平均请求吞吐",
                            value: throughput,
                            precision: 1,
                            suffix: "次/秒",
                            trend: .up(8.2),
                            caption: "实时采样的核心节点吞吐量",
                            systemImage: "bolt.horizontal.fill",
                            tint: theme.accentSecondary,
                            sparkline: qpsSpark
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        LGStatisticCard(
                            label: "服务可用率",
                            value: reliability,
                            precision: 2,
                            suffix: "%",
                            trend: .neutral(label: "SLA 达标"),
                            caption: "30 天连续零中断运行记录",
                            systemImage: "checkmark.shield.fill",
                            tint: theme.success,
                            sparkline: slaSpark
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    // Row 2: 3 equal-width operational cards filling 100% width with matched height
                    HStack(alignment: .top, spacing: LG.Space.md) {
                        VStack(alignment: .leading, spacing: config.scaledSpace(LG.Space.sm)) {
                            HStack(alignment: .center, spacing: 6) {
                                Image(systemName: "gauge.with.dots.needle.67percent")
                                    .font(.system(size: config.scaledFont(12.5), weight: .semibold))
                                    .foregroundStyle(theme.accent)
                                    .accessibilityHidden(true)
                                Text("系统健康度")
                                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Spacer(minLength: LG.Space.xs)
                                LGStatusChip(
                                    text: "\(Int((healthScore * 100).rounded())) 分",
                                    tint: theme.accent,
                                    compact: true
                                )
                            }

                            LGGauge(
                                value: healthScore,
                                size: 100,
                                lineWidth: 9.5,
                                label: "综合评分",
                                indicatorStyle: .endCap
                            )
                            .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .padding(config.scaledSpace(LG.Space.md))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .lgCard(radius: LG.Radius.md)

                        LGTaskProgressCard(
                            title: "光学资源构建",
                            systemImage: "sparkles",
                            isActive: true,
                            statusText: usesGlass ? "液态流光" : "经典实底",
                            current: max(1, Int((pipelineProgress * 0.24).rounded())),
                            total: 24,
                            activeItemName: "Tokens.bundle",
                            detail: "实时同步矿彩令牌与双轨材质参数"
                        ) {
                            HStack(spacing: 6) {
                                LGStatusChip(text: "16 套色系", tint: theme.accent, compact: true)
                                LGStatusChip(text: "双轨自适应", tint: theme.accentSecondary, compact: true)
                            }
                            .padding(.top, 2)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        VStack(alignment: .leading, spacing: LG.Space.md) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    LGText("主题色系同步", style: .callout)
                                    Spacer()
                                    LGStatusChip(text: usesGlass ? "极光渐变" : "纯色实底", tint: theme.accent, compact: true)
                                }
                                LGProgress(percentage: pipelineProgress)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    LGText("对比度校验", style: .callout)
                                    Spacer()
                                    LGText("WCAG AA", style: .caption, tone: .secondary)
                                }
                                LGProgress(percentage: 92, status: .success)
                            }
                        }
                        .padding(config.scaledSpace(LG.Space.md))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .lgCard(radius: LG.Radius.md)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }

            // 2. 三步快速接入指南
            GalleryDemoCard(
                title: "三步快速接入 LiquidGlassUI",
                api: "LGAppearanceStore · lgThemeScope · lgComponentConfig",
                subtitle: "零外部依赖，注入主题作用域后即可直接组合 90+ 原生组件与 12 类液态图表。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    HStack(alignment: .top, spacing: LG.Space.md) {
                        onboardingStepTile(
                            number: "01",
                            title: "初始化主题",
                            detail: "在应用入口创建 LGAppearanceStore，统一管理浅/深色、16 套色盘与材质偏好。"
                        )
                        onboardingStepTile(
                            number: "02",
                            title: "挂载作用域与配置",
                            detail: "在根视图挂载 .lgThemeScope 与 .lgComponentConfig，全局控制圆角、密度与动效。"
                        )
                        onboardingStepTile(
                            number: "03",
                            title: "组合原生组件",
                            detail: "直接使用指标卡、表单、图表与弹层，自动适配浅/深色及减弱透明无障碍模式。"
                        )
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    HStack(alignment: .top, spacing: LG.Space.md) {
                        Text(quickStartSnippet)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(.primary.opacity(0.90))
                            .textSelection(.enabled)
                            .lineSpacing(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        LGCopyButton(quickStartSnippet, showsLabel: true)
                    }
                    .padding(LG.Space.md)
                    .lgPanelGlass(radius: LG.Radius.md)
                }
            }

            // 3. 分类直达导航卡片
            GalleryDemoCard(
                title: "组件分类直达",
                api: "7 大模块 · 90+ 组件",
                subtitle: "按使用场景快速进入对应模块；任意页面均可按 ⌘K 模糊搜索定位。"
            ) {
                LGSimpleGrid(minItemWidth: 260, spacing: .md) {
                    LGActionCard(
                        title: "外观与定制",
                        subtitle: "16 套矿彩/撞色/淡雅色盘与全局形态控制",
                        tagText: "主题中心",
                        statusText: "实时生效",
                        statusTint: theme.accent,
                        systemImage: "paintpalette"
                    ) { onNavigate("appearance") }

                    LGActionCard(
                        title: "基础与动效",
                        subtitle: "高度阴影、异步防连点与滑动确认",
                        tagText: "微交互",
                        statusText: "物理弹性",
                        statusTint: theme.accentSecondary,
                        systemImage: "sparkles"
                    ) { onNavigate("motion") }

                    LGActionCard(
                        title: "表单组件",
                        subtitle: "输入、级联树选、滑块评分与日期时钟",
                        tagText: "4 组专题",
                        statusText: "20+ 控件",
                        statusTint: theme.info,
                        systemImage: "slider.horizontal.3"
                    ) { onNavigate("forms") }

                    LGActionCard(
                        title: "数据与图表",
                        subtitle: "12 类图表、动态仪表与可分页数据表",
                        tagText: "可视化",
                        statusText: "联动游标",
                        statusTint: theme.success,
                        systemImage: "chart.bar.xaxis"
                    ) { onNavigate("data") }

                    LGActionCard(
                        title: "导航组件",
                        subtitle: "面包屑、步骤条、悬浮工具栏与程序坞",
                        tagText: "应用壳",
                        statusText: "全键盘支持",
                        statusTint: theme.warning,
                        systemImage: "signpost.right"
                    ) { onNavigate("nav") }

                    LGActionCard(
                        title: "反馈与弹层",
                        subtitle: "6 方位通知中心、撤销栈与防闪骨架",
                        tagText: "高可用",
                        statusText: "无障碍降级",
                        statusTint: theme.highlight,
                        systemImage: "bell.badge"
                    ) { onNavigate("feedback") }
                }
            }

            // 4. 液态玻璃材质变体与面板表面
            GalleryGlassSurfacesDemo()

            // 5. 字体与排版规范
            GalleryDemoCard(
                title: "字体与排版规范",
                api: "LGText · LGTextStyle · LGLink",
                subtitle: "内置 11pt 可读性下限、光学字距与等宽数字体系，确保信息层级一目了然。"
            ) {
                VStack(alignment: .leading, spacing: 6) {
                    LGText("展示级 34 · 极光玻璃视觉系统", style: .display)
                    LGText("一级标题 26 · 页面级大标题", style: .title1)
                    LGText("二级标题 20 · 分区标题", style: .title2)
                    LGText("三级标题 17 · 卡片标题", style: .title3)
                    LGText("强调标题 14 · 强调行标题", style: .headline)
                    LGText("正文 13 · 正文阅读排版，保持舒适行距与对比度。", style: .body, isSelectable: true)
                    LGText("标注 12 · 工具栏与控件标签", style: .callout, tone: .secondary)
                    LGText("说明 11 · 辅助说明与时间戳（最小可读字号）", style: .caption, tone: .secondary)
                    LGText("眉标 11 · 分区引导标题", style: .overline, tone: .accent)
                    HStack(spacing: LG.Space.lg) {
                        LGText("let radius: CGFloat = 16", style: .code, tone: .accent)
                        LGLink("查看设计规范", showsExternalIcon: true) {
                            onNotify("已触发设计规范链接回调", .info)
                        }
                    }
                }
            }

            // 6. 响应式三栏应用壳
            GalleryLayoutShellDemo()
        }
    }

    private func onboardingStepTile(number: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(number)
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(theme.accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(theme.accent.opacity(theme.isDark ? 0.20 : 0.12), in: Capsule())
                Text(title)
                    .font(.system(size: config.scaledFont(13), weight: .semibold, design: config.fontDesign))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            LGText(detail, style: .caption, tone: .secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(config.scaledSpace(LG.Space.md))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .lgSubtleFill(radius: LG.Radius.md)
    }
}

// MARK: - 2. 外观与定制

private struct GalleryAppearanceSection: View {
    let appearance: LGAppearanceStore
    let systemScheme: ColorScheme
    @Binding var componentConfig: LGComponentConfig
    @Binding var globalOverrides: LGComponentOverrides
    @Binding var chartStyle: LGChartStyle
    @Binding var chartCurveStyle: LGChartCurveStyle
    @Binding var chartAxisPosition: LGChartAxisPosition
    @Binding var overrideTintKey: String
    @Binding var overrideControlSize: LGControlSize?
    let onNotify: (String, LGStatusTone) -> Void

    @State private var fontScaleDraft: Double = 1.0
    @State private var previewViewMode: String = "board"
    @State private var previewFormats: Set<String> = ["bold"]

    var body: some View {
        let binding = Binding<LGAppearanceSelection>(
            get: { appearance.active },
            set: { next in appearance.updateDraft(next) }
        )

        VStack(alignment: .leading, spacing: LG.Space.xl) {
            // 1. 全局组件形态、密度、动效与排版调节（已移除与下方设置面板重复的液态玻璃开关卡片）
            GalleryDemoCard(
                title: "全局形态、密度、动效与排版",
                api: "LGComponentConfig",
                subtitle: "实时作用于全部 7 大组件分区；动态玻璃总开关可在顶部浮动栏或下方色盘设置中一键切换。"
            ) {
                LGPillButton("恢复默认设置", systemImage: "arrow.counterclockwise", tone: .neutral) {
                    withAnimation(LGMotion.easeOut(0.22)) {
                        componentConfig = .default
                        fontScaleDraft = 1.0
                        globalOverrides = LGComponentOverrides()
                        overrideControlSize = nil
                        overrideTintKey = "default"
                        chartStyle = .liquidGlass
                        chartCurveStyle = .monotone
                        chartAxisPosition = .trailing
                        var reset = appearance.active
                        reset.preferences.dynamicGlass = LGAppearancePreferences.defaultDynamicGlass
                        appearance.updateDraft(reset)
                        try? appearance.commitDraft()
                    }
                    onNotify("已恢复全局默认配置", .info)
                }
            } content: {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    LGFlowLayout(horizontalSpacing: LG.Space.lg, verticalSpacing: LG.Space.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            LGText("圆角风格", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGComponentConfig.CornerPreset.sharp.rawValue, title: "锐利"),
                                    .init(id: LGComponentConfig.CornerPreset.standard.rawValue, title: "标准"),
                                    .init(id: LGComponentConfig.CornerPreset.soft.rawValue, title: "柔和"),
                                    .init(id: LGComponentConfig.CornerPreset.pill.rawValue, title: "胶囊"),
                                ],
                                selectedID: componentConfig.corners.rawValue,
                                sizing: .intrinsic(horizontalPadding: 9),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let preset = LGComponentConfig.CornerPreset(rawValue: id) { componentConfig.corners = preset }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("间距密度", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGComponentConfig.Density.compact.rawValue, title: "紧凑"),
                                    .init(id: LGComponentConfig.Density.regular.rawValue, title: "标准"),
                                    .init(id: LGComponentConfig.Density.spacious.rawValue, title: "宽松"),
                                ],
                                selectedID: componentConfig.density.rawValue,
                                sizing: .intrinsic(horizontalPadding: 9),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let density = LGComponentConfig.Density(rawValue: id) { componentConfig.density = density }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("动效预设", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGComponentConfig.MotionPreset.instant.rawValue, title: "极速"),
                                    .init(id: LGComponentConfig.MotionPreset.snappy.rawValue, title: "利落"),
                                    .init(id: LGComponentConfig.MotionPreset.smooth.rawValue, title: "流畅"),
                                    .init(id: LGComponentConfig.MotionPreset.bouncy.rawValue, title: "弹性"),
                                ],
                                selectedID: componentConfig.motion.rawValue,
                                sizing: .intrinsic(horizontalPadding: 9),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let motion = LGComponentConfig.MotionPreset(rawValue: id) { componentConfig.motion = motion }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("滚动条显示", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGComponentConfig.ScrollbarVisibility.auto.rawValue, title: "自动"),
                                    .init(id: LGComponentConfig.ScrollbarVisibility.always.rawValue, title: "常显"),
                                    .init(id: LGComponentConfig.ScrollbarVisibility.hidden.rawValue, title: "隐藏"),
                                ],
                                selectedID: componentConfig.scrollbarVisibility.rawValue,
                                sizing: .intrinsic(horizontalPadding: 9),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let mode = LGComponentConfig.ScrollbarVisibility(rawValue: id) { componentConfig.scrollbarVisibility = mode }
                            }
                        }
                    }

                    LGFlowLayout(horizontalSpacing: LG.Space.lg, verticalSpacing: LG.Space.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            LGText("字体比例 \(Int((fontScaleDraft * 100).rounded()))%", style: .caption, tone: .secondary)
                            LGGlassSlider(
                                value: $fontScaleDraft,
                                range: 0.85...1.25,
                                step: 0.05,
                                showsValueBubble: true,
                                valueFormatter: { "\(Int(($0 * 100).rounded()))%" },
                                onEditingChanged: { editing in
                                    if !editing {
                                        withAnimation(.smooth(duration: 0.35)) {
                                            componentConfig.fontScale = CGFloat(fontScaleDraft)
                                        }
                                    }
                                }
                            )
                            .frame(width: 160)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("描边粗细 \(String(format: "%.1f×", componentConfig.borderWidthScale))", style: .caption, tone: .secondary)
                            LGGlassSlider(
                                value: Binding(
                                    get: { Double(componentConfig.borderWidthScale) },
                                    set: { componentConfig.borderWidthScale = CGFloat($0) }
                                ),
                                range: 0.5...2.2
                            )
                            .frame(width: 160)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("阴影强度 \(Int((componentConfig.shadowIntensity * 100).rounded()))%", style: .caption, tone: .secondary)
                            LGGlassSlider(value: $componentConfig.shadowIntensity, range: 0...1.8)
                                .frame(width: 160)
                        }
                    }
                }
            }

            // 2. 全局控件尺寸/色调覆写与图表全局显示设置
            GalleryDemoCard(
                title: "控件覆写与数据图表全局控制",
                api: "LGComponentOverrides · LGChartStyle",
                subtitle: "支持子树级尺寸与强调色覆写，并统一驱动 12 类图表的渲染风格、曲线插值与坐标轴方向。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    LGFlowLayout(horizontalSpacing: LG.Space.lg, verticalSpacing: LG.Space.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            LGText("控件尺寸", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGControlSize.small.rawValue, title: "紧凑"),
                                    .init(id: LGControlSize.regular.rawValue, title: "标准"),
                                    .init(id: LGControlSize.large.rawValue, title: "宽松"),
                                ],
                                selectedID: (overrideControlSize ?? .regular).rawValue,
                                sizing: .intrinsic(horizontalPadding: 9),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let size = LGControlSize(rawValue: id) { overrideControlSize = size }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("控件强调色角色", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: "default", title: "主强调"),
                                    .init(id: "secondary", title: "次强调"),
                                    .init(id: "highlight", title: "高亮徽章"),
                                    .init(id: "chart3", title: "图表三色"),
                                    .init(id: "chart4", title: "图表四色"),
                                ],
                                selectedID: overrideTintKey,
                                sizing: .intrinsic(horizontalPadding: 8),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                overrideTintKey = id
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("图表风格", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGChartStyle.liquidGlass.rawValue, title: "液态玻璃"),
                                    .init(id: LGChartStyle.solid.rawValue, title: "经典"),
                                    .init(id: LGChartStyle.minimal.rawValue, title: "极简"),
                                ],
                                selectedID: chartStyle.rawValue,
                                sizing: .intrinsic(horizontalPadding: 8),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let next = LGChartStyle(rawValue: id) { chartStyle = next }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("图表曲线", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGChartCurveStyle.monotone.rawValue, title: "平滑"),
                                    .init(id: LGChartCurveStyle.linear.rawValue, title: "折线"),
                                    .init(id: LGChartCurveStyle.step.rawValue, title: "阶梯"),
                                ],
                                selectedID: chartCurveStyle.rawValue,
                                sizing: .intrinsic(horizontalPadding: 8),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let next = LGChartCurveStyle(rawValue: id) { chartCurveStyle = next }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("图表纵轴位置", style: .caption, tone: .secondary)
                            LGSegmentedTabs(
                                items: [
                                    .init(id: LGChartAxisPosition.trailing.rawValue, title: "右轴"),
                                    .init(id: LGChartAxisPosition.leading.rawValue, title: "左轴"),
                                    .init(id: LGChartAxisPosition.hidden.rawValue, title: "隐藏"),
                                ],
                                selectedID: chartAxisPosition.rawValue,
                                sizing: .intrinsic(horizontalPadding: 8),
                                height: 26,
                                usesOuterGlassShell: false
                            ) { id in
                                if let next = LGChartAxisPosition(rawValue: id) { chartAxisPosition = next }
                            }
                        }
                    }

                    LGSimpleGrid(minItemWidth: 240, spacing: .md) {
                        LGStatisticCard(
                            label: "全局样式实时预览",
                            value: 128_450.50,
                            precision: 2,
                            prefix: "¥",
                            trend: .up(14.2),
                            caption: "默认光学玻璃质感，跟随上方所有调节即时刷新。",
                            systemImage: "sparkles",
                            sparkline: [92, 104, 110, 118, 122, 128]
                        )

                        VStack(alignment: .leading, spacing: LG.Space.sm) {
                            LGSegmentedControl(
                                options: [
                                    .init(value: "board", label: "看板", systemImage: "rectangle.split.3x1"),
                                    .init(value: "list", label: "列表", systemImage: "list.bullet"),
                                    .init(value: "grid", label: "宫格", systemImage: "square.grid.2x2"),
                                ],
                                selection: $previewViewMode,
                                fullWidth: true
                            )
                            LGToggleGroup(
                                options: [
                                    .init(value: "bold", title: "粗", accessibilityLabel: "加粗"),
                                    .init(value: "italic", title: "斜", accessibilityLabel: "斜体"),
                                    .init(value: "underline", title: "线", accessibilityLabel: "下划线"),
                                ],
                                selection: $previewFormats
                            )
                        }
                        .padding(LG.Space.md)
                        .lgSubtleFill(radius: LG.Radius.md)
                    }
                }
            }

            // 3. 完整色盘、通透度、流动背景、动态玻璃与高级语义色面板
            LGAppearanceSettingsPanel(
                selection: binding,
                systemColorScheme: systemScheme,
                customColorSlots: appearance.customColorDescriptors,
                onChange: { try? appearance.commitDraft() }
            )
        }
        .onAppear {
            fontScaleDraft = Double(componentConfig.fontScale)
        }
    }
}

// MARK: - 3. 基础与动效

private struct GalleryMotionSection: View {
    let onToast: (String, LGStatusTone) -> Void

    @State private var splitRatio: CGFloat = 0.48
    @State private var shakeTrigger = 0
    @State private var flipped = false

    @Environment(\.lgThemeTokens) private var theme

    private func elevationTitle(_ level: LGElevation) -> String {
        switch level {
        case .flat: "平面"
        case .hairline: "发丝描边"
        case .raised: "轻浮卡片"
        case .floating: "悬浮浮层"
        case .glow: "柔光高举"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            GalleryDemoCard(
                title: "高度与阴影层级",
                api: "LGElevation · .lgElevation",
                subtitle: "5 级空间高度语义，统一卡片、浮层与焦点态的光学景深。"
            ) {
                HStack(spacing: LG.Space.md) {
                    ForEach(LGElevation.allCases, id: \.self) { level in
                        LGText(elevationTitle(level), style: .callout)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, LG.Space.lg)
                            .lgPanelGlass(radius: LG.Radius.md)
                            .lgElevation(level, cornerRadius: LG.Radius.md)
                    }
                }
            }

            GalleryActionPhysicsDemo(onToast: onToast)

            GalleryDemoCard(
                title: "交互微动效、3D 翻转与可调分栏",
                api: "LGFlipCard · lgShake · lgPressBounce · LGSplitter",
                subtitle: "内置抖动校验反馈、弹性按压、悬停 3D 视差卡片与平滑拖拽分栏。"
            ) {
                HStack(spacing: LG.Space.sm) {
                    LGPillButton("触发 Shake", tone: .warning) { shakeTrigger += 1 }
                        .lgShake(trigger: shakeTrigger)
                    LGPillButton("按压弹性", tone: .accent) {}
                        .lgPressBounce()
                    LGPillButton("翻转卡片", tone: .positive) { flipped.toggle() }
                    LGCopyButton("https://github.com/jiliang6666/LiquidGlassUI", showsLabel: true)
                }
            } content: {
                HStack(spacing: LG.Space.lg) {
                    LGFlipCard(isFlipped: $flipped) {
                        VStack(spacing: 6) {
                            LGIcon("sparkles", size: .xl, style: .well())
                            LGText("正面 · 3D 视差卡片", style: .headline)
                        }
                        .frame(width: 224, height: 112)
                        .lgCard()
                        .lgParallaxTilt()
                    } back: {
                        VStack(spacing: 6) {
                            LGIcon("checkmark.seal.fill", size: .xl, tint: theme.success, style: .circle)
                            LGText("背面 · 状态已翻转", style: .headline)
                        }
                        .frame(width: 224, height: 112)
                        .lgCard(tint: theme.success)
                    }

                    VStack(alignment: .leading, spacing: LG.Space.sm) {
                        LGDivider(lineStyle: .dashed, label: "可拖拽分栏 LGSplitter")
                        LGSplitter(ratio: $splitRatio) {
                            LGText("左侧 \(Int(splitRatio * 100))%", style: .callout)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .lgSubtleFill()
                        } second: {
                            LGText("右侧 \(Int((1 - splitRatio) * 100))%", style: .callout)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .lgSubtleFill()
                        }
                        .frame(height: 84)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .lgAnimatedAppear()
        }
    }
}

// MARK: - 4. 表单组件（4 组清晰专题卡片 + 独立局部状态）

private struct GalleryFormsSection: View {
    // 文本与搜索输入
    @State private var searchText = ""
    @State private var inputText = ""
    @State private var secretText = "secret-token-123"
    @State private var autoText = ""
    @State private var tags = ["Swift 6.0", "macOS", "iOS"]
    @State private var mentionText = ""
    @State private var otpCode = "12"
    @State private var notesText = ""

    // 下拉、级联与树形选择
    @State private var selectedOption = "aurora"
    @State private var cascaderPath: [String] = []
    @State private var treeSelectSingle: String? = "leaf1"
    @State private var treeSelectMulti: Set<String> = ["leaf1"]
    @State private var selectedTags: [String] = ["swift", "macos", "design"]
    @State private var viewMode: String = "board"
    @State private var textFormats: Set<String> = ["bold"]
    @State private var alignmentChoice: String = "leading"
    @State private var pinnedToggle: Bool = true

    // 开关、滑块与评分
    @State private var toggleOn = true
    @State private var checkboxOn = true
    @State private var checkedGroup: Set<String> = ["a"]
    @State private var radioChoice = "balanced"
    @State private var stepperValue = 12
    @State private var numberValue: Double = 2.5
    @State private var rangeLow: Double = 24
    @State private var rangeHigh: Double = 76
    @State private var rating: Double? = 4.5
    @State private var pickedColor = Color.blue

    // 日期、穿梭框与文件上传
    @State private var selectedDate = Date()
    @State private var dateRange: LGDateRange? = LGDateRangePreset.last7Days.resolve()
    @State private var meetingTime = LGTimeValue(hour: 14, minute: 30, second: 0)
    @State private var uses24HourTime = true
    @State private var transferTargets: Set<String> = ["t1"]
    @State private var uploadedFiles: [LGUploadFileItem] = [
        .init(name: "DesignTokens.json", progress: 1.0, status: .success),
        .init(name: "PreviewAssets.zip", progress: 0.62, status: .info),
    ]

    @Environment(\.lgThemeTokens) private var theme

    private let treeNodes = [
        LGTreeNode(id: "root", title: "LiquidGlassUI", systemImage: "shippingbox", children: [
            LGTreeNode(id: "core", title: "LiquidGlassCore", systemImage: "cube", children: [
                LGTreeNode(id: "leaf1", title: "LGColor.swift", systemImage: "doc.text"),
                LGTreeNode(id: "leaf2", title: "LGPalette.swift", systemImage: "doc.text"),
            ]),
            LGTreeNode(id: "ui", title: "LiquidGlassUI", systemImage: "sparkles", children: [
                LGTreeNode(id: "leaf3", title: "LGScrollView.swift", systemImage: "doc.text"),
                LGTreeNode(id: "leaf4", title: "LGRatingBar.swift", systemImage: "doc.text"),
            ]),
        ]),
    ]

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

    var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            // 卡片 1：文本与搜索输入
            GalleryDemoCard(
                title: "文本与搜索输入",
                api: "LGSearchField · LGInput · LGSecureField · LGInputOTP · LGTextEditor",
                subtitle: "涵盖单行输入、搜索框、密码显隐、联想补全、标签录入、@ 提及、验证码与多行备注。"
            ) {
                LGForm(labelPosition: .leading(width: 96)) {
                    LGFormItem("搜索与输入", required: true) {
                        HStack(spacing: LG.Space.md) {
                            LGSearchField(placeholder: "搜索组件…", text: $searchText)
                            LGInput(placeholder: "带前缀与字数限制", text: $inputText, maxLength: 20, prefix: {
                                Image(systemName: "person").font(.system(size: 12))
                            })
                        }
                    }
                    LGFormItem("密码与联想") {
                        HStack(spacing: LG.Space.md) {
                            LGSecureField(placeholder: "输入密钥", text: $secretText)
                            LGAutocomplete(text: $autoText, suggestions: ["LiquidGlassUI", "LGScrollView", "LGDataTable", "LGRatingBar", "LGInstantTooltip"])
                        }
                    }
                    LGFormItem("标签与提及") {
                        HStack(alignment: .top, spacing: LG.Space.md) {
                            LGInputTag(tags: $tags)
                            LGMentionInput(text: $mentionText, candidates: ["云山", "碧岫", "青岚", "松风"])
                        }
                    }
                    LGFormItem("验证码 OTP") {
                        LGInputOTP(code: $otpCode, length: 6)
                    }
                    LGFormItem("多行备注") {
                        LGTextEditor(placeholder: "输入多行备注…", text: $notesText, minHeight: 72, maxLength: 140)
                    }
                }
            }

            // 卡片 2：下拉、级联与树形选择
            GalleryDemoCard(
                title: "下拉、级联与树形选择",
                api: "LGSelectField · LGCascader · LGTreeSelect · LGMultiSelect · LGSegmentedControl",
                subtitle: "适用于层级路径定位、搜索多选标签以及工具栏分段视图切换。"
            ) {
                LGForm(labelPosition: .leading(width: 96)) {
                    LGFormItem("下拉与级联") {
                        HStack(spacing: LG.Space.md) {
                            LGSelectField(options: [
                                .init(value: "aurora", label: "Aurora 玻璃", systemImage: "sparkles"),
                                .init(value: "panel", label: "Panel 雾面", systemImage: "rectangle"),
                                .init(value: "classic", label: "Classic 回退", systemImage: "square"),
                            ], selection: $selectedOption)
                            .frame(width: 185)

                            LGCascader(nodes: treeNodes, selectedPath: $cascaderPath)
                        }
                    }
                    LGFormItem("树形选择") {
                        HStack(spacing: LG.Space.md) {
                            LGTreeSelect(nodes: treeNodes, selectedID: $treeSelectSingle, placeholder: "单选树节点")
                            LGTreeSelect(nodes: treeNodes, selectedIDs: $treeSelectMulti, placeholder: "多选树节点")
                        }
                    }
                    LGFormItem("搜索多选") {
                        LGMultiSelect(
                            options: multiOptions,
                            selection: $selectedTags,
                            maxDisplayedTags: 3
                        )
                    }
                    LGFormItem("分段与切换组") {
                        VStack(alignment: .leading, spacing: LG.Space.sm) {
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
                    }
                }
            }

            // 卡片 3：开关、滑块与评分
            GalleryDemoCard(
                title: "开关、滑块与评分",
                api: "LGSwitch · LGCheckboxGroup · LGRangeSlider · LGRatingBar · LGColorPicker",
                subtitle: "布尔切换、多项/单项选择、数值步进、双端范围滑块、星级评分与色轮取色。"
            ) {
                LGForm(labelPosition: .leading(width: 96)) {
                    LGFormItem("基础切换") {
                        HStack(spacing: LG.Space.lg) {
                            LGSwitch(isOn: $toggleOn)
                            LGCheckbox(isOn: $checkboxOn)
                            LGStepper(value: $stepperValue, in: 0...50, unitSuffix: " px")
                            LGInputNumber(value: $numberValue, in: 0...10, step: 0.5, precision: 1, unit: "x")
                        }
                    }
                    LGFormItem("复选与单选") {
                        VStack(alignment: .leading, spacing: LG.Space.sm) {
                            LGCheckboxGroup(
                                options: [
                                    .init(id: "a", label: "玻璃表面"),
                                    .init(id: "b", label: "即时 Tips"),
                                    .init(id: "c", label: "深色模式", isDisabled: true),
                                ],
                                selection: $checkedGroup,
                                axis: .horizontal,
                                showsSelectAll: true
                            )
                            LGRadioGroup(options: [
                                .init(value: "calm", label: "柔和低饱和"),
                                .init(value: "balanced", label: "平衡通透"),
                                .init(value: "vivid", label: "鲜明对比"),
                            ], selection: $radioChoice, axis: .horizontal)
                        }
                    }
                    LGFormItem("范围、评分与取色") {
                        HStack(spacing: LG.Space.lg) {
                            LGRangeSlider(lowerValue: $rangeLow, upperValue: $rangeHigh, in: 0...100)
                                .frame(width: 220)
                            LGText("\(Int(rangeLow))–\(Int(rangeHigh))", style: .callout, tone: .secondary)
                            LGRatingBar(rating: rating) { rating = $0 }
                            LGColorPicker(selection: $pickedColor)
                        }
                    }
                }
            }

            // 卡片 4：日期、穿梭框与文件上传
            GalleryDemoCard(
                title: "日期、穿梭框与文件上传",
                api: "LGDatePicker · LGDateRangePicker · LGTimeInput · LGTransfer · LGUploadDropzone",
                subtitle: "涵盖单日/双月周期选择、分段时钟输入、双栏穿梭分配以及拖拽上传队列。"
            ) {
                LGForm(labelPosition: .leading(width: 96)) {
                    LGFormItem("日期与区间") {
                        HStack(spacing: LG.Space.md) {
                            LGDatePicker(date: $selectedDate, showsTime: true)
                            LGDateRangePicker(range: $dateRange)
                        }
                    }
                    LGFormItem("分段时钟") {
                        HStack(spacing: LG.Space.sm) {
                            LGTimeInput(value: $meetingTime, showsSeconds: true, uses24Hour: uses24HourTime)
                            LGToggleButton(isOn: $uses24HourTime, title: uses24HourTime ? "24 小时制" : "12 小时制", controlSize: .small)
                        }
                    }
                    LGFormItem("穿梭框") {
                        LGTransfer(
                            allItems: [
                                .init(id: "t1", title: "LGCard"),
                                .init(id: "t2", title: "LGScrollView"),
                                .init(id: "t3", title: "LGRatingBar"),
                                .init(id: "t4", title: "LGTooltip"),
                            ],
                            targetIDs: $transferTargets
                        )
                    }
                    LGFormItem("文件拖放上传") {
                        LGUploadDropzone(files: uploadedFiles, onDropURLs: { urls in
                            uploadedFiles.append(contentsOf: urls.map { LGUploadFileItem(name: $0.lastPathComponent) })
                        }, onRemoveFile: { file in
                            uploadedFiles.removeAll { $0.id == file.id }
                        })
                    }
                }
            }
        }
    }
}

// MARK: - 5. 数据与图表（分页器直接绑定真实数据集，无全局浮动遮挡）

private struct GalleryDataSection: View {
    let chartCurveStyle: LGChartCurveStyle
    let chartAxisPosition: LGChartAxisPosition
    let onOpenLightbox: (Int) -> Void

    @State private var componentCount: Double = 94
    @State private var testPassRate: Double = 100
    @State private var releaseTargetDate = Date().addingTimeInterval(3725)
    @State private var currentPage = 1
    @State private var pageSize = 6
    @State private var tableSelection: Set<String> = ["row-1", "row-3"]
    @State private var sortCol: String? = "name"
    @State private var sortAsc = true
    @State private var expandedTree: Set<String> = ["root"]
    @State private var selectedTree: String? = "leaf1"
    @State private var checkedTree: Set<String> = []
    @State private var expandedCollapse: Set<String> = ["c1"]
    @State private var disclosureExpanded = true

    @Environment(\.lgThemeTokens) private var theme

    private let catalogRows: [GalleryCatalogRow] = [
        .init(id: "row-1", name: "LGScrollView", category: "基础", platforms: "macOS / iOS", summary: "磨砂滚动条与下拉刷新容器"),
        .init(id: "row-2", name: "LGDataTable", category: "数据", platforms: "macOS / iOS", summary: "可排序、可整行悬停与多选的玻璃表格"),
        .init(id: "row-3", name: "LGInstantTooltip", category: "反馈", platforms: "macOS", summary: "主题化零延迟悬停提示"),
        .init(id: "row-4", name: "LGRangeSlider", category: "表单", platforms: "macOS / iOS", summary: "双滑块区间选择器"),
        .init(id: "row-5", name: "LGLineChart", category: "图表", platforms: "macOS / iOS", summary: "单调样条多序列折线图"),
        .init(id: "row-6", name: "LGAreaChart", category: "图表", platforms: "macOS / iOS", summary: "堆叠与置信带面积图"),
        .init(id: "row-7", name: "LGBarChart", category: "图表", platforms: "macOS / iOS", summary: "分组/堆叠纵横向柱状图"),
        .init(id: "row-8", name: "LGDonutChart", category: "图表", platforms: "macOS / iOS", summary: "环图与实心饼图交互切换"),
        .init(id: "row-9", name: "LGHeatMap", category: "图表", platforms: "macOS / iOS", summary: "单色明度阶梯热力矩阵"),
        .init(id: "row-10", name: "LGHistogram", category: "图表", platforms: "macOS / iOS", summary: "自动分箱直方图与核密度曲线"),
        .init(id: "row-11", name: "LGBoxPlot", category: "图表", platforms: "macOS / iOS", summary: "Tukey 四分位箱线图与离群点"),
        .init(id: "row-12", name: "LGWaterfallChart", category: "图表", platforms: "macOS / iOS", summary: "正负变动累计桥接瀑布图"),
        .init(id: "row-13", name: "LGStatisticCard", category: "指标", platforms: "macOS / iOS", summary: "光学玻璃滚动数字与趋势指标卡"),
        .init(id: "row-14", name: "LGGauge", category: "指标", platforms: "macOS / iOS", summary: "角渐变弧形与半圆指针仪表盘"),
        .init(id: "row-15", name: "LGActivityRings", category: "指标", platforms: "macOS / iOS", summary: "支持超 100% 环绕阴影的多层活动环"),
        .init(id: "row-16", name: "LGDateRangePicker", category: "表单", platforms: "macOS / iOS", summary: "双月日历区间与快捷预设选择器"),
        .init(id: "row-17", name: "LGTimeInput", category: "表单", platforms: "macOS / iOS", summary: "支持 12/24 小时制的分段时钟输入"),
        .init(id: "row-18", name: "LGCommandPalette", category: "导航", platforms: "macOS / iOS", summary: "⌘K 模糊搜索与最近记录命令面板"),
        .init(id: "row-19", name: "LGDock", category: "导航", platforms: "macOS", summary: "余弦波纹放大与角标悬浮程序坞"),
        .init(id: "row-20", name: "LGToastCenter", category: "反馈", platforms: "macOS / iOS", summary: "6 方位重复聚合堆栈通知中心"),
        .init(id: "row-21", name: "LGUndoStack", category: "反馈", platforms: "macOS / iOS", summary: "支持事务合并与 ⌘Z 快捷键的撤销栈"),
        .init(id: "row-22", name: "LGDisclosureCard", category: "数据", platforms: "macOS / iOS", summary: "全宽标题悬停与平滑折叠玻璃卡片"),
        .init(id: "row-23", name: "LGImageLightbox", category: "媒体", platforms: "macOS / iOS", summary: "支持缩放、旋转、平移与键盘切换灯箱"),
        .init(id: "row-24", name: "LGAppShell", category: "布局", platforms: "macOS / iOS", summary: "自动响应式折叠的三栏应用壳"),
    ]

    private let treeNodes = [
        LGTreeNode(id: "root", title: "LiquidGlassUI", systemImage: "shippingbox", children: [
            LGTreeNode(id: "core", title: "LiquidGlassCore", systemImage: "cube", children: [
                LGTreeNode(id: "leaf1", title: "LGColor.swift", systemImage: "doc.text"),
                LGTreeNode(id: "leaf2", title: "LGPalette.swift", systemImage: "doc.text"),
            ]),
            LGTreeNode(id: "ui", title: "LiquidGlassUI", systemImage: "sparkles", children: [
                LGTreeNode(id: "leaf3", title: "LGScrollView.swift", systemImage: "doc.text"),
                LGTreeNode(id: "leaf4", title: "LGRatingBar.swift", systemImage: "doc.text"),
            ]),
        ]),
    ]

    private var sortedRows: [GalleryCatalogRow] {
        guard let sortCol else { return catalogRows }
        return catalogRows.sorted { lhs, rhs in
            let comparison: ComparisonResult
            switch sortCol {
            case "name": comparison = lhs.name.localizedCompare(rhs.name)
            case "cat": comparison = lhs.category.localizedCompare(rhs.category)
            default: comparison = .orderedSame
            }
            return sortAsc ? (comparison == .orderedAscending) : (comparison == .orderedDescending)
        }
    }

    private var totalPages: Int {
        max(1, Int(ceil(Double(sortedRows.count) / Double(max(1, pageSize)))))
    }

    private var safePage: Int {
        min(max(1, currentPage), totalPages)
    }

    private var pagedRows: [GalleryCatalogRow] {
        let start = (safePage - 1) * pageSize
        let end = min(sortedRows.count, start + pageSize)
        guard start < end else { return [] }
        return Array(sortedRows[start..<end])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            // 1. 统计卡片与倒计时
            GalleryDemoCard(
                title: "统计指标与实时倒计时",
                api: "LGStatistic · LGCountdown",
                subtitle: "支持数值平滑滚动、尾点高光迷你趋势图、通透中性徽章与倒计时数字翻转。"
            ) {
                LGPillButton("模拟指标变化", systemImage: "waveform.path.ecg", tone: .accent) {
                    componentCount = componentCount > 105 ? 92 : componentCount + Double.random(in: 2...8).rounded()
                    testPassRate = testPassRate < 99.5 ? 100 : 99.4
                }
            } content: {
                HStack(spacing: LG.Space.md) {
                    LGStatistic(
                        title: "组件总数",
                        value: componentCount,
                        precision: 0,
                        suffix: "个",
                        trend: .up("+32"),
                        sparkline: [18, 28, 42, 62, 78, componentCount]
                    )
                    LGStatistic(
                        title: "测试通过率",
                        value: testPassRate,
                        precision: testPassRate == 100 ? 0 : 1,
                        suffix: "%",
                        trend: .flat("稳定运行"),
                        sparkline: [96, 98, 100, 100, testPassRate],
                        tint: theme.success
                    )
                    LGStatistic(
                        title: "外部依赖",
                        value: "0",
                        trend: .down("零依赖"),
                        sparkline: [4, 2, 1, 0, 0],
                        tint: theme.info
                    )
                    LGCountdown(title: "版本发布倒计时", targetDate: releaseTargetDate)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(LG.Space.md)
                        .lgCard(radius: LG.Radius.md)
                }
            }

            // 2. 12 类液态玻璃图表（默认显示「趋势与序列」，顶部可随时切换分类）
            GalleryChartsShowcase(
                curveStyle: chartCurveStyle,
                axisPosition: chartAxisPosition
            )

            // 3. 滚动指标、仪表盘、活动圆环、头像堆叠与高密度虚拟化数据网格
            GalleryKitDataDemo()

            // 4. 绑定真实分页数据集的数据表格 + 内嵌分页条
            GalleryDemoCard(
                title: "可排序可分页组件目录表",
                api: "LGDataTable · LGPaginationBar",
                subtitle: "点击任意行即可勾选（支持悬停高亮），底部分页条直接驱动当前页切片与每页条数。"
            ) {
                LGStatusChip(text: "已选中 \(tableSelection.count) / \(catalogRows.count)", tint: theme.accent, compact: true)
            } content: {
                let startIdx = (safePage - 1) * pageSize + 1
                let endIdx = min(sortedRows.count, safePage * pageSize)
                VStack(spacing: 0) {
                    LGDataTable(
                        rows: pagedRows,
                        columns: [
                            LGTableColumn(id: "name", title: "组件名", width: 170, isSortable: true) {
                                Text($0.name).font(LG.Font.callout.weight(.semibold))
                            },
                            LGTableColumn(id: "cat", title: "分类", width: 82, isSortable: true) {
                                LGStatusChip(text: $0.category, tint: theme.accent, compact: true)
                            },
                            LGTableColumn(id: "plat", title: "平台", width: 108) {
                                Text($0.platforms).font(LG.Font.caption).foregroundStyle(.secondary)
                            },
                            LGTableColumn(id: "summary", title: "能力说明") {
                                Text($0.summary).font(LG.Font.caption).foregroundStyle(.secondary).lineLimit(1)
                            },
                        ],
                        showsSelection: true,
                        selection: $tableSelection,
                        sortColumnID: $sortCol,
                        sortAscending: $sortAsc
                    )

                    LGPaginationBar(
                        page: safePage,
                        pageCount: totalPages,
                        rangeText: "第 \(startIdx)–\(endIdx) 项（共 \(sortedRows.count) 项）",
                        pageSize: $pageSize,
                        pageSizeOptions: [6, 12, 18],
                        totalCount: sortedRows.count,
                        showsJumper: true,
                        floating: false,
                        onPage: { currentPage = $0 }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
                    .padding(.top, LG.Space.sm)
                }
                .onChange(of: pageSize) { _, _ in
                    currentPage = 1
                }
            }

            // 5. 离线矢量画廊灯箱与轮播
            GalleryDemoCard(
                title: "轮播与离线图片灯箱画廊",
                api: "LGCarousel · LGImageLightbox",
                subtitle: "内置离线生成的光学矢量画作（无外网依赖），点击任意卡片即可全屏缩放、旋转与键盘切换。"
            ) {
                LGPillButton("打开灯箱预览", systemImage: "photo.on.rectangle.angled", tone: .accent) {
                    onOpenLightbox(0)
                }
            } content: {
                VStack(spacing: LG.Space.md) {
                    HStack(spacing: LG.Space.md) {
                        ForEach(Array(GalleryOfflineArtwork.specs.enumerated()), id: \.element.id) { idx, spec in
                            LGFocusButton(
                                cornerRadius: LG.Radius.md,
                                accessibilityText: "在灯箱中预览 \(spec.title)",
                                interaction: .card,
                                action: { onOpenLightbox(idx) }
                            ) { _ in
                                ZStack(alignment: .bottomLeading) {
                                    LinearGradient(
                                        colors: [spec.colors.0, spec.colors.1, spec.colors.2],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    Circle()
                                        .fill(Color.white.opacity(0.22))
                                        .frame(width: 72, height: 72)
                                        .offset(x: 110, y: -24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(spec.title)
                                            .font(LG.Font.callout.weight(.semibold))
                                            .foregroundStyle(.white)
                                        Text(spec.subtitle)
                                            .font(.system(size: 10))
                                            .foregroundStyle(.white.opacity(0.84))
                                            .lineLimit(1)
                                    }
                                    .padding(LG.Space.sm)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 92)
                                .clipShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
                            }
                        }
                    }

                    LGCarousel(items: [
                        GallerySlide(id: "s1", title: "双轨玻璃光学设计", subtitle: "内容表面受控渐变 · 悬浮胶囊原生折射", color: theme.accent),
                        GallerySlide(id: "s2", title: "统一 macOS & iOS", subtitle: "零外部依赖 · Swift 6.0 严格并发", color: theme.accentSecondary),
                        GallerySlide(id: "s3", title: "Web / 插件同步导出", subtitle: "lg-export-tokens 一键生成 JSON & CSS", color: theme.success),
                    ], height: 132) { slide in
                        ZStack {
                            LinearGradient(colors: [slide.color.opacity(0.42), slide.color.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            VStack(spacing: 6) {
                                LGText(slide.title, style: .title2)
                                LGText(slide.subtitle, style: .callout, tone: .secondary)
                            }
                        }
                    }
                }
            }

            // 6. 树形结构、时间轴、折叠卡片与手风琴
            GalleryDemoCard(
                title: "树形目录、时间轴与折叠面板",
                api: "LGTree · LGTimeline · LGDisclosureCard · LGCollapse",
                subtitle: "适用于文件树勾选、迭代里程碑以及带全宽标题悬停反馈的可展开面板。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    HStack(alignment: .top, spacing: LG.Space.md) {
                        LGTree(nodes: treeNodes, expandedIDs: $expandedTree, selectedID: $selectedTree, showsCheckboxes: true, checkedIDs: $checkedTree)
                            .padding(LG.Space.md)
                            .lgSubtleFill(radius: LG.Radius.md)
                        LGTimeline(items: [
                            .init(title: "LiquidGlassCore", detail: "纯 Foundation 色彩与状态机", timestamp: "阶段 1", tone: .success),
                            .init(title: "玻璃浮层与 Tips 融合", detail: "通透弹窗 + 主题化即时 Tips", timestamp: "阶段 2", tone: .info),
                            .init(title: "完整组件矩阵", detail: "12 类图表与全套无障碍交互体系", timestamp: "阶段 3", tone: .warning),
                        ])
                        .padding(LG.Space.md)
                        .lgSubtleFill(radius: LG.Radius.md)
                    }

                    LGDisclosureCard(
                        title: "全宽标题悬停折叠卡（LGDisclosureCard）",
                        subtitle: "悬停整行标题含右侧徽章区域均呈现统一高亮",
                        systemImage: "chevron.down.circle",
                        isExpanded: $disclosureExpanded,
                        accessory: {
                            LGStatusChip(text: disclosureExpanded ? "已展开" : "已收起", tint: theme.accent, compact: true)
                        }
                    ) {
                        LGDescriptions(items: [
                            .init(label: "悬停热区", value: "覆盖整行标题及右侧配件区"),
                            .init(label: "键盘导航", value: "支持焦点高亮与 Space/Enter 切换"),
                        ])
                    }

                    LGCollapse(items: [
                        .init(id: "c1", title: "手风琴折叠项 1", subtitle: "支持单选 Accordion 模式") {
                            LGDescriptions(items: [
                                .init(label: "仓库", value: "LiquidGlassUI", copyable: true),
                                .init(label: "协议", value: "MIT"),
                            ])
                        },
                        .init(id: "c2", title: "手风琴折叠项 2") {
                            LGText("支持平滑高度与透明度展开，并遵循系统减弱动态效果。", style: .caption, tone: .secondary)
                        },
                    ], expandedIDs: $expandedCollapse, accordion: true)
                }
            }
        }
    }
}

// MARK: - 6. 导航组件

private struct GalleryNavSection: View {
    let onOpenPalette: () -> Void
    let onNotify: (String, LGStatusTone) -> Void
    let onToast: (String, LGStatusTone) -> Void

    @State private var activeUnderlineTab = "tab1"
    @State private var activeHorizMenu = "m-home"
    @State private var activeVertMenu = "m-core-color"
    @State private var activeAnchor = "sec1"

    var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            GalleryDemoCard(
                title: "面包屑、步骤条与标签页",
                api: "LGBreadcrumb · LGSteps · LGTabs · LGDropdown · LGAnchor",
                subtitle: "层级路径导航、多步流程指示、可关闭标签页、玻璃下拉菜单与目录锚点。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.lg) {
                    LGBreadcrumb(items: [
                        .init(id: "home", title: "首页", systemImage: "house"),
                        .init(id: "kit", title: "组件库"),
                        .init(id: "nav", title: "导航"),
                        .init(id: "cur", title: "当前页"),
                    ]) { item in
                        onNotify("跳转至：\(item.title)", .info)
                    }

                    LGSteps(steps: [
                        .init(id: "1", title: "选择色盘", description: "16 套内置色系", status: .completed),
                        .init(id: "2", title: "配置密度", description: "紧凑 / 标准 / 宽松", status: .active),
                        .init(id: "3", title: "导出令牌", description: "JSON & CSS", status: .pending),
                    ])

                    LGTabs(
                        items: [
                            .init(id: "tab1", title: "下划线标签", systemImage: "text.alignleft"),
                            .init(id: "tab2", title: "可关闭标签", systemImage: "xmark.square"),
                            .init(id: "tab3", title: "卡片风格", systemImage: "rectangle"),
                        ],
                        selection: $activeUnderlineTab,
                        style: .underline,
                        closable: true,
                        onClose: { onNotify("请求关闭 \($0)", .warning) },
                        onAdd: { onNotify("点击新增标签", .info) }
                    )

                    HStack(spacing: LG.Space.lg) {
                        LGDropdown(items: [
                            .init(title: "复制链接", systemImage: "link", shortcut: "⌘C") {},
                            .init(title: "导出令牌", systemImage: "square.and.arrow.up", shortcut: "⌘E", showsDividerAfter: true) {},
                            .init(title: "删除项目", systemImage: "trash", isDestructive: true) {},
                        ]) {
                            LGPillButton("自定义下拉菜单", systemImage: "chevron.down", tone: .accent) {}
                        }

                        LGAnchor(sections: [
                            .init(id: "sec1", title: "1. 概览"),
                            .init(id: "sec2", title: "2. 样式"),
                            .init(id: "sec3", title: "3. 动效"),
                        ], activeID: $activeAnchor) { _ in }
                        .frame(width: 140)
                    }
                }
            }

            GalleryDemoCard(
                title: "横向与纵向独立菜单",
                api: "LGMenu",
                subtitle: "支持嵌套子菜单、角标计数、禁用态与横向/纵向自适应排布。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    LGMenu(
                        items: [
                            .init(id: "m-home", title: "首页", systemImage: "house"),
                            .init(id: "m-components", title: "组件", systemImage: "square.grid.2x2", badge: 3, children: [
                                .init(id: "m-comp-form", title: "表单控件", systemImage: "slider.horizontal.3"),
                                .init(id: "m-comp-chart", title: "数据图表", systemImage: "chart.xyaxis.line"),
                            ]),
                            .init(id: "m-tokens", title: "设计令牌", systemImage: "paintpalette"),
                            .init(id: "m-disabled", title: "即将上线", systemImage: "clock", isDisabled: true),
                        ],
                        activeID: $activeHorizMenu,
                        axis: .horizontal
                    )

                    LGMenu(
                        items: [
                            .init(id: "m-core", title: "核心层", systemImage: "cube", children: [
                                .init(id: "m-core-color", title: "色彩与色盘", systemImage: "circle.lefthalf.filled"),
                                .init(id: "m-core-metrics", title: "间距与圆角", systemImage: "ruler"),
                            ]),
                            .init(id: "m-surface", title: "玻璃表面", systemImage: "sparkles", badge: 5),
                        ],
                        activeID: $activeVertMenu,
                        axis: .vertical
                    )
                    .frame(width: 240)
                }
            }

            GalleryNavPatternsDemo(onOpenPalette: onOpenPalette, onToast: onToast)
        }
    }
}

// MARK: - 7. 反馈与弹层

private struct GalleryFeedbackSection: View {
    let toastManager: LGToastManager
    let toastCenter: LGToastCenter
    @Binding var toastPlacement: LGToastPlacement
    let messageManager: LGMessageManager
    let notificationManager: LGNotificationManager
    let onShowLoading: () -> Void
    let onShowDialog: () -> Void
    let onShowSheet: () -> Void
    let onShowConfirm: () -> Void
    let onShowDrawer: () -> Void
    let onShowTour: () -> Void

    @State private var progressValue: Double = 68

    var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            GalleryDemoCard(
                title: "行内提示条与全局弹层触发",
                api: "LGAlert · LGPopover · LGDialog · LGDrawer · LGTourOverlay",
                subtitle: "覆盖柔和/描边/实色三种提示条，以及气泡、模态框、抽屉与分步引导弹层。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    VStack(spacing: LG.Space.sm) {
                        LGAlert(title: "柔和信息提示", description: "支持关闭按钮与多行描述。", tone: .info, variant: .soft, closable: true)
                        LGAlert(title: "描边警告提示", description: "清晰的描边层级适合表单顶部。", tone: .warning, variant: .outlined)
                        LGAlert(title: "实色成功提示", description: "高对比度实色提示条。", tone: .success, variant: .filled)
                    }

                    LGSoftDivider()

                    LGFlowLayout(horizontalSpacing: LG.Space.sm, verticalSpacing: LG.Space.sm) {
                        LGPillButton("顶部消息", tone: .accent) { messageManager.post("顶部轻量消息胶囊", tone: .info) }
                        LGPillButton("角落通知", tone: .positive) {
                            notificationManager.post(title: "同步完成", body: "16 套色盘令牌已准备就绪，可直接导出使用。", tone: .success)
                        }
                        LGPillButton("底部提示条", tone: .accent) { toastManager.show("已保存设置", tone: .success, actionTitle: "撤销") {} }
                        LGPillButton("加载遮罩", tone: .neutral, action: onShowLoading)

                        LGPopconfirm(title: "确定移除该条目吗？", onConfirm: {
                            messageManager.post("已确认删除", tone: .danger)
                        }) {
                            LGPillButton("气泡确认", systemImage: "trash", tone: .danger) {}
                        }
                        LGPopover {
                            LGPillButton("玻璃浮层", systemImage: "bubble.left", tone: .accent) {}
                        } content: {
                            VStack(alignment: .leading, spacing: 6) {
                                LGText("声明式玻璃气泡", style: .headline)
                                LGText("适合放置迷你筛选器或快捷设置。", style: .caption, tone: .secondary)
                            }
                            .frame(width: 220)
                        }
                        LGPillButton("模态对话框", tone: .neutral, action: onShowDialog)
                        LGPillButton("结果页弹窗", tone: .neutral, action: onShowSheet)
                        LGPillButton("确认框", tone: .warning, action: onShowConfirm)
                        LGPillButton("右侧抽屉", tone: .neutral, action: onShowDrawer)
                        LGPillButton("分步引导", tone: .accent, action: onShowTour)
                    }
                }
            }

            GalleryDemoCard(
                title: "进度指示与骨架占位",
                api: "LGProgress · LGProgressRing · LGSkeleton",
                subtitle: "拖动滑块实时联动线形、环形与仪表型进度条，并展示基础骨架占位。"
            ) {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    HStack(spacing: LG.Space.xl) {
                        VStack(alignment: .leading, spacing: LG.Space.md) {
                            LGProgress(percentage: progressValue)
                            LGProgress(percentage: 100, status: .success)
                            LGProgress(percentage: 45, variant: .line(strokeWidth: 18, textInside: true), status: .warning)
                            LGProgress(percentage: 30, status: .exception)
                            LGGlassSlider(value: $progressValue, range: 0...100, step: 1, showsValueBubble: true)
                        }
                        .frame(maxWidth: .infinity)
                        LGProgress(percentage: progressValue, variant: .circle())
                        LGProgress(percentage: progressValue, variant: .dashboard())
                    }
                    LGSkeletonParagraph(lines: 3, showsAvatar: true)
                    HStack(spacing: LG.Space.md) {
                        LGSkeleton(height: 18).frame(maxWidth: 180)
                        LGSkeleton(height: 18).frame(maxWidth: 260)
                        Spacer()
                        LGProgressRing(progress: 0.72, size: 22)
                        LGProgressRing(progress: nil, size: 22)
                    }
                }
            }

            GalleryFeedbackPatternsDemo(toastCenter: toastCenter, toastPlacement: $toastPlacement)
            GalleryKitFeedbackDemo()
        }
    }
}
#else
@main
struct LiquidGlassGalleryStub {
    static func main() {}
}
#endif
