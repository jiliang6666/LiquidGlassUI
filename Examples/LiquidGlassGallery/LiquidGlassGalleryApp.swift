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

private struct GalleryRow: Identifiable {
    let id: String
    let name: String
    let category: String
    let platforms: String
}

private struct GallerySlide: Identifiable {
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
            .frame(minWidth: 1080, minHeight: 740)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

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

    @State private var activeSection = "appearance"
    @State private var sidebarCollapsed = false
    @State private var showBacktop = false

    // 全局图表与外观控制状态（在「外观与定制」调节，作用于下方所有分类）
    @State private var chartCurveStyle: LGChartCurveStyle = .monotone
    @State private var chartAxisPosition: LGChartAxisPosition = .trailing
    @State private var overrideTintKey: String = "default"
    @State private var overrideControlSize: LGControlSize?
    @State private var previewViewMode: String = "board"
    @State private var previewFormats: Set<String> = ["bold"]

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

    // Basic & Motion
    @State private var splitRatio: CGFloat = 0.48
    @State private var shakeTrigger = 0
    @State private var flipped = false

    // Form
    @State private var searchText = ""
    @State private var inputText = ""
    @State private var secretText = "secret-token-123"
    @State private var notesText = ""
    @State private var mentionText = ""
    @State private var autoText = ""
    @State private var otpCode = "12"
    @State private var tags = ["Swift 6.0", "macOS", "iOS"]
    @State private var selectedOption = "aurora"
    @State private var cascaderPath: [String] = []
    @State private var treeSelectSingle: String? = "leaf1"
    @State private var treeSelectMulti: Set<String> = ["leaf1"]
    @State private var selectedDate = Date()
    @State private var pickedColor = Color.blue
    @State private var toggleOn = true
    @State private var checkboxOn = true
    @State private var stepperValue = 12
    @State private var rangeLow: Double = 24
    @State private var rangeHigh: Double = 76
    @State private var rating: Double? = 4.5
    @State private var radioChoice = "balanced"
    @State private var transferTargets: Set<String> = ["t1"]
    @State private var uploadedFiles: [LGUploadFileItem] = [
        .init(name: "DesignTokens.json", progress: 1.0, status: .success),
        .init(name: "PreviewAssets.zip", progress: 0.62, status: .info),
    ]

    // Data & Nav
    @State private var currentPage = 1
    @State private var pageSize = 20
    @State private var tableSelection: Set<String> = []
    @State private var sortCol: String? = "name"
    @State private var sortAsc = true
    @State private var activeUnderlineTab = "tab1"
    @State private var activeHorizMenu = "m-home"
    @State private var activeVertMenu = "m-core-color"
    @State private var expandedTree: Set<String> = ["root"]
    @State private var selectedTree: String? = "leaf1"
    @State private var checkedTree: Set<String> = []
    @State private var expandedCollapse: Set<String> = ["c1"]
    @State private var activeAnchor = "sec1"
    @State private var disclosureExpanded = true
    @State private var showWatermark = false
    @State private var fontScaleDraft: Double = 1.0
    @State private var numberValue: Double = 2.5
    @State private var checkedGroup: Set<String> = ["a"]
    @State private var progressValue: Double = 68

