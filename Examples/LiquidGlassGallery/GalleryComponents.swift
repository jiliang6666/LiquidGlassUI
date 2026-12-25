import Foundation
import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

#if os(macOS)
import AppKit
#endif

// MARK: - Gallery API Badge & Demo Card

/// Monospaced API identifier pill helping beginners map visual demos directly to SwiftUI types.
public struct GalleryAPIBadge: View {
    public let text: String
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.colorScheme) private var scheme

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .font(.system(size: config.scaledFont(10.5), weight: .medium, design: .monospaced))
            .foregroundStyle(theme.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background {
                Capsule()
                    .fill(theme.accent.opacity(scheme == .dark ? 0.18 : 0.10))
                    .overlay {
                        Capsule()
                            .strokeBorder(theme.accent.opacity(scheme == .dark ? 0.32 : 0.20), lineWidth: config.borderWidth(0.55))
                    }
            }
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}

/// Consistent, airy showcase card displaying a Chinese title, monospaced API pill,
/// 1-line scenario description, optional header action, and generous content padding.
public struct GalleryDemoCard<Action: View, Content: View>: View {
    public let title: String
    public var api: String?
    public var subtitle: String?
    @ViewBuilder public var action: () -> Action
    @ViewBuilder public var content: () -> Content

    @Environment(\.lgComponentConfig) private var config

    public init(
        title: String,
        api: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder action: @escaping () -> Action,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.api = api
        self.subtitle = subtitle
        self.action = action
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: config.scaledSpace(LG.Space.md)) {
            HStack(alignment: .top, spacing: LG.Space.md) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center, spacing: LG.Space.sm) {
                        Text(title)
                            .font(.system(size: config.scaledFont(14.5), weight: .semibold, design: config.fontDesign))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        if let api, !api.isEmpty {
                            GalleryAPIBadge(api)
                        }
                    }
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: config.scaledFont(11.5), design: config.fontDesign))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: LG.Space.sm)
                action()
            }

            LGSoftDivider()

            content()
        }
        .padding(config.scaledSpace(LG.Space.lg))
        .frame(maxWidth: .infinity, alignment: .leading)
        .lgCard(radius: LG.Radius.lg)
    }
}

public extension GalleryDemoCard where Action == EmptyView {
    init(
        title: String,
        api: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(title: title, api: api, subtitle: subtitle, action: { EmptyView() }, content: content)
    }
}

// MARK: - Section Metadata

struct GallerySectionMeta: Sendable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String

    static func info(for id: String) -> GallerySectionMeta {
        switch id {
        case "appearance":
            return .init(
                id: "appearance",
                title: "外观与定制",
                subtitle: "16 套矿彩、撞色与淡雅浅色色盘，以及圆角密度与全局覆写",
                systemImage: "paintpalette"
            )
        case "motion":
            return .init(
                id: "motion",
                title: "基础与动效",
                subtitle: "阴影层级、异步防连点、惯性滑动确认、3D 翻转与可调分栏",
                systemImage: "sparkles"
            )
        case "forms":
            return .init(
                id: "forms",
                title: "表单组件",
                subtitle: "按场景分组的输入、选择器、开关滑块与日期文件控件",
                systemImage: "slider.horizontal.3"
            )
        case "data":
            return .init(
                id: "data",
                title: "数据与图表",
                subtitle: "12 类液态玻璃图表、动态仪表、可分页表格与离线画廊",
                systemImage: "chart.bar.xaxis"
            )
        case "nav":
            return .init(
                id: "nav",
                title: "导航组件",
                subtitle: "面包屑、步骤条、标签页、独立菜单、悬浮工具栏与程序坞",
                systemImage: "signpost.right"
            )
        case "feedback":
            return .init(
                id: "feedback",
                title: "反馈与弹层",
                subtitle: "警告提示、弹窗抽屉、防闪骨架、撤销栈与 6 方位通知中心",
                systemImage: "bell.badge"
            )
        default:
            return .init(
                id: "overview",
                title: "总览与快速上手",
                subtitle: "实时玻璃指标、3 步接入指南、材质体系与分类直达",
                systemImage: "sparkles.rectangle.stack"
            )
        }
    }
}

// MARK: - Floating Glass Window Header Bar

