import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

// MARK: - 1. 玻璃材质变体与面板表面（嵌入「总览与快速上手」）

public struct GalleryGlassSurfacesDemo: View {
    @State private var sheetDetent: LGSheetDetent = .half
    @State private var clearDimsBackdrop = true
    @State private var tintedBudget = LGTintedBudget(limit: 3)
    @Environment(\.lgThemeTokens) private var theme

    public init() {}

    public var body: some View {
        GalleryDemoCard(
            title: "液态玻璃材质变体与面板表面",
            api: "LGGlassVariant · LGSheetSurface",
            subtitle: "对比标准玻璃、通透玻璃与着色主操作，并体验半高透底与全高实色面板的平滑切换。"
        ) {
            HStack(spacing: LG.Space.sm) {
                LGPillButton(clearDimsBackdrop ? "关闭通透压暗" : "开启通透压暗", tone: .neutral) {
                    clearDimsBackdrop.toggle()
                }
                LGPillButton(sheetDetent.isFullHeight ? "切回半高玻璃" : "展开全高实色", tone: .accent) {
                    sheetDetent = sheetDetent.isFullHeight ? .half : .full
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                ZStack {
                    LinearGradient(
                        colors: [theme.accent.opacity(0.65), theme.accentSecondary.opacity(0.55), theme.success.opacity(0.45)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: LG.Radius.lg, style: .continuous))

                    HStack(spacing: LG.Space.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            LGText("标准玻璃", style: .headline)
                            LGText("自适应通透玻璃，适合工具栏与浮层。", style: .caption, tone: .secondary)
                        }
                        .padding(LG.Space.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lgGlass(.regular, cornerRadius: 16, interactive: true)

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("通透玻璃", style: .headline, tone: clearDimsBackdrop ? .inverse : .primary)
                            LGText(clearDimsBackdrop ? "带 35% 压暗层，确保亮底可读。" : "无压暗层纯通透玻璃。", style: .caption, tone: clearDimsBackdrop ? .inverse : .secondary)
                        }
                        .padding(LG.Space.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lgGlass(.clear(dimsBackdrop: clearDimsBackdrop), cornerRadius: 16, interactive: true)

                        VStack(alignment: .leading, spacing: 4) {
                            LGText("染色主按钮", style: .headline)
                            LGText("主动作着色玻璃（活跃 \(tintedBudget.activeCount)/\(tintedBudget.limit)）。", style: .caption, tone: .secondary)
                        }
                        .padding(LG.Space.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lgGlass(.tinted(theme.accent, intensity: 0.24), cornerRadius: 16, interactive: true)
                    }
                    .padding(LG.Space.lg)
                }
                .frame(minHeight: 118)
                .lgTintedBudget(tintedBudget)

                VStack(alignment: .leading, spacing: 6) {
                    LGText(sheetDetent.isFullHeight ? "全高面板（实色一层表面）" : "半高面板（内缩液态玻璃）", style: .headline)
                    LGText("半高态浮于内容之上并左右内缩透出底层上下文；展开至全高时平滑切换为高可读性实色表面。", style: .caption, tone: .secondary)
                }
                .padding(LG.Space.md)
                .lgSheetSurface(detent: sheetDetent, cornerRadius: 20)
            }
        }
    }
}

// MARK: - 2. 异步防连点与惯性滑动确认（嵌入「基础与动效」）

public struct GalleryActionPhysicsDemo: View {
    public var onToast: (String, LGStatusTone) -> Void
    @State private var actionShouldFail = false
    @State private var slideCount = 0
    @Environment(\.lgThemeTokens) private var theme

    public init(onToast: @escaping (String, LGStatusTone) -> Void) {
        self.onToast = onToast
    }

    public var body: some View {
        GalleryDemoCard(
            title: "异步防连点动作与惯性滑动确认",
            api: "LGActionButton · LGSlideToConfirm",
            subtitle: "内置最短态维持与防重复提交，高危操作支持滑动惯性触发与旁白无障碍确认。"
        ) {
            HStack(spacing: LG.Space.sm) {
                LGText("模拟失败", style: .caption, tone: .secondary)
                LGSwitch(isOn: $actionShouldFail, size: .small)
                    .accessibilityLabel("模拟异步操作失败")
            }
        } content: {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                HStack(spacing: LG.Space.md) {
                    LGActionButton(
                        "提交部署",
                        systemImage: "paperplane.fill",
                        pendingTitle: "部署中…",
                        successTitle: "已上线",
                        failureTitle: "部署失败",
                        minimumPendingDuration: .milliseconds(700),
                        glassVariant: .tinted(theme.accent, intensity: 0.28)
                    ) {
                        try await Task.sleep(for: .milliseconds(750))
                        if actionShouldFail {
                            throw NSError(domain: "Gallery", code: 1)
                        }
                        onToast("部署流水线已完成", .success)
                    }

                    LGActionButton(
                        "快速校验",
                        systemImage: "checkmark.shield",
                        controlSize: .regular,
                        glassVariant: .regular
                    ) {
                        try await Task.sleep(for: .milliseconds(450))
                        onToast("令牌校验通过", .info)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    LGSlideToConfirm(
                        title: "滑动以清空缓存（支持甩动与旁白双击）",
                        pendingTitle: "正在清理…",
                        confirmedTitle: "缓存已清空",
                        systemImage: "trash",
                        tint: theme.danger,
                        resetsAfter: .seconds(1.8)
                    ) {
                        try await Task.sleep(for: .milliseconds(600))
                        slideCount += 1
                        onToast("第 \(slideCount) 次缓存清理已完成", .warning)
                    }
                    LGText("累计触发 \(slideCount) 次", style: .caption, tone: .secondary)
                }
            }
        }
    }
}

// MARK: - 3. 悬浮工具栏、程序坞与命令面板（嵌入「导航组件」）

public struct GalleryNavPatternsDemo: View {
    public var onOpenPalette: () -> Void
    public var onToast: (String, LGStatusTone) -> Void

    @State private var toolbarBold = true
    @State private var toolbarItalic = false
    @State private var showExtraToolbarButton = true
    @State private var toolbarMode = "edit"
    @State private var activeDockID = "finder"
    @State private var mailUnread = 4

    @Environment(\.lgThemeTokens) private var theme

    public init(
        onOpenPalette: @escaping () -> Void,
        onToast: @escaping (String, LGStatusTone) -> Void
    ) {
        self.onOpenPalette = onOpenPalette
        self.onToast = onToast
    }

    private var dockItems: [LGDockItem] {
        [
            LGDockItem(id: "finder", title: "访达", systemImage: "macwindow", tint: theme.accent, isActive: activeDockID == "finder") {
                activeDockID = "finder"
            },
            LGDockItem(id: "mail", title: "邮件", systemImage: "envelope.fill", tint: theme.info, isActive: activeDockID == "mail", badgeCount: mailUnread) {
                activeDockID = "mail"
                mailUnread = max(0, mailUnread - 1)
            },
            LGDockItem(id: "canvas", title: "画布", systemImage: "sparkles", tint: theme.accentSecondary, isActive: activeDockID == "canvas") {
                activeDockID = "canvas"
            },
            LGDockItem(id: "terminal", title: "终端", systemImage: "terminal.fill", tint: theme.success, isActive: activeDockID == "terminal") {
                activeDockID = "terminal"
            },
            LGDockItem(id: "settings", title: "设置", systemImage: "gearshape.fill", tint: theme.warning, isActive: activeDockID == "settings") {
                activeDockID = "settings"
            },
        ]
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            GalleryDemoCard(
                title: "悬浮玻璃工具栏与滚动边缘渐隐",
                api: "LGToolbar · lgScrollEdgeFade",
                subtitle: "滚动列表经过顶栏下方时柔和渐隐，隐藏工具按钮时自动收拢不留空洞。"
            ) {
                HStack(spacing: LG.Space.sm) {
                    LGText("显示附加项", style: .caption, tone: .secondary)
                    LGSwitch(isOn: $showExtraToolbarButton, size: .small)
                        .accessibilityLabel("显示工具栏附加项")
                }
            } content: {
                ZStack(alignment: .top) {
                    ScrollView {
                        VStack(spacing: LG.Space.xs) {
                            ForEach(1...8, id: \.self) { row in
                                HStack {
                                    LGText("滚动内容行 #\(row)", style: .callout)
                                    Spacer()
                                    LGText("滚动至顶部悬浮栏下方时柔和渐隐", style: .caption, tone: .secondary)
                                }
                                .padding(.horizontal, LG.Space.md)
                                .padding(.vertical, 8)
                                .lgPanelGlass(radius: 10)
                            }
                        }
                        .padding(.top, 56)
                        .padding(.bottom, 12)
                    }
                    .frame(height: 176)
                    .lgScrollEdgeFade(edges: [.top, .bottom], length: 34)

                    LGToolbar(placement: .floating) {
                        LGToolbarGroup(style: .iconOnly) {
                            LGToolbarButton("加粗", systemImage: "bold", isActive: toolbarBold) {
                                toolbarBold.toggle()
                            }
                            LGToolbarButton("斜体", systemImage: "italic", isActive: toolbarItalic) {
                                toolbarItalic.toggle()
                            }
                            LGToolbarButton("高亮", systemImage: "highlighter", isVisible: showExtraToolbarButton) {
                                onToast("已应用文本高亮", .info)
                            }
                        }
                        LGToolbarSpacer.flexible
                        LGToolbarGroup(style: .labelOnly) {
                            LGToolbarButton("编辑", systemImage: "pencil", isActive: toolbarMode == "edit") { toolbarMode = "edit" }
                            LGToolbarButton("预览", systemImage: "eye", isActive: toolbarMode == "preview") { toolbarMode = "preview" }
                        }
                    }
                    .padding(.top, 6)
                }
            }

            GalleryDemoCard(
                title: "余弦放大程序坞与 ⌘K 命令面板",
                api: "LGDock · LGCommandPalette",
                subtitle: "指针划过体验余弦波纹放大与角标状态，支持模糊搜索与键盘直达。"
            ) {
                LGPillButton("打开命令面板 (⌘K)", systemImage: "magnifyingglass", tone: .accent) {
                    onOpenPalette()
                }
            } content: {
                HStack {
                    Spacer()
                    LGDock(items: dockItems)
                    Spacer()
                }
                .padding(.vertical, LG.Space.sm)
            }
        }
    }
}

// MARK: - 4. 悬停预览卡、情境提示、撤销栈与增强堆栈通知（嵌入「反馈与弹层」）

public struct GalleryFeedbackPatternsDemo: View {
    public let toastCenter: LGToastCenter
    @Binding public var toastPlacement: LGToastPlacement