    // Feedback
    @State private var showConfirm = false
    @State private var showDialog = false
    @State private var showDrawer = false
    @State private var showLoading = false
    @State private var showTour = false
    @State private var showSheet = false
    @State private var showLightbox = false
    @State private var lightboxIndex = 0
    @State private var showGlobalPalette = false
    @State private var globalPaletteRecents = LGCommandRecents()

    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.lgThemeTokens) private var theme

    private let sampleRows = [
        GalleryRow(id: "1", name: "LGScrollView", category: "基础", platforms: "macOS / iOS"),
        GalleryRow(id: "2", name: "LGDataTable", category: "数据", platforms: "macOS / iOS"),
        GalleryRow(id: "3", name: "LGInstantTooltip", category: "反馈", platforms: "macOS"),
        GalleryRow(id: "4", name: "LGRangeSlider", category: "表单", platforms: "macOS / iOS"),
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

    private var primaryItems: [LGSidebarItem] {
        [
            .init(id: "appearance", title: "外观与定制", systemImage: "paintpalette", isSelected: activeSection == "appearance") { activeSection = "appearance" },
            .init(id: "overview", title: "总览与排版", systemImage: "textformat", isSelected: activeSection == "overview") { activeSection = "overview" },
            .init(id: "motion", title: "基础与动效", systemImage: "sparkles", isSelected: activeSection == "motion") { activeSection = "motion" },
            .init(id: "forms", title: "表单组件", systemImage: "slider.horizontal.3", isSelected: activeSection == "forms") { activeSection = "forms" },
            .init(id: "data", title: "数据与图表", systemImage: "chart.bar.xaxis", isSelected: activeSection == "data") { activeSection = "data" },
            .init(id: "nav", title: "导航组件", systemImage: "signpost.right", isSelected: activeSection == "nav") { activeSection = "nav" },
            .init(id: "feedback", title: "反馈与弹层", systemImage: "bell.badge", isSelected: activeSection == "feedback") { activeSection = "feedback" },
        ]
    }

    private var globalPaletteItems: [LGCommandItem] {
        [
            .init(id: "nav.appearance", title: "外观与定制", subtitle: "色盘、透明度、圆角、密度、动效、子树覆写与图表全局设置", category: "导航", systemImage: "paintpalette", keywords: ["theme", "palette", "color", "外观", "定制", "色盘"]) { activeSection = "appearance" },
            .init(id: "nav.overview", title: "总览与排版", subtitle: "字体规范、液态玻璃材质变体与响应式三栏应用壳", category: "导航", systemImage: "textformat", keywords: ["overview", "font", "glass", "layout", "总览", "排版"]) { activeSection = "overview" },
            .init(id: "nav.motion", title: "基础与动效", subtitle: "阴影层级、异步防连点按钮、惯性滑动确认与微动效", category: "导航", systemImage: "sparkles", keywords: ["motion", "slide", "action", "动效", "滑动"]) { activeSection = "motion" },
            .init(id: "nav.forms", title: "表单组件", subtitle: "输入框、多选、双月日期区间、分段时钟与选择器", category: "导航", systemImage: "slider.horizontal.3", keywords: ["form", "input", "slider", "表单", "日期", "时钟"]) { activeSection = "forms" },
            .init(id: "nav.data", title: "数据与图表", subtitle: "12 类液态玻璃图表、仪表盘、活动圆环与高密度数据网格", category: "导航", systemImage: "chart.bar.xaxis", keywords: ["chart", "graph", "data", "grid", "图表", "数据", "表格"]) { activeSection = "data" },
            .init(id: "nav.nav", title: "导航组件", subtitle: "悬浮玻璃工具栏、程序坞、命令面板、菜单与分页", category: "导航", systemImage: "signpost.right", keywords: ["nav", "toolbar", "dock", "menu", "导航", "工具栏"]) { activeSection = "nav" },
            .init(id: "nav.feedback", title: "反馈与弹层", subtitle: "6 方位堆栈通知、悬停卡片、撤销栈、空态与防闪骨架", category: "导航", systemImage: "bell.badge", keywords: ["toast", "tip", "undo", "skeleton", "反馈", "通知"]) { activeSection = "feedback" },
            .init(id: "act.dialog", title: "打开玻璃对话框", subtitle: "弹出模态对话框示例", category: "演示", systemImage: "macwindow", shortcutHint: "⌘D") { showDialog = true },
            .init(id: "act.drawer", title: "打开右侧抽屉", subtitle: "从右侧滑入抽屉面板", category: "演示", systemImage: "sidebar.right") { showDrawer = true },
            .init(id: "act.tour", title: "启动分步引导", subtitle: "展示组件库漫游指引", category: "演示", systemImage: "flag") { showTour = true },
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
                    ScrollViewReader { proxy in
                        LGScrollView(
                            refreshTitle: "下拉或点击刷新",
                            onRefresh: {
                                try? await Task.sleep(for: .milliseconds(900))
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
                                case "appearance": appearanceSection
                                case "motion": motionSection
                                case "forms": formsSection
                                case "data": dataSection
                                case "nav": navSection
                                case "feedback": feedbackSection
                                default: overviewSection
                                }
                            }
                            .padding(.horizontal, LG.Space.xl)
                            .padding(.top, 42)
                            .padding(.bottom, 88)
                        }
                        .overlay(alignment: .bottomTrailing) {
                            LGBacktop(scrollOffset: showBacktop ? 200 : 0, threshold: 160) {
                                withAnimation(LG.Motion.panel) {
                                    proxy.scrollTo("lg.top", anchor: .top)
                                }
                            }
                            .padding(.trailing, LG.Space.xl)
                            .padding(.bottom, activeSection == "data" ? 76 : LG.Space.xl)
                        }
                    }

                    if activeSection == "data" {
                        LGPaginationBar(
                            page: currentPage,
                            pageCount: 12,
                            rangeText: "第 \((currentPage - 1) * pageSize + 1)–\(currentPage * pageSize) 项",
                            pageSize: $pageSize,
                            totalCount: 240,
                            showsJumper: true,
                            floating: true,
                            onPage: { currentPage = $0 }
                        )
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
            placeholder: "搜索组件分区或快捷演示…",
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
                    .init(title: "设计令牌同步", detail: "14 套矿彩与撞色色盘", timestamp: "10:00", tone: .success),
                    .init(title: "组件库升级", detail: "补齐 60+ 通用组件", timestamp: "10:35", tone: .info),
                ])
            }
        }
        .overlay {
            LGTourOverlay(isPresented: $showTour, steps: [
                .init(title: "欢迎体验 LiquidGlassUI", description: "左侧边栏涵盖全部 7 大类组件，支持折叠并显示主题化即时 Tooltip。"),
                .init(title: "全局自定义", description: "在「外观与定制」中可实时调节圆角、密度、动效、字体与滚动条显示方式。"),
                .init(title: "顶部刷新与滚动条", description: "当前主视图已内置 LGScrollView，支持自定义磨砂滚动条与下拉刷新指示。"),
            ])
        }
        .overlay {
            LGImageLightbox(
                urls: [
                    URL(string: "https://picsum.photos/id/1018/1200/800")!,
                    URL(string: "https://picsum.photos/id/1015/1200/800")!,
                    URL(string: "https://picsum.photos/id/1043/1200/800")!,
                ],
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

    // MARK: - Sections

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            HStack(alignment: .top) {
                LGSectionHeading(
                    eyebrow: "液态玻璃组件库",
                    title: "通用液态玻璃组件库",
                    subtitle: "覆盖 90+ 常用与进阶组件，顶部「外观与定制」统一控制全局主题、形态、覆写与图表样式。"
                )
                LGRefreshHeader(progress: 0.72, prompt: "顶部刷新", onManualRefresh: {
                    messageManager.post("手动刷新触发成功", tone: .success)
                })
            }

            // 液态玻璃材质变体与半高/全高面板表面
            GalleryGlassSurfacesDemo()

            // 字体与排版规范
            VStack(alignment: .leading, spacing: LG.Space.sm) {
                LGSectionHeader(title: "字体与排版规范", systemImage: "textformat.size")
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
                            messageManager.post("点击了设计规范链接", tone: .info)
                        }
                    }
                }
            }
            .padding(LG.Space.lg)
            .lgCard()

            // 布局原语与响应式三栏应用壳
            GalleryLayoutShellDemo()
        }
    }

    private func elevationTitle(_ level: LGElevation) -> String {
        switch level {
        case .flat: "平面"
        case .hairline: "发丝描边"
        case .raised: "轻浮卡片"
        case .floating: "悬浮浮层"
        case .glow: "柔光高举"
        }
    }

    private var motionSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.xl) {
            LGSectionTitle(title: "基础层级与微动效")

            HStack(spacing: LG.Space.md) {
                ForEach(LGElevation.allCases, id: \.self) { level in
                    LGText(elevationTitle(level), style: .callout)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, LG.Space.lg)
                        .lgPanelGlass(radius: LG.Radius.md)
                        .lgElevation(level, cornerRadius: LG.Radius.md)
                }
            }

            // 异步防连点按钮与惯性滑动确认
            GalleryActionPhysicsDemo { msg, tone in
                toastCenter.post(msg, tone: tone)
            }

            HStack(spacing: LG.Space.md) {
                LGPillButton("触发 Shake 抖动", tone: .warning) { shakeTrigger += 1 }
                    .lgShake(trigger: shakeTrigger)
                LGPillButton("按压弹性反馈", tone: .accent) {}
                    .lgPressBounce()
                LGPillButton("翻转卡片", tone: .positive) { flipped.toggle() }
                LGCopyButton("https://github.com/jiliang6666/LiquidGlassUI", showsLabel: true)
            }

            HStack(spacing: LG.Space.lg) {
                LGFlipCard(isFlipped: $flipped) {
                    VStack {
                        LGIcon("sparkles", size: .xl, style: .well())
                        LGText("正面 · 3D 视差卡片", style: .headline)
                    }
                    .frame(width: 220, height: 110)
                    .lgCard()
                    .lgParallaxTilt()
                } back: {
                    VStack {
                        LGIcon("checkmark.seal.fill", size: .xl, tint: theme.success, style: .circle)
                        LGText("背面 · 状态已翻转", style: .headline)
                    }
                    .frame(width: 220, height: 110)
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
                    .frame(height: 82)
                }
                .frame(maxWidth: .infinity)
            }
            .lgAnimatedAppear()
        }
    }

    private var formsSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            LGSectionTitle(title: "完整表单组件")

            LGForm(labelPosition: .leading(width: 110)) {
                LGFormItem("搜索与输入", required: true) {
                    HStack(spacing: LG.Space.md) {
                        LGSearchField(placeholder: "搜索组件…", text: $searchText)
                        LGInput(placeholder: "带前缀与字数限制", text: $inputText, maxLength: 20, prefix: {
                            Image(systemName: "person").font(.system(size: 12))
                        })
                    }
                }
                LGFormItem("下拉与级联") {
                    HStack(spacing: LG.Space.md) {
                        LGSelectField(options: [
                            .init(value: "aurora", label: "Aurora 玻璃", systemImage: "sparkles"),
                            .init(value: "panel", label: "Panel 雾面", systemImage: "rectangle"),
                            .init(value: "classic", label: "Classic 回退", systemImage: "square"),
                        ], selection: $selectedOption)
                        .frame(width: 180)

                        LGCascader(nodes: treeNodes, selectedPath: $cascaderPath)
                    }
                }
                LGFormItem("树形下拉选择") {
                    HStack(spacing: LG.Space.md) {
                        LGTreeSelect(nodes: treeNodes, selectedID: $treeSelectSingle, placeholder: "单选树节点")
                        LGTreeSelect(nodes: treeNodes, selectedIDs: $treeSelectMulti, placeholder: "多选树节点")
                    }
                }
                LGFormItem("基础选择与评分") {
                    HStack(spacing: LG.Space.lg) {
                        LGSwitch(isOn: $toggleOn)
                        LGCheckbox(isOn: $checkboxOn)
                        LGStepper(value: $stepperValue, in: 0...50, unitSuffix: " px")
                        LGRatingBar(rating: rating) { rating = $0 }
                    }
                }
                LGFormItem("范围与颜色") {
                    HStack(spacing: LG.Space.lg) {
                        LGRangeSlider(lowerValue: $rangeLow, upperValue: $rangeHigh, in: 0...100)
                            .frame(width: 220)
                        LGText("\(Int(rangeLow))–\(Int(rangeHigh))", style: .callout, tone: .secondary)
                        LGColorPicker(selection: $pickedColor)
                        LGDatePicker(date: $selectedDate, showsTime: true)
                    }
                }
                LGFormItem("数字输入与复选组") {
                    HStack(alignment: .top, spacing: LG.Space.xl) {
                        LGInputNumber(value: $numberValue, in: 0...10, step: 0.5, precision: 1, unit: "x")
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
                    }
                }
                LGFormItem("验证码 OTP") {
                    LGInputOTP(code: $otpCode, length: 6)
                }
                LGFormItem("密码与建议") {
                    HStack(spacing: LG.Space.md) {
                        LGSecureField(placeholder: "输入密钥", text: $secretText)
                        LGAutocomplete(text: $autoText, suggestions: ["LiquidGlassUI", "LGScrollView", "LGDataTable", "LGRatingBar", "LGInstantTooltip"])
                    }
                }
                LGFormItem("标签输入") {
                    LGInputTag(tags: $tags)
                }
                LGFormItem("@ 提及输入") {
                    LGMentionInput(text: $mentionText, candidates: ["云山", "碧岫", "青岚", "松风"])
                }
                LGFormItem("单选与备注") {
                    VStack(alignment: .leading, spacing: LG.Space.sm) {
                        LGRadioGroup(options: [
                            .init(value: "calm", label: "柔和低饱和"),
                            .init(value: "balanced", label: "平衡通透"),
                            .init(value: "vivid", label: "鲜明对比"),
                        ], selection: $radioChoice, axis: .horizontal)
                        LGTextEditor(placeholder: "输入多行备注…", text: $notesText, minHeight: 72, maxLength: 140)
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
            .padding(LG.Space.lg)
            .lgCard()

            // 进阶选择、双月区间与分段时钟控件
            GalleryKitFormsDemo()
        }
    }

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            HStack(alignment: .center) {
                LGSectionTitle(title: "数据与图表", count: 240)
                Spacer()
                LGPillButton("打开图片灯箱", systemImage: "photo.on.rectangle.angled", tone: .accent) {
                    lightboxIndex = 0
                    showLightbox = true
                }
            }

            HStack(spacing: LG.Space.md) {
                LGStatistic(title: "组件总数", value: "90+", suffix: "个", trend: .up("+32"), sparkline: [18, 28, 42, 62, 78, 92])
                LGStatistic(title: "测试通过率", value: "100", suffix: "%", trend: .flat("稳定"), sparkline: [96, 98, 100, 100, 100], tint: theme.success)
                LGStatistic(title: "外部依赖", value: "0", trend: .down("零依赖"), sparkline: [4, 2, 1, 0, 0], tint: theme.info)
                LGCountdown(title: "示例倒计时", targetDate: Date().addingTimeInterval(3725))
                    .padding(LG.Space.md)
                    .lgCard(radius: LG.Radius.md)
            }

            // 12 类液态玻璃图表（曲线/Y 轴/风格由顶部「外观与定制」统一控制）
            GalleryChartsShowcase(
                curveStyle: chartCurveStyle,
                axisPosition: chartAxisPosition
            )

            // 滚动指标、仪表盘、活动圆环、头像堆叠与高密度虚拟化数据网格
            GalleryKitDataDemo()

            LGCarousel(items: [
                GallerySlide(id: "s1", title: "双轨玻璃光学设计", subtitle: "内容表面受控渐变 · 悬浮胶囊原生折射", color: theme.accent),
                GallerySlide(id: "s2", title: "统一 macOS & iOS", subtitle: "零外部依赖 · Swift 6.0 严格并发", color: theme.accentSecondary),
                GallerySlide(id: "s3", title: "Web / 插件同步导出", subtitle: "lg-export-tokens 一键生成 JSON & CSS", color: theme.success),
            ], height: 140) { slide in
                ZStack {
                    LinearGradient(colors: [slide.color.opacity(0.42), slide.color.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    VStack(spacing: 6) {
                        LGText(slide.title, style: .title2)
                        LGText(slide.subtitle, style: .callout, tone: .secondary)
                    }
                }
            }

            LGDataTable(
                rows: sampleRows,
                columns: [
                    LGTableColumn(id: "name", title: "组件名", isSortable: true) { Text($0.name).font(LG.Font.callout.weight(.medium)) },
                    LGTableColumn(id: "cat", title: "分类", width: 100, isSortable: true) { LGStatusChip(text: $0.category, tint: theme.accent, compact: true) },
                    LGTableColumn(id: "plat", title: "平台", width: 120) { Text($0.platforms).foregroundStyle(.secondary) },
                ],
                showsSelection: true,
                selection: $tableSelection,
                sortColumnID: $sortCol,
                sortAscending: $sortAsc
            )

            HStack(alignment: .top, spacing: LG.Space.md) {
                LGTree(nodes: treeNodes, expandedIDs: $expandedTree, selectedID: $selectedTree, showsCheckboxes: true, checkedIDs: $checkedTree)
                    .padding(LG.Space.md)
                    .lgCard(radius: LG.Radius.md)
                LGTimeline(items: [
                    .init(title: "LiquidGlassCore", detail: "纯 Foundation 色彩与状态机", timestamp: "阶段 1", tone: .success),
                    .init(title: "玻璃浮层与 Tips 融合", detail: "通透弹窗 + 主题化即时 Tips", timestamp: "阶段 2", tone: .info),
                    .init(title: "完整组件矩阵", detail: "对齐五大设计规范与全栈交互体系", timestamp: "阶段 3", tone: .warning),
                ])
                .padding(LG.Space.md)
                .lgCard(radius: LG.Radius.md)
            }

            LGCollapse(items: [
                .init(id: "c1", title: "折叠面板 1", subtitle: "支持单选 Accordion 模式") {
                    LGDescriptions(items: [
                        .init(label: "仓库", value: "LiquidGlassUI", copyable: true),
                        .init(label: "协议", value: "MIT"),
                    ])
                },
                .init(id: "c2", title: "折叠面板 2") {
                    LGText("支持平滑高度与透明度展开，并遵循系统减弱动态效果。", style: .caption, tone: .secondary)
                },
            ], expandedIDs: $expandedCollapse, accordion: true)
        }
    }

    private var navSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            LGSectionTitle(title: "导航组件")

            VStack(alignment: .leading, spacing: LG.Space.lg) {
                LGBreadcrumb(items: [
                    .init(id: "home", title: "首页", systemImage: "house"),
                    .init(id: "kit", title: "组件库"),
                    .init(id: "nav", title: "导航"),
                    .init(id: "cur", title: "当前页"),
                ]) { item in
                    messageManager.post("跳转至：\(item.title)", tone: .info)
                }

                LGSteps(steps: [
                    .init(id: "1", title: "选择色盘", description: "14 套内置色系", status: .completed),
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
                    onClose: { messageManager.post("请求关闭 \($0)", tone: .warning) },
                    onAdd: { messageManager.post("点击新增标签", tone: .info) }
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

                LGDivider(lineStyle: .dashed, label: "独立菜单组件 LGMenu（横向 / 纵向）")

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
            .padding(LG.Space.lg)
            .lgCard()

            // 悬浮工具栏、滚动边缘渐隐、程序坞与命令面板
            GalleryNavPatternsDemo(
                onOpenPalette: { showGlobalPalette = true },
                onToast: { msg, tone in toastCenter.post(msg, tone: tone) }
            )
        }
    }

    private var feedbackSection: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            LGSectionTitle(title: "反馈与弹层组件")

            VStack(spacing: LG.Space.sm) {
                LGAlert(title: "柔和信息提示", description: "支持关闭按钮与多行描述。", tone: .info, variant: .soft, closable: true)
                LGAlert(title: "描边警告提示", description: "清晰的描边层级适合表单顶部。", tone: .warning, variant: .outlined)
                LGAlert(title: "实色成功提示", description: "高对比度实色提示条。", tone: .success, variant: .filled)
            }

            HStack(spacing: LG.Space.sm) {
                LGPillButton("顶部消息", tone: .accent) { messageManager.post("顶部轻量消息胶囊", tone: .info) }
                LGPillButton("角落通知", tone: .positive) {
                    notificationManager.post(title: "同步完成", body: "14 套色盘令牌已准备就绪，可直接导出使用。", tone: .success)
                }
                LGPillButton("底部提示条", tone: .accent) { toastManager.show("已保存设置", tone: .success, actionTitle: "撤销") {} }
                LGPillButton("加载遮罩", tone: .neutral) {
                    showLoading = true
                    Task {
                        try? await Task.sleep(for: .seconds(1.4))
                        showLoading = false
                    }
                }
            }

            HStack(spacing: LG.Space.sm) {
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
                LGPillButton("模态对话框", tone: .neutral) { showDialog = true }
                LGPillButton("结果页弹窗", tone: .neutral) { showSheet = true }
                LGPillButton("确认框", tone: .warning) { showConfirm = true }
                LGPillButton("抽屉", tone: .neutral) { showDrawer = true }
                LGPillButton("分步引导", tone: .accent) { showTour = true }
            }

            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSectionHeader(title: "进度条组件", systemImage: "chart.bar.fill")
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
            }
            .padding(LG.Space.md)
            .lgCard(radius: LG.Radius.md)

            HStack(spacing: LG.Space.md) {
                LGSkeleton(height: 18).frame(maxWidth: 180)
                LGSkeleton(height: 18).frame(maxWidth: 260)
                Spacer()
                LGProgressRing(progress: 0.72, size: 22)
                LGProgressRing(progress: nil, size: 22)
            }

            // 悬停预览卡、情境提示、撤销栈与 6 方位增强堆栈通知
            GalleryFeedbackPatternsDemo(toastCenter: toastCenter, toastPlacement: $toastPlacement)

            // 分级空状态与 300 毫秒防闪烁骨架组
            GalleryKitFeedbackDemo()
        }
    }

    private var appearanceSection: some View {
        let binding = Binding<LGAppearanceSelection>(
            get: { appearance.active },
            set: { next in appearance.updateDraft(next) }
        )
        return VStack(alignment: .leading, spacing: LG.Space.xl) {
            HStack(alignment: .top) {
                LGSectionHeading(
                    eyebrow: "全局控制中心",
                    title: "外观与全局组件定制",
                    subtitle: "此处的所有调节项均实时生效并作用于下方全部分类（总览、动效、表单、数据与图表、导航、反馈）。"
                )
                Spacer()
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
                    messageManager.post("已恢复全局默认配置", tone: .info)
                }
            }

            // 1. 全局组件形态、密度、动效与排版调节
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSectionHeader(title: "全局形态、密度、动效与排版（控制下方全部分类）", systemImage: "wand.and.stars")

                let glassEnabled = appearance.active.preferences.dynamicGlass && LGAppearancePreferences.supportsDynamicGlass
                let glassBinding = Binding<Bool>(
                    get: { glassEnabled },
                    set: { next in
                        guard LGAppearancePreferences.supportsDynamicGlass else { return }
                        var updated = appearance.active
                        updated.preferences.dynamicGlass = next
                        appearance.updateDraft(updated)
                        try? appearance.commitDraft()
                    }
                )

                HStack(spacing: LG.Space.md) {
                    LGIcon(
                        glassEnabled ? "sparkles" : "square.stack.3d.down.right",
                        size: .md,
                        tint: glassEnabled ? theme.accent : .secondary,
                        style: .well()
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: LG.Space.xs) {
                            LGText("液态玻璃效果", style: .headline)
                            LGStatusChip(
                                text: glassEnabled ? "已开启 · OS 26+" : "已关闭 · 兼容 macOS 14/15",
                                tint: glassEnabled ? theme.accent : theme.warning,
                                compact: true
                            )
                        }
                        LGText(
                            glassEnabled
                                ? "开启时窗口、卡片、控件、弹窗与图表呈现液态玻璃光学效果；关闭可预览低版本 macOS 回退样式。"
                                : "已全局关闭液态玻璃（含动态模糊材质、玻璃折射与玻璃图表样式），所有组件已切换为兼容实底/描边回退。",
                            style: .caption,
                            tone: .secondary
                        )
                    }
                    Spacer(minLength: LG.Space.md)
                    LGSwitch(isOn: glassBinding)
                        .disabled(!LGAppearancePreferences.supportsDynamicGlass)
                        .accessibilityLabel("液态玻璃效果")
                }
                .padding(.horizontal, LG.Space.md)
                .padding(.vertical, LG.Space.sm + 2)
                .lgSubtleFill(radius: LG.Radius.md)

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
                        .frame(width: 150)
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
                        .frame(width: 150)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        LGText("阴影强度 \(Int((componentConfig.shadowIntensity * 100).rounded()))%", style: .caption, tone: .secondary)
                        LGGlassSlider(value: $componentConfig.shadowIntensity, range: 0...1.8)
                            .frame(width: 150)
                    }
                }
            }
            .padding(LG.Space.lg)
            .lgCard()

            // 2. 全局控件尺寸/色调覆写与图表全局显示设置
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSectionHeader(title: "控件覆写与数据图表全局控制", systemImage: "slider.horizontal.below.square.filled.and.square")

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

                // 实时效果预览条
                LGSimpleGrid(minItemWidth: 240, spacing: .md) {
                    LGStatisticCard(
                        label: "全局样式实时预览",
                        value: 128_450.50,
                        precision: 2,
                        prefix: "¥",
                        trend: .up(14.2),
                        caption: "上方所有调节均同步作用于下方 6 个组件分类。",
                        systemImage: "sparkles"
                    )
                    .lgOverrides { $0.glassElevation = true }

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
                    .lgCard(radius: LG.Radius.md)
                }
            }
            .padding(LG.Space.lg)
            .lgCard()

            // 3. 主题外观、14 套内置色系、动态玻璃通透度与自定义色
            LGAppearanceSettingsPanel(
                selection: binding,
                systemColorScheme: systemScheme,
                customColorSlots: appearance.customColorDescriptors,
                onChange: { try? appearance.commitDraft() }
            )
        }
    }
}
#else
@main
struct LiquidGlassGalleryStub {
    static func main() {}
}
#endif