/// Sleek floating header bar showing the active section context plus instant global controls
/// (light/dark toggle, liquid glass toggle, 16-palette quick switcher popover, and ⌘K search).
struct GalleryHeaderBar: View {
    let activeSection: String
    let sidebarCollapsed: Bool
    let appearance: LGAppearanceStore
    let onOpenPalette: () -> Void
    let onNotify: (String, LGStatusTone) -> Void

    @State private var showQuickPalettes = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var sectionMeta: GallerySectionMeta {
        GallerySectionMeta.info(for: activeSection)
    }

    private var activePalette: LGPalette {
        LGPaletteCatalog.palette(id: appearance.active.preferences.paletteID)
            ?? LGPaletteCatalog.builtIn[0]
    }

    private var isGlassOn: Bool {
        appearance.active.preferences.dynamicGlass && LGAppearancePreferences.supportsDynamicGlass
    }

    private var isCurrentlyDark: Bool {
        switch appearance.active.mode {
        case .dark: true
        case .light: false
        case .system: colorScheme == .dark
        }
    }

    private func toggleColorMode() {
        let targetDark = !isCurrentlyDark
        var next = appearance.active
        next.mode = targetDark ? .dark : .light
        appearance.updateDraft(next)
        try? appearance.commitDraft()
        onNotify(targetDark ? "已切换为深色外观" : "已切换为浅色外观", .info)
    }

    private func toggleDynamicGlass() {
        guard LGAppearancePreferences.supportsDynamicGlass else { return }
        var next = appearance.active
        next.preferences.dynamicGlass.toggle()
        appearance.updateDraft(next)
        try? appearance.commitDraft()
        onNotify(next.preferences.dynamicGlass ? "已开启液态玻璃效果" : "已切换为兼容实底模式", .info)
    }

    private func selectPalette(_ palette: LGPalette) {
        var next = appearance.active
        next.preferences.paletteID = palette.id
        appearance.updateDraft(next)
        try? appearance.commitDraft()
        showQuickPalettes = false
        onNotify("已切换色盘：\(palette.name)", .success)
    }

    var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        HStack(spacing: LG.Space.md) {
            HStack(spacing: LG.Space.sm) {
                Image(systemName: sectionMeta.systemImage)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .frame(width: 30, height: 30)
                    .background(
                        theme.accent.opacity(theme.isDark ? 0.20 : 0.12),
                        in: RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text(sectionMeta.title)
                        .font(.system(size: config.scaledFont(14.5), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(sectionMeta.subtitle)
                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }

            Spacer(minLength: LG.Space.md)

            LGGlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    // 1. Light / Dark quick switch
                    LGIconButton(
                        systemImage: isCurrentlyDark ? "sun.max.fill" : "moon.stars.fill",
                        label: isCurrentlyDark ? "切换为浅色模式" : "切换为深色模式",
                        tooltip: isCurrentlyDark ? "切换为浅色模式" : "切换为深色模式",
                        tint: isCurrentlyDark ? theme.warning : theme.accent,
                        size: 30,
                        action: toggleColorMode
                    )
                    .lgFloatingGlass(in: Circle(), tone: .chrome, interactive: true)

                    // 2. Dynamic Liquid Glass quick toggle
                    LGPillButton(
                        isGlassOn ? "液态玻璃" : "兼容实底",
                        systemImage: isGlassOn ? "sparkles" : "square.stack.3d.down.right",
                        tone: isGlassOn ? .accent : .neutral,
                        action: toggleDynamicGlass
                    )
                    .disabled(!LGAppearancePreferences.supportsDynamicGlass)
                    .lgTooltip(
                        LGAppearancePreferences.supportsDynamicGlass
                            ? (isGlassOn ? "点击关闭液态玻璃，预览 macOS 14/15 兼容模式" : "点击开启 OS 26+ 液态玻璃光学效果")
                            : "当前系统不支持动态液态玻璃"
                    )

                    // 3. 16-palette quick switcher popover
                    LGFocusButton(
                        cornerRadius: 999,
                        accessibilityText: "快速切换色盘，当前为 \(activePalette.name)",
                        liftsOnHover: false,
                        scalesCornerRadius: false,
                        action: { showQuickPalettes.toggle() }
                    ) { hovered in
                        HStack(spacing: 6) {
                            HStack(spacing: -4) {
                                Circle()
                                    .fill(activePalette.primary.color)
                                    .frame(width: 11, height: 11)
                                    .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1) }
                                Circle()
                                    .fill(activePalette.secondary.color)
                                    .frame(width: 11, height: 11)
                                    .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1) }
                            }
                            Text(activePalette.name)
                                .font(.system(size: config.scaledFont(11.5), weight: .semibold, design: config.fontDesign))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            Capsule()
                                .fill(
                                    theme.isDark
                                        ? Color.white.opacity(hovered ? 0.16 : 0.10)
                                        : Color.white.opacity(hovered ? 0.78 : 0.56)
                                )
                                .overlay {
                                    Capsule()
                                        .strokeBorder(
                                            theme.isDark ? Color.white.opacity(0.22) : Color.white.opacity(0.84),
                                            lineWidth: config.borderWidth(0.6)
                                        )
                                }
                        }
                        .contentShape(Capsule())
                    }
                    .popover(isPresented: $showQuickPalettes, arrowEdge: .bottom) {
                        quickPalettePopover
                    }
                    .lgTooltip("在任意页面快速切换 16 套色盘")

