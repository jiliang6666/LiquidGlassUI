import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

// MARK: - 1. 玻璃材质变体与面板表面（嵌入「总览与排版」）

public struct GalleryGlassSurfacesDemo: View {
    @State private var sheetDetent: LGSheetDetent = .half
    @State private var clearDimsBackdrop = true
    @State private var tintedBudget = LGTintedBudget(limit: 3)
    @Environment(\.lgThemeTokens) private var theme

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            LGSectionHeader(title: "液态玻璃材质变体与半高/全高面板表面", systemImage: "sparkles.rectangle.stack")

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
                        LGText("主动作着色玻璃（当前活跃 \(tintedBudget.activeCount)/\(tintedBudget.limit)）。", style: .caption, tone: .secondary)
                    }
                    .padding(LG.Space.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lgGlass(.tinted(theme.accent, intensity: 0.24), cornerRadius: 16, interactive: true)
                }
                .padding(LG.Space.lg)
            }
            .frame(minHeight: 118)
            .lgTintedBudget(tintedBudget)

            HStack(spacing: LG.Space.md) {
                LGPillButton(clearDimsBackdrop ? "关闭通透压暗层" : "开启通透压暗层", tone: .neutral) {
                    clearDimsBackdrop.toggle()
                }
                LGPillButton(sheetDetent.isFullHeight ? "切回半高玻璃面板" : "展开至全高实色面板", tone: .accent) {
                    sheetDetent = sheetDetent.isFullHeight ? .half : .full
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                LGText(sheetDetent.isFullHeight ? "全高面板（实色一层表面）" : "半高面板（内缩液态玻璃）", style: .headline)
                LGText("半高态浮于内容之上并左右内缩透出底层上下文；展开至全高时平滑切换为高可读性实色表面。", style: .caption, tone: .secondary)
            }
            .padding(LG.Space.md)
            .lgSheetSurface(detent: sheetDetent, cornerRadius: 24)
        }
        .padding(LG.Space.lg)
        .lgCard()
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
        VStack(alignment: .leading, spacing: LG.Space.md) {
            LGSectionHeader(title: "异步防连点动作与惯性滑动确认", systemImage: "hand.tap")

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

                Toggle("模拟失败", isOn: $actionShouldFail)
                    .toggleStyle(.switch)
                    .font(LG.Font.caption)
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
        .padding(LG.Space.lg)
        .lgCard()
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
            // 悬浮工具栏与滚动边缘渐隐
            VStack(alignment: .leading, spacing: LG.Space.md) {
                HStack {
                    LGSectionHeader(title: "悬浮玻璃工具栏与滚动边缘渐隐", systemImage: "menubar.rectangle")
                    Spacer()
                    Toggle("显示附加项（隐藏时不留空洞）", isOn: $showExtraToolbarButton)
                        .toggleStyle(.switch)
                        .font(LG.Font.caption)
                }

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
            .padding(LG.Space.lg)
            .lgCard()

            // 余弦放大程序坞 + ⌘K 命令面板入口
            VStack(alignment: .leading, spacing: LG.Space.md) {
                HStack {
                    LGSectionHeader(title: "余弦放大悬浮程序坞与 ⌘K 模糊命令面板", systemImage: "dock.rectangle")
                    Spacer()
                    LGPillButton("打开命令面板 (⌘K)", systemImage: "magnifyingglass", tone: .accent) {
                        onOpenPalette()
                    }
                }
                LGText("移动指针划过下方程序坞图标体验余弦波纹放大与点击弹跳；减弱动效模式下自动降级为无缩放态。", style: .caption, tone: .secondary)
                HStack {
                    Spacer()
                    LGDock(items: dockItems)
                    Spacer()
                }
                .padding(.vertical, LG.Space.sm)
            }
            .padding(LG.Space.lg)
            .lgCard()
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
            // 悬停预览卡、情境提示与撤销栈
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSectionHeader(title: "悬停预览卡、一次性情境提示与撤销栈", systemImage: "sparkles")

                HStack(spacing: LG.Space.lg) {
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
                            LGText("零外部依赖，跨桌面与移动端自适应，内置 14 套色系与完整无障碍降级。", style: .caption, tone: .secondary)
                            HStack(spacing: 8) {
                                LGStatusChip(text: "严格并发", tint: theme.accent, compact: true)
                                LGStatusChip(text: "跨端一致", tint: theme.success, compact: true)
                            }
                        }
                        .frame(width: 240, alignment: .leading)
                    }

                    Spacer()

                    LGPillButton("重置提示条", systemImage: "arrow.counterclockwise", tone: .neutral) {
                        tipStore.resetTips()
                    }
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

                Divider().opacity(0.3)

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
            .padding(LG.Space.lg)
            .lgCard()

            // 增强版 6 方位堆栈通知中心
            VStack(alignment: .leading, spacing: LG.Space.md) {
                LGSectionHeader(title: "增强版 6 方位堆栈通知中心（悬停暂停 + 重复聚合）", systemImage: "bell.badge.waveform")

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
                    LGPillButton("清空全部", systemImage: "xmark.circle", tone: .neutral) {
                        toastCenter.dismissAll()
                    }
                }
            }
            .padding(LG.Space.lg)
            .lgCard()
        }
    }
}