    @State private var tipStore = LGTipStore()
    @State private var undoStack = LGUndoStack(initial: "初始设计稿 v1", capacity: 20)
    @State private var undoEditCounter = 1
    @State private var showUndoToast = false
    @State private var undoToastMessage = ""

    @Environment(\.lgThemeTokens) private var theme

    public init(toastCenter: LGToastCenter, toastPlacement: Binding<LGToastPlacement>) {
        self.toastCenter = toastCenter
        _toastPlacement = toastPlacement
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            GalleryDemoCard(
                title: "悬停预览卡、情境提示与撤销栈",
                api: "LGHoverCard · LGTip · LGUndoStack",
                subtitle: "适合资料卡片预览、一次性功能引导以及带 ⌘Z / ⇧⌘Z 快捷键的事务撤销。"
            ) {
                LGPillButton("重置提示条", systemImage: "arrow.counterclockwise", tone: .neutral) {
                    tipStore.resetTips()
                }
            } content: {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    LGHoverCard {
                        HStack(spacing: 6) {
                            Image(systemName: "person.crop.circle.fill")
                                .foregroundStyle(theme.accent)
                            LGText("悬停查看设计系统资料卡", style: .callout)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .lgPanelGlass(radius: 10)
                    } content: {
                        VStack(alignment: .leading, spacing: 6) {
                            LGText("液态玻璃组件库", style: .headline)
                            LGText("零外部依赖，跨桌面与移动端自适应，内置 16 套色系与完整无障碍降级。", style: .caption, tone: .secondary)
                            HStack(spacing: 8) {
                                LGStatusChip(text: "严格并发", tint: theme.accent, compact: true)
                                LGStatusChip(text: "跨端一致", tint: theme.success, compact: true)
                            }
                        }
                        .frame(width: 240, alignment: .leading)
                    }

                    LGTip(
                        id: "gallery.tip.palette",
                        title: "小提示：随时使用 ⌘K 快速跳转",
                        message: "在任意页面按下 ⌘K 可模糊搜索分区或快捷操作，支持键盘上下键与回车直达。",
                        systemImage: "lightbulb.max.fill",
                        actionTitle: "知道了",
                        action: {
                            toastCenter.info("已记录提示完成状态")
                        },
                        store: tipStore
                    )

                    LGSoftDivider()

                    VStack(alignment: .leading, spacing: LG.Space.sm) {
                        HStack(spacing: LG.Space.md) {
                            LGText("当前草稿：\(undoStack.current)", style: .callout)
                            Spacer()
                            LGPillButton("记录新修改", systemImage: "pencil", tone: .accent) {
                                undoEditCounter += 1
                                undoStack.record("设计稿 v\(undoEditCounter)", label: "版本 \(undoEditCounter)")
                                undoToastMessage = "已更新至设计稿 v\(undoEditCounter)"
                                showUndoToast = true
                            }
                            LGPillButton("撤销 (⌘Z)", systemImage: "arrow.uturn.backward", tone: .neutral) {
                                _ = undoStack.undo()
                            }
                            .disabled(!undoStack.canUndo)
                            LGPillButton("重做 (⇧⌘Z)", systemImage: "arrow.uturn.forward", tone: .neutral) {
                                _ = undoStack.redo()
                            }
                            .disabled(!undoStack.canRedo)
                        }

                        if showUndoToast {
                            LGUndoToast(
                                message: undoToastMessage,
                                duration: 5.0,
                                onUndo: {
                                    _ = undoStack.undo()
                                    showUndoToast = false
                                    toastCenter.info("已撤销最近一次修改")
                                },
                                onDismiss: {
                                    showUndoToast = false
                                }
                            )
                        }
                    }
                    .lgUndoShortcuts(
                        onUndo: { _ = undoStack.undo() },
                        onRedo: { _ = undoStack.redo() }
                    )
                }
            }

            GalleryDemoCard(
                title: "6 方位堆栈通知中心",
                api: "LGToastCenter",
                subtitle: "支持 6 个锚点位置、悬停暂停倒计时、同键重复聚合 (×N) 与最大队列限流。"
            ) {
                LGPillButton("清空全部", systemImage: "xmark.circle", tone: .neutral) {
                    toastCenter.dismissAll()
                }
            } content: {
                VStack(alignment: .leading, spacing: LG.Space.md) {
                    LGSegmentedTabs(
                        items: [
                            .init(id: LGToastPlacement.topLeading.rawValue, title: "左上"),
                            .init(id: LGToastPlacement.topCenter.rawValue, title: "顶部居中"),
                            .init(id: LGToastPlacement.topTrailing.rawValue, title: "右上"),
                            .init(id: LGToastPlacement.bottomLeading.rawValue, title: "左下"),
                            .init(id: LGToastPlacement.bottomCenter.rawValue, title: "底部居中"),
                            .init(id: LGToastPlacement.bottomTrailing.rawValue, title: "右下"),
                        ],
                        selectedID: toastPlacement.rawValue,
                        sizing: .intrinsic(horizontalPadding: 9),
                        height: 26,
                        usesOuterGlassShell: false
                    ) { id in
                        if let placement = LGToastPlacement(rawValue: id) {
                            toastPlacement = placement
                        }
                    }

                    HStack(spacing: LG.Space.sm) {
                        LGPillButton("连点测试重复聚合 (×N)", systemImage: "square.stack.3d.up", tone: .accent) {
                            toastCenter.post(
                                "云端同步已完成",
                                message: "相同合并键自动聚合计数而不刷屏。",
                                tone: .success,
                                coalesceKey: "demo.sync"
                            )
                        }
                        LGPillButton("推送 4 条测队列限流", systemImage: "tray.full", tone: .warning) {
                            toastCenter.info("任务 #1 已开始")
                            toastCenter.success("任务 #2 已完成")
                            toastCenter.warning("任务 #3 磁盘空间偏低")
                            toastCenter.post("任务 #4 连接超时", tone: .danger, actionTitle: "重试") {
                                toastCenter.success("已重新发起连接")
                            }
                        }
                    }
                }
            }
        }
    }
}