                    // 4. ⌘K Search Components
                    LGPillButton("⌘K 搜索组件", systemImage: "magnifyingglass", tone: .accent, action: onOpenPalette)
                        .lgTooltip("打开全局命令面板快速搜索组件与演示")
                }
            }
        }
        .padding(.leading, sidebarCollapsed ? 32 : LG.Space.xl)
        .padding(.trailing, LG.Space.xl)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background {
            if usesGlass {
                LinearGradient(
                    colors: [
                        theme.windowBase.opacity(theme.isDark ? 0.34 : 0.42),
                        theme.windowBase.opacity(0.02),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)
            } else {
                theme.windowBase.opacity(0.86)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            LGSoftDivider()
        }
    }

    private var quickPalettePopover: some View {
        let columns = [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
        ]
        return VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack {
                LGText("快速换色（16 套色盘）", style: .headline)
                Spacer()
                LGStatusChip(text: activePalette.name, tint: theme.accent, compact: true)
            }
            LGText("点击即可在当前页面实时预览全部组件的色彩映射。", style: .caption, tone: .secondary)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(LGPaletteCatalog.all) { palette in
                        let isSelected = palette.id == activePalette.id
                        Button {
                            selectPalette(palette)
                        } label: {
                            HStack(spacing: 8) {
                                HStack(spacing: -3) {
                                    Circle()
                                        .fill(palette.primary.color)
                                        .frame(width: 14, height: 14)
                                        .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1) }
                                    Circle()
                                        .fill(palette.secondary.color)
                                        .frame(width: 14, height: 14)
                                        .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1) }
                                    if let comp = palette.companions.first {
                                        Circle()
                                            .fill(comp.color)
                                            .frame(width: 14, height: 14)
                                            .overlay { Circle().strokeBorder(theme.windowBase, lineWidth: 1) }
                                    }
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(palette.name)
                                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(palette.subtitle)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 2)
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 12))
                                        .foregroundStyle(theme.accent)
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            .background(
                                isSelected ? theme.selectionFill : Color.primary.opacity(theme.isDark ? 0.05 : 0.03),
                                in: RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? theme.accent.opacity(0.55) : theme.border.opacity(0.35),
                                        lineWidth: isSelected ? 1.2 : 0.6
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: 310)
        }
        .padding(LG.Space.md)
        .frame(width: 368)
        .lgPopoverBody()
    }
}

// MARK: - Offline-Safe Local Generated Artwork for Lightbox Demo

#if os(macOS)
struct GalleryArtworkSpec: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let colors: (Color, Color, Color)
    let cgColors: [(CGFloat, CGFloat, CGFloat)]
}

@MainActor
enum GalleryOfflineArtwork {
    static let specs: [GalleryArtworkSpec] = [
        .init(
            id: "aurora-qinglan",
            title: "青岚极光",
            subtitle: "离线生成矢量光学渐变 · 1200×800",
            colors: (
                Color(red: 0.08, green: 0.48, blue: 0.56),
                Color(red: 0.44, green: 0.34, blue: 0.72),
                Color(red: 0.88, green: 0.72, blue: 0.42)
            ),
            cgColors: [(0.08, 0.48, 0.56), (0.44, 0.34, 0.72), (0.88, 0.72, 0.42)]
        ),
        .init(
            id: "yunshan-snow",
            title: "云山积雪",
            subtitle: "离线生成多层折射光晕 · 1200×800",
            colors: (
                Color(red: 0.12, green: 0.27, blue: 0.48),
                Color(red: 0.36, green: 0.56, blue: 0.78),
                Color(red: 0.80, green: 0.90, blue: 0.94)
            ),
            cgColors: [(0.12, 0.27, 0.48), (0.36, 0.56, 0.78), (0.80, 0.90, 0.94)]
        ),
        .init(
            id: "canglan-gold",
            title: "苍澜炽金",
            subtitle: "离线生成液态玻璃球体 · 1200×800",
            colors: (
                Color(red: 0.10, green: 0.24, blue: 0.47),
                Color(red: 0.78, green: 0.48, blue: 0.12),
                Color(red: 0.24, green: 0.65, blue: 0.72)
            ),
            cgColors: [(0.10, 0.24, 0.47), (0.78, 0.48, 0.12), (0.24, 0.65, 0.72)]
        ),
    ]

    private static var cachedURLs: [URL]?

    /// Generates and caches crisp offline PNG files in the system temporary directory so
    /// `LGImageLightbox` loads instantaneously without any external network dependency.
    static func urls() -> [URL] {
        if let cachedURLs, cachedURLs.allSatisfy({ FileManager.default.fileExists(atPath: $0.path) }) {
            return cachedURLs
        }
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LiquidGlassGalleryArtwork", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        var output: [URL] = []
        for spec in specs {
            let fileURL = dir.appendingPathComponent("\(spec.id).png")
            if !FileManager.default.fileExists(atPath: fileURL.path) {
                renderPNG(spec: spec, to: fileURL)
            }
            output.append(fileURL)
        }
        cachedURLs = output
        return output
    }

    private static func renderPNG(spec: GalleryArtworkSpec, to url: URL) {
        let width = 1200
        let height = 800
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return }

        let c0 = CGColor(colorSpace: colorSpace, components: [spec.cgColors[0].0, spec.cgColors[0].1, spec.cgColors[0].2, 1.0])!
        let c1 = CGColor(colorSpace: colorSpace, components: [spec.cgColors[1].0, spec.cgColors[1].1, spec.cgColors[1].2, 1.0])!
        let c2 = CGColor(colorSpace: colorSpace, components: [spec.cgColors[2].0, spec.cgColors[2].1, spec.cgColors[2].2, 1.0])!

        if let bgGrad = CGGradient(colorsSpace: colorSpace, colors: [c0, c1, c2] as CFArray, locations: [0.0, 0.55, 1.0]) {
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: 0, y: CGFloat(height)),
                end: CGPoint(x: CGFloat(width), y: 0),
                options: []
            )
        }

        // Translucent optical orbs creating depth
        let orbs: [(CGPoint, CGFloat, CGColor)] = [
            (CGPoint(x: 310, y: 520), 260, CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.24])!),
            (CGPoint(x: 860, y: 290), 320, CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.18])!),
            (CGPoint(x: 610, y: 410), 170, CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.28])!),
        ]
        let clear = CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.0])!
        for (center, radius, glow) in orbs {
            if let rad = CGGradient(colorsSpace: colorSpace, colors: [glow, clear] as CFArray, locations: [0.0, 1.0]) {
                ctx.drawRadialGradient(rad, startCenter: center, startRadius: 10, endCenter: center, endRadius: radius, options: [])
            }
            ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.32])!)
            ctx.setLineWidth(2.0)
            ctx.strokeEllipse(in: CGRect(x: center.x - radius * 0.52, y: center.y - radius * 0.52, width: radius * 1.04, height: radius * 1.04))
        }

        // Subtle curved horizon ribbon
        ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.26])!)
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: -40, y: 220))
        ctx.addCurve(
            to: CGPoint(x: CGFloat(width) + 40, y: 560),
            control1: CGPoint(x: 420, y: 640),
            control2: CGPoint(x: 760, y: 120)
        )
        ctx.strokePath()

        guard let cgImage = ctx.makeImage() else { return }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        if let pngData = rep.representation(using: .png, properties: [:]) {
            try? pngData.write(to: url, options: .atomic)
        }
    }
}
#endif
