# LiquidGlassUI

一套**零外部依赖**的跨端液态玻璃（Liquid Glass）设计系统与组件库，同时提供 **Swift Package（macOS 14+ / iOS 17+，Swift 6.0 严格并发）** 与 **React 19 网页版（`web/`，TypeScript + Vite + 原生 CSS Variables）**，共用同一份设计令牌。

> **在线互动组件库（GitHub Pages）**：[https://jiliang6666.github.io/LiquidGlassUI/](https://jiliang6666.github.io/LiquidGlassUI/)  
> *（仓库推送到 `main` 并在 GitHub `Settings → Pages` 选择 `GitHub Actions` 后，`.github/workflows/pages.yml` 会自动构建并发布 React 交互演示页。）*

- **零第三方依赖**：Swift 端仅依赖 `Foundation`、`SwiftUI` 与原生平台框架；React 端仅依赖 `react` / `react-dom`，零额外 UI / CSS / 图标 / 图表框架依赖。
- **双轨玻璃架构**：光学内容卡片避免滥用重模糊材质；悬浮控件在 macOS 26+ / iOS 26+ 自动启用原生 `.glassEffect(...)`，低版本、关闭液态玻璃开关或「减少透明度」模式自动平滑降级为高对比度主题底板。
- **对比度保障的色彩系统**：内置 **14 套**矿彩与现代撞色组合色系（19 项语义色角色），支持宿主自定义色系与业务语义色槽，内置 O(1) WCAG 对比度自动校正。
- **开箱即用双语本地化**：默认简体中文（`zh-Hans`），内置 `en` 英文词条（209 项词条 1:1 对齐）。
- **跨端 Token 同步**：附带 `lg-export-tokens` CLI，可一键导出 `tokens.json` 与 `liquid-glass.css` 供 React 版与 HTML 插件复用。

---

## 组件展示与视觉预览

### macOS 原生 SwiftUI（`LiquidGlassGallery`）

| 液态玻璃模式（OS 26+ 效果） | 低版本兼容回退（关闭液态玻璃） |
| :---: | :---: |
| ![macOS 液态玻璃模式总览](docs/screenshots/gallery-overview.png) | ![macOS 低版本实底回退效果](docs/screenshots/gallery-classic-fallback.png) |

### React 19 网页版（`web/` · GitHub Pages 组件页）

| 浅色模式 · 14 套色系（苍澜炽金） | 深色模式 · 撞色主题（珊瑚海盐） |
| :---: | :---: |
| ![React 浅色模式与 14 套色系](docs/screenshots/web-appearance-light.png) | ![React 深色模式珊瑚海盐色系](docs/screenshots/web-appearance-dark.png) |

| 表单与输入控件 | 数据展示与 12 类液态玻璃图表 |
| :---: | :---: |
| ![React 表单与输入控件](docs/screenshots/web-forms.png) | ![React 数据展示与图表](docs/screenshots/web-charts.png) |

| 导航栏与高斯放大程序坞（Dock） | 反馈弹层与 `×3` 聚合通知 |
| :---: | :---: |
| ![React 导航与程序坞](docs/screenshots/web-navigation-dock.png) | ![React 反馈弹层与聚合通知](docs/screenshots/web-feedback-toast.png) |

<p align="center">
  <img src="docs/screenshots/web-mobile.png" alt="React 移动端自适应效果 (390×844)" width="260" /><br />
  <sub>React 网页版移动端自适应（<code>390×844</code>）：侧栏自动收起为抽屉导航，全分类零横向溢出</sub>
</p>

---

## 目录

- [组件展示与视觉预览](#组件展示与视觉预览)
- [1. 环境要求与模块结构](#1-环境要求与模块结构)
- [2. 安装与依赖引入](#2-安装与依赖引入)
- [3. 快速开始（5 分钟接入）](#3-快速开始5-分钟接入)
- [4. 外观状态、持久化与高版本保护](#4-外观状态持久化与高版本保护)
- [5. 集成外观设置面板](#5-集成外观设置面板)
- [6. 色彩系统：14 套内置色系与自定义扩展](#6-色彩系统14-套内置色系与自定义扩展)
- [7. 双轨玻璃架构与空间层级规范](#7-双轨玻璃架构与空间层级规范)
- [8. 全局与局部定制](#8-全局与局部定制)
- [9. 核心交互模式接入示例](#9-核心交互模式接入示例)
- [10. 12 类图表与多图联动](#10-12-类图表与多图联动)
- [11. 平台适配与无障碍](#11-平台适配与无障碍)
- [12. 多语言本地化](#12-多语言本地化)
- [13. 组件全景清单](#13-组件全景清单)
- [14. React 网页版组件库与 GitHub Pages 部署](#14-react-网页版组件库与-github-pages-部署)
- [15. Web / HTML 插件 Token 导出](#15-web--html-插件-token-导出)
- [16. 性能设计要点与实测基准](#16-性能设计要点与实测基准)
- [17. 常见问题排查（FAQ）](#17-常见问题排查faq)
- [18. 本地开发、测试与预览](#18-本地开发测试与预览)
- [19. 许可证](#19-许可证)

---

## 1. 环境要求与模块结构

- **Swift Tools Version**：`6.0`（默认开启严格并发检查）
- **最低系统版本**：`macOS 14.0+` / `iOS 17.0+`
- **原生动态玻璃支持**：`macOS 26.0+` / `iOS 26.0+`（低版本自动回退为高对比度光学底板）
- **默认语言**：`zh-Hans`

| Target / 产物 | 依赖 | 说明与适用场景 |
|---|---|---|
| `LiquidGlassCore` | 仅 `Foundation` | 色彩数学（`LGColor`：3/4/6/8 位 Hex 解析、线性 sRGB 混色、WCAG 对比度、O(1) 对比度自动调色、OKLab 感知距离）、14 套内置色系（`LGPaletteCatalog`）、带版本校验的 `LGAppearancePreferences`、带缓存的 `LGThemeResolver`、无头交互/悬停状态机、布局常量 `LGDesignMetrics` 以及可插拔存储协议 `LGAppearanceStorage`。适合纯命令行工具、服务层或无 UI 模块单独引入。 |
| `LiquidGlassUI` | `LiquidGlassCore`、`SwiftUI`（+ `AppKit`/`UIKit`） | `LGAppearanceStore`、`LGThemeScope`、`LGPigmentBackground`（macOS 与 iOS 均采用缓存的 `192×192` 12 段高斯衰减 `CGGradient` 纹理 + GPU `CALayer` 漂移）、双轨玻璃修饰符、焦点可见性系统、12 类图表、交互模式组件、表单、数据展示、导航与反馈组件全集。 |
| `LiquidGlassSettings` | `LiquidGlassCore`、`LiquidGlassUI` | 开箱即用的外观配置面板 `LGAppearanceSettingsPanel`（外观模式切换、14 套色卡预览与色点悬停模块提示、强度/光晕/背景与卡片透明度/柔和度节流滑块、实时悬浮玻璃预览、高级调色与自定义语义色槽）及通用设置表单组件。 |
| `lg-export-tokens` | `LiquidGlassCore` | 可执行 CLI，将设计度量与解析后的浅/深色主题导出为 `tokens.json` 与 `liquid-glass.css`。 |
| `LiquidGlassGallery` | 以上全部 | 全中文交互式 SwiftUI 组件预览应用，集中展示外观定制与全部组件效果。 |
| `web/`（React 版） | 仅 `react` / `react-dom` | 基于 React 19 + TypeScript 5 + Vite 6 的跨平台组件库与 7 大分区互动演示页（详见 [web/README.md](web/README.md)），支持一键部署到 GitHub Pages。 |

---

## 2. 安装与依赖引入

### 2.1 通过 Swift Package Manager 远程引入

在你的 `Package.swift` 中添加依赖：

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MyApp",
    platforms: [.macOS(.v14), .iOS(.v17)],
    dependencies: [
        .package(url: "https://github.com/jiliang6666/LiquidGlassUI.git", from: "0.1.0"),
    ],
    targets: [
        .target(
            name: "MyApp",
            dependencies: [
                .product(name: "LiquidGlassCore", package: "LiquidGlassUI"),
                .product(name: "LiquidGlassUI", package: "LiquidGlassUI"),
                // 需要直接嵌入外观设置面板时再引入：
                .product(name: "LiquidGlassSettings", package: "LiquidGlassUI"),
            ]
        ),
    ]
)
```

> **提示**：如果仓库尚未打 `0.1.0` Git tag，可使用 `branch: "main"` 或下面的本地路径方式接入。

### 2.2 本地开发期联调（Local Package）

```swift
dependencies: [
    .package(path: "../LiquidGlassUI"),
]
```

### 2.3 在 Xcode 工程中接入

1. 打开 Xcode → **File → Add Package Dependencies…**
2. 输入仓库地址 `https://github.com/jiliang6666/LiquidGlassUI.git`（或点击 **Add Local…** 选择本地目录）。
3. 在 **Add to Target** 中按需勾选：
   - 仅使用主题计算/颜色工具：`LiquidGlassCore`
   - 常规 SwiftUI 应用：`LiquidGlassCore` + `LiquidGlassUI`
   - 同时嵌入现成外观设置页：`LiquidGlassSettings`

---

## 3. 快速开始（5 分钟接入）

### 3.1 推荐的根视图挂载顺序

建议在应用根场景集中挂载主题作用域、全局配置、焦点可见性以及全局弹层宿主：

```swift
import LiquidGlassCore
import LiquidGlassSettings
import LiquidGlassUI
import SwiftUI

@main
struct DemoApp: App {
    @State private var appearance = LGAppearanceStore(
        storage: UserDefaultsAppearanceStorage(suiteName: "com.example.demo"),
        customColorDescriptors: [
            LGCustomColorDescriptor(key: "tag.design", title: "设计标签", fallbackHex: "#1F8A80")!,
            LGCustomColorDescriptor(key: "tag.system", title: "系统标签", fallbackHex: "#7A5FB0")!,
        ]
    )
    @State private var toastCenter = LGToastCenter(maxVisible: 3)
    @State private var messageManager = LGMessageManager()
    @State private var notificationManager = LGNotificationManager()
    @State private var componentConfig = LGComponentConfig.default
    @State private var globalOverrides = LGComponentOverrides()
    @State private var chartStyle: LGChartStyle = .liquidGlass

    var body: some Scene {
        WindowGroup {
            ContentView(appearance: appearance, toastCenter: toastCenter)
                // 1. 注入主题令牌、光晕通道、tint 与 preferredColorScheme
                .lgThemeScope(store: appearance)
                // 2. 全局密度 / 圆角预设 / 动效预设 / 字体缩放 / 滚动条样式（可选）
                .lgComponentConfig(componentConfig)
                // 3. 全局或子树级组件属性覆盖（可选）
                .lgOverrides(globalOverrides)
                // 4. 图表视觉风格：.liquidGlass / .solid / .minimal（可选）
                .lgChartStyle(chartStyle)
                // 5. 键盘导航才显示焦点环，鼠标滚动期间自动抑制重悬停层（macOS）
                .lgFocusVisibilityScope()
                // 6. 全局瞬态通知宿主（按需挂载）
                .lgToastOverlay(toastCenter, placement: .topCenter)
                .lgMessageHost(manager: messageManager)
                .lgNotificationHost(manager: notificationManager)
                // 关闭系统默认蓝框，统一交给 LGFocusButton / lgInputFocusRing 渲染
                .focusEffectDisabled()
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}
```

### 3.2 最小页面示例

```swift
struct ContentView: View {
    let appearance: LGAppearanceStore
    let toastCenter: LGToastCenter

    @State private var query = ""
    @State private var enabled = true
    @Environment(\.lgThemeTokens) private var theme

    var body: some View {
        ZStack {
            // 流动光晕背景（macOS 26+ 自动配合 behind-window 玻璃透色）
            LGPigmentBackground()

            VStack(alignment: .leading, spacing: LG.Space.lg) {
                LGText("欢迎使用 LiquidGlassUI", style: .title1)
                LGSearchField(placeholder: "搜索组件或命令…", text: $query)

                LGSwitch(isOn: $enabled)

                HStack(spacing: LG.Space.sm) {
                    LGFocusButton(kind: .prominent) {
                        toastCenter.success("操作成功", message: "当前主题：\(theme.resolved.palette.name)")
                    } label: { _ in
                        Label("立即体验", systemImage: "sparkles")
                    }

                    // 业务自定义语义色直接通过 theme.customColor(_:) 读取
                    LGTag("设计系统", tint: theme.customColor("tag.design"))
                }
            }
            .padding(LG.Space.xl)
            .frame(maxWidth: 520)
            .lgCard()
        }
    }
}
```

> **核心原则**：在所有业务视图中，优先从 `@Environment(\.lgThemeTokens) private var theme` 读取色彩（如 `theme.accent`、`theme.accentSecondary`、`theme.highlight`、`theme.info`、`theme.success`、`theme.warning`、`theme.danger`、`theme.border`、`theme.selectionFill`），**不要硬编码 `.blue`、`.pink`、`.red` 等系统色**，以确保切换 14 套色系和浅/深/高对比度模式时全界面色彩一致。

---

## 4. 外观状态、持久化与高版本保护

### 4.1 内置存储实现对比

| 存储类 | 持久化介质 | 特点 | 适用场景 |
|---|---|---|---|
| `InMemoryAppearanceStorage` | 内存（线程安全） | 不落盘，重启即复位 | SwiftUI Preview、演示 Demo、单元测试 |
| `UserDefaultsAppearanceStorage` | `UserDefaults`（JSON Data） | 轻量、支持 `suiteName` 与自定义 `key` | 绝大多数 macOS / iOS 应用 |
| `JSONFileAppearanceStorage` | 指定路径 JSON 文件 | `.atomic` 原子写入，自动创建父目录，损坏时保留原文件并抛错 | 桌面工具、便携配置目录 |

```swift
// 1. 内存存储（Preview / 单测）
let memoryStore = LGAppearanceStore(storage: InMemoryAppearanceStorage())

// 2. UserDefaults 存储
let defaultsStore = LGAppearanceStore(
    storage: UserDefaultsAppearanceStorage(
        suiteName: "com.example.myapp",
        key: "appearance.selection"
    )
)

// 3. JSON 文件存储（原子替换写入）
let url = FileManager.default
    .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("MyApp/appearance.json")
let fileStore = LGAppearanceStore(storage: JSONFileAppearanceStorage(fileURL: url))
```

### 4.2 接入宿主自定义存储（SQLite / Keychain / CloudKit 等）

实现 `LGAppearanceStorage` 协议即可（要求 `Sendable`）：

```swift
import LiquidGlassCore

struct MyDatabaseAppearanceStorage: LGAppearanceStorage {
    func load() throws -> LGAppearanceLoadResult {
        guard let data = try myDB.readAppearanceData() else {
            return LGAppearanceLoadResult(selection: .defaults)
        }
        let selection = try JSONDecoder().decode(LGAppearanceSelection.self, from: data)
        let normalized = selection.preferences.normalized()
        return LGAppearanceLoadResult(
            selection: LGAppearanceSelection(mode: selection.mode, preferences: normalized),
            needsRepair: normalized != selection.preferences
        )
    }

    func save(_ selection: LGAppearanceSelection) throws {
        let data = try JSONEncoder().encode(selection)
        try myDB.writeAppearanceData(data)
    }
}
```

### 4.3 兼容旧版键值配置与旧单色背景迁移

若宿主使用扁平字符串键值（例如 SQLite `settings` 表或 INI 文件），可使用内置解码与迁移工具：

```swift
let decoded = LGAppearancePreferences.decode(
    schemaVersion: row["schema_version"],
    paletteID: row["palette_id"],
    intensity: row["intensity"],
    motion: row["motion"],
    dynamicGlass: row["dynamic_glass"],
    overrides: row["overrides_json"],
    legacyLightBackground: row["legacy_bg_hex"], // 为空色系 ID 时自动按 OKLab 最近纸底色迁移
    glow: row["glow"],
    transparency: row["card_transparency"],
    softness: row["softness"],
    backgroundTransparency: row["background_transparency"]
)

// 高版本 Schema 防护：若 decoded.futureSchema == true，不要覆写用户旧数据
if decoded.needsRepair && !decoded.futureSchema {
    // 可写回修复后的 decoded.preferences
}

// 单独执行旧色值迁移
let nearestID = LGPaletteCatalog.migratedID(legacyLightBackground: "#EEF3F5")
```

### 4.4 高版本 Schema 写保护说明

当读取到 `schemaVersion > LGAppearancePreferences.currentSchemaVersion` 或文件 JSON 损坏时：
- `store.blocksSaving` 自动设为 `true`，`commitDraft()` 不会覆盖磁盘上的高版本/损坏文件；
- `store.warningMessage` 会给出可读原因，直接传给 `LGAppearanceSettingsPanel(warningMessage: ...)` 即可提示用户。

---

## 5. 集成外观设置面板

`LiquidGlassSettings` 提供完整的可嵌入面板 `LGAppearanceSettingsPanel`，包含外观模式、14 套色卡（底部色点展示全部 19 项内置色角色 + 自定义色槽，悬停显示作用于哪个模块）、强度/光晕/背景与卡片透明度/柔和度节流滑块、悬浮玻璃实时预览、以及按浅/深外观独立作用域存储的高级调色板。

### 5.1 即时生效并自动保存

```swift
struct AppearanceSettingsView: View {
    let store: LGAppearanceStore
    @Environment(\.colorScheme) private var systemColorScheme

    var body: some View {
        ScrollView {
            LGAppearanceSettingsPanel(
                selection: Binding(
                    get: { store.active },
                    set: { store.updateDraft($0) }
                ),
                systemColorScheme: systemColorScheme,
                warningMessage: store.warningMessage,
                isEditable: !store.blocksSaving,
                sliderStyle: .glass, // 或 .system
                customColorSlots: store.customColorDescriptors
            ) {
                try? store.commitDraft()
            }
            .padding(LG.Space.xl)
        }
    }
}
```

### 5.2 草稿模式（点击「保存」才落盘，支持「取消」）

```swift
struct AppearanceDraftSheet: View {
    let store: LGAppearanceStore
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            LGAppearanceSettingsPanel(
                selection: Binding(
                    get: { store.active },
                    set: { store.updateDraft($0) }
                ),
                systemColorScheme: systemColorScheme,
                warningMessage: store.warningMessage,
                isEditable: !store.blocksSaving,
                customColorSlots: store.customColorDescriptors
            )
            .padding(LG.Space.lg)

            LGSoftDivider()

            HStack {
                Spacer()
                LGFocusButton(kind: .bordered) {
                    store.cancelEditing()
                    dismiss()
                } label: { _ in Text("取消") }

                LGFocusButton(kind: .prominent, isEnabled: !store.blocksSaving) {
                    try? store.commitDraft()
                    dismiss()
                } label: { _ in Text("保存") }
            }
            .padding(LG.Space.md)
        }
        .onAppear { store.beginEditing() }
    }
}
```

---

## 6. 色彩系统：14 套内置色系与自定义扩展

### 6.1 内置 14 套色系（默认 `yunshan`）

**典雅矿彩（8 套经典）**

| ID | 名称 | 调性描述 |
|---|---|---|
| `bixiu` | 碧岫流金 | 青碧 · 浅绿 · 淡金 |
| `zhexia` | 赭霞凝露 | 赭粉 · 杏白 · 暖金 |
| `yunshan` | 云山积雪（默认） | 黛蓝 · 蓝灰 · 雪白 |
| `qinglan` | 青岚紫烟 | 青碧 · 烟紫 · 米金 |
| `qiuya` | 秋崖照晚 | 深赭 · 浅金 · 灰橄榄 |
| `jiangxue` | 绛雪疏影 | 绛红 · 淡粉 · 雪色 |
| `yanluo` | 烟萝映棠 | 烟紫 · 棠粉 · 素白 |
| `songfeng` | 松风留白 | 墨绿 · 灰绿 · 米纸 |

**现代美学与艺术撞色（6 套扩展）**

| ID | 名称 | 调性描述 |
|---|---|---|
| `canglan` | 苍澜炽金 | 深海钴蓝 · 炽烈流金 · 冰湖青 |
| `feicui` | 翡翠丹朱 | 孔雀翡翠 · 丹朱赤红 · 鎏金 |
| `muxiao` | 暮霄流紫 | 暮夜靛紫 · 落霞珊瑚 · 湖水青 |
| `moyu` | 墨羽松石 | 玄墨青灰 · 绿松石青 · 琥珀铜 |
| `liuli` | 琉璃青橙 | 琉璃群青 · 澄橘暖阳 · 碧青 |
| `shanhu` | 珊瑚海盐 | 珊瑚玫橘 · 海盐青蓝 · 鼠尾草绿 |

### 6.2 19 项内置语义色角色

| 分组 | 角色键（`LGThemeTokens` / 高级调色键） | 主要作用范围 |
|---|---|---|
| 主色与画布 | `primary`、`secondary`、`companion`、`paper`、`cardTint` | 窗口背景流动光晕、底板与卡片表面微染 |
| 控件与交互 | `accent`、`accentSecondary`、`highlight`、`icon`、`selection`、`selectionStroke`、`focus`、`border` | 主按钮、导航激活态、星标徽章、图标、选中填充与描边、焦点环、发丝边框 |
| 数据与图表 | `chartTertiary`、`chartQuaternary` | 与主/次强调色、高亮色及状态色共同构成 `theme.chartSeriesColors`（8 色图表序列） |
| 状态语义 | `info`、`success`、`warning`、`danger` | 提示条、通知、进度趋势与危险操作 |

所有角色均可在 `LGAppearancePreferences.overrides` 中按 `paletteID -> "light" | "dark" -> role -> "#RRGGBB"` 独立覆盖，互不干扰。

### 6.3 注册自定义品牌色系

在创建 `LGAppearanceStore` 或首次调用 `LGThemeResolver.resolve` **之前**注册：

```swift
import LiquidGlassCore

if let primary = LGColor(hex: "#1C4E80"),
   let secondary = LGColor(hex: "#EA6A47"),
   let companion = LGColor(hex: "#0091D5"),
   let paper = LGColor(hex: "#F4F6F9") {
    let brand = LGPalette(
        id: "my_brand",
        name: "极光品牌",
        subtitle: "海蓝 · 暖橘 · 冰青",
        primary: primary,
        secondary: secondary,
        companions: [companion],
        paper: paper,
        cardTint: LGColor(hex: "#EAF0F7"),
        highlight: LGColor(hex: "#D9822B"),
        chartTertiary: LGColor(hex: "#2B908F"),
        chartQuaternary: LGColor(hex: "#7E57C2")
    )
    // 注意：内置色系 ID 受保护，无法被覆盖
    LGPaletteCatalog.register(brand)
}
```

### 6.4 声明自定义业务语义色

```swift
let slots = [
    LGCustomColorDescriptor(key: "tag.priority", title: "优先级标签", fallbackHex: "#C43B4B")!,
    LGCustomColorDescriptor(key: "tag.archived", title: "归档状态", fallbackHex: "#6E7F91")!,
]
let store = LGAppearanceStore(storage: storage, customColorDescriptors: slots)

// 在视图中读取（自动保证对当前底色的 WCAG 对比度）
let badgeColor = theme.customColor("tag.priority")
```

### 6.5 `LGColor` 工具速查

- 支持 `#RGB`、`#RGBA`、`#RRGGBB`、`#RRGGBBAA`（有无 `#` 前缀均可）。
- `mixed(with:amount:)`：线性光 sRGB 混色，视觉过渡自然不发灰。
- `contrastRatio(with:)`：WCAG 2.x 相对亮度对比度（`1.0 ~ 21.0`）。
- `adjustedForContrast(against:minimum:target:)`：基于线性亮度闭式求解（O(1)），在保证对比度的前提下尽量保留色相饱和度。
- `perceptualDistanceSquared(to:)`：OKLab 感知色差平方，用于旧色值匹配最近内置色系。

---

## 7. 双轨玻璃架构与空间层级规范

### 7.1 双轨玻璃选用原则

| 轨道 | 修饰符 / 组件 | 适用位置 | 说明 |
|---|---|---|---|
| **轨道 1：光学内容表面** | `.lgCard(radius:tint:elevated:)` | 主内容卡片、表单容器、图表卡片 | 使用渐变微染 + 顶部高光 + 发丝边框 + 轻阴影（常规 `radius: 6, y: 2`；`elevated: true` 使用 `radius: 20, y: 10`），避免内容区大面积模糊导致性能下降与色彩发脏。 |
| | `.lgSubtleFill(radius:)` | 次级行、指标块、占位底 | 轻量半透明衬底。 |
| | `.lgPanelGlass(radius:tint:)` | 玻璃面板/弹窗**内部**的嵌合区块 | 避免「玻璃上再叠重玻璃」的双重折射发白。 |
| | `.lgPopoverBody()` | 系统 `.popover { }` **内容根视图** | 系统 popover 自带圆角与箭头壳层，此修饰符在 iOS 上启用 `presentationCompactAdaptation(.popover)`，不额外绘制第二层圆角背景。 |
| **轨道 2：悬浮动态玻璃** | `.lgFloatingGlass(in:tone:tint:interactive:)` | 悬浮胶囊、HUD、播放控制栏、返回顶部 | 配合 `LGGlassEffectContainer(spacing:)` 合并采样，避免相邻胶囊双重采样。支持 `.darkOverlay` / `.adaptive` / `.chrome` 三种色调。 |
| | `.lgPopoverGlass(radius:)` | 自定义浮层、命令面板、通知卡 | **仅用于自定义浮层**，切勿放入系统 `.popover` 内部。 |
| | `.lgGlass(_:cornerRadius:interactive:)` | 统一玻璃变体修饰符 | 支持 `.regular`、`.clear(dimsBackdrop:)`、`.tinted(_:intensity:)`。`.tinted` 建议同屏不超过 3 处（可配合 `LGTintedBudget` 作用域监测）。 |
| | `.lgSheetSurface(detent:cornerRadius:)` | 可展开 Sheet 容器 | 半高（`.half` / `.custom(<0.92)`）呈现通透玻璃并保留拖拽指示条；全高（`.full` / `.custom(>=0.92)`）平滑过渡为实底 `LGSurfaceLevel.l1` 保障长文本可读性。 |

### 7.2 空间 Z 轴层级（`LGLayer`）

统一使用 `LGLayer` 常量代替随意编写的数字 `zIndex`：

| 常量 | 值 | 层级用途 |
|---|---|---|
| `LGLayer.canvas` | `0` | `LGPigmentBackground` 流动背景画布 |
| `LGLayer.content` | `10` | 卡片、表格、表单等主体内容 |
| `LGLayer.shell` | `100` | 侧栏、悬浮工具栏、停靠栏 `LGDock` |
| `LGLayer.floating` | `300` | 菜单、Tooltip、悬停预览卡、色点提示 |
| `LGLayer.modal` | `900` | 对话框、抽屉、命令面板、确认框、灯箱 |
| `LGLayer.toast` | `1000` | 顶部/角落瞬态通知与撤销条 |

### 7.3 同心圆角与控件高度阶梯

- `LGConcentric.radius(outer:padding:minimum:)`：计算公式 `max(minimum, outer - max(0, padding))`，确保嵌套圆角视觉贴合。
- `LGControlSize`（`.small` / `.regular` / `.large`）：
  - 输入框：`26 / 32 / 38 pt`
  - 标准按钮：`30 / 36 / 42 pt`
  - 玻璃按钮：`32 / 40 / 48 pt`
  - 分段控件：`22 / 26 / 32 pt`

---

## 8. 全局与局部定制

### 8.1 全局设计语言配置（`LGComponentConfig`）

```swift
var config = LGComponentConfig.default
config.density = .compact            // .compact(0.85x) / .regular(1.0x) / .spacious(1.18x)
config.corners = .soft               // .sharp / .standard / .soft / .pill
config.motion = .snappy              // .instant / .snappy / .smooth / .bouncy
config.fontDesign = .rounded         // .default / .rounded / .serif / .monospaced
config.fontScale = 1.05              // 钳制范围 0.8...1.4
config.borderWidthScale = 1.0        // 钳制范围 0.0...3.0
config.shadowIntensity = 0.8         // 钳制范围 0.0...2.0
config.scrollbarVisibility = .auto   // .auto / .always / .hidden

rootView.lgComponentConfig(config)

// 或在局部子树微调继承配置：
detailPanel.lgCustomize { cfg in
    cfg.density = .compact
    cfg.corners = .sharp
}
```

### 8.2 子树级组件属性覆盖（`LGComponentOverrides`）

支持嵌套继承与非 `nil` 字段合并，优先级为：**组件显式参数 > 最近子树 `.lgOverrides` > `.lgComponentConfig` 全局预设 > 内置默认值**。显式传入的 `cornerRadius`（含 `0`）不会被 `LGComponentConfig.corners` 二次缩放。

```swift
sectionView.lgOverrides { ov in
    ov.controlSize = .small
    ov.controlHeight = 36       // 单行输入/触发器/滑块/按钮高度（最低钳制至 16pt）
    ov.tint = theme.highlight
    ov.cornerRadius = 10
    ov.contentInsets = EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
    ov.glassElevation = true
    ov.animationScale = 0.8     // 钳制范围 0...4，设为 0 可关闭动画
}
```

**定制能力覆盖概况（核心交互与展示模块）**：

- **`Controls/`（36 个组件）**：`36/36` 接入 `.lgOverrides`，`35/36` 接入 `.lgComponentConfig`，支持按需传入 `tint`（`34/36`）、尺寸/高度/轨道/星标/圆圈参数（`33/36`）以及显式 `cornerRadius`（`26/36`）。`LGSwitch` / `LGCheckbox` 均支持 `.small` / `.regular` / `.large` 及自定义轨道/圆角尺寸；`LGGlassSlider` / `LGRangeSlider` 支持 `trackHeight`、`knobSize`、`height`、`tint`；`LGRatingBar` 支持 `starSize`、`height`、`cornerRadius`、`tint`。
- **`Navigation/`、`Feedback/`、`DataDisplay/` 与 `Kit/`**：高频导航（`LGSidebar`、`LGPaginationBar`、`LGSegmentedTabs`、`LGPageHeader`、`LGTabs`、`LGDropdown`）、进度与反馈（`LGGradientProgressBar`、`LGProgressRing`、`LGProgress`、`LGInputNumber`、`LGSkeleton`、`LGNotice`、`LGCallout`、`LGEmptyState`、`LGPopconfirm`）、数据展示（`LGBadge`、`LGAvatar`、`LGTableSurface`、`LGTableHeaderRow`、`LGDisclosureCard`、`LGKeyValueRow`、`LGCarousel`）及 `Kit/` 中的 `16` 个组件均已接入 `.lgOverrides` 与可选 `tint` / `cornerRadius` / 尺寸参数。
- **`Charts/`（12 类图表）**：通过共享基座 `LGChartFoundations` 统一响应 `.lgOverrides` 的 `cornerRadius`、`contentInsets`、`tint` 与 `animationScale`（`LGChartHeader`、`LGChartPlotWell`、`LGChartDataTable`、`LGChartCallout`）。
- **语义保护原则**：`.lgOverrides.tint` 仅作用于中性强调/选中/进度/聚焦态，**不会**强行改写 `.danger` / `.warning` / `.success` 等状态语义告警与破坏性操作的颜色；`LGNotice` / `LGCallout` / `LGAlert` 仅在组件本身显式传 `tint` 时才覆盖状态色。
- **`Patterns/` 与低频容器**：目前主要响应 `.lgComponentConfig` 与自身显式构造参数，尚未全部接入 `.lgOverrides`。

---

## 9. 核心交互模式接入示例

### 9.1 焦点按钮与 Tooltip

```swift
LGFocusButton(
    kind: .bordered,           // .plain / .borderless / .bordered / .prominent
    size: .regular,
    cornerRadius: LG.Radius.sm,
    interaction: .button,      // .card / .button / .tab / .row / .feature
    action: { /* 执行操作 */ }
) { isHovered in
    Label("导出配置", systemImage: "square.and.arrow.up")
}
.lgTooltip("将当前主题导出为 JSON 文件")
```

> 对于缓存驻留的离屏页面，可挂载 `.lgFocusPageActivity(isActive)` 冻结不可见页面的焦点/滚动环境广播。

### 9.2 通知中心 `LGToastCenter`（合并重复、限流队列、悬停暂停、6 角定位）

```swift
// 根视图挂载：.lgToastOverlay(toastCenter, placement: .bottomTrailing)
toastCenter.info("正在同步元数据", coalesceKey: "sync.status")
toastCenter.success("同步完成", message: "已更新 24 条记录")
toastCenter.warning("网络波动", message: "正在尝试第 2 次重连")
toastCenter.danger("写入失败", message: "目标目录没有写权限")

// 带操作按钮与常驻（duration: .zero 直到手动关闭）
toastCenter.post(
    "发现新版本",
    message: "点击立即查看更新内容",
    tone: .info,
    actionTitle: "查看",
    duration: .zero,
    action: { openReleaseNotes() }
)
```

### 9.3 全局命令面板（`⌘K` + 模糊搜索 + 最近记录）

```swift
@State private var showPalette = false
@State private var recents = LGCommandRecents(
    maxCount: 5,
    userDefaults: .standard,
    storageKey: "myapp.command.recents"
)

let commands = [
    LGCommandItem(
        id: "theme.dark",
        title: "切换深色模式",
        subtitle: "外观",
        category: "外观",
        systemImage: "moon.stars",
        shortcutHint: "⇧⌘D",
        keywords: ["dark", "night", "深色"]
    ) {
        toggleDarkMode()
    },
]

workspaceView.lgCommandPalette(
    isPresented: $showPalette,
    items: commands,
    placeholder: "搜索命令、页面或设置…",
    recents: recents,
    enableShortcut: true
)
```

### 9.4 撤销栈与定时撤销提示条

```swift
@State private var undoStack = LGUndoStack(initial: "初始内容", capacity: 50, coalescingWindow: 0.6)
@State private var showUndoToast = false

editorView
    .lgUndoShortcuts(
        canUndo: undoStack.canUndo,
        canRedo: undoStack.canRedo,
        onUndo: { _ = undoStack.undo() },
        onRedo: { _ = undoStack.redo() }
    )
    .overlay(alignment: .bottom) {
        if showUndoToast {
            LGUndoToast(message: "已删除 1 个项目", duration: 5.0) {
                _ = undoStack.undo()
            } onDismiss: {
                showUndoToast = false
            }
            .padding(.bottom, LG.Space.lg)
        }
    }
```

### 9.5 异步操作防连点与滑动确认

```swift
LGActionButton("发布变更", systemImage: "paperplane", minimumPendingDuration: .milliseconds(350)) {
    try await publishChanges()
}

LGSlideToConfirm(title: "滑动以清空缓存", tint: theme.danger, resetsAfter: .seconds(2)) {
    try await clearAllCaches()
}
```

### 9.6 虚拟化数据网格 `LGDataGrid`

```swift
struct Record: Identifiable, Sendable {
    let id: String
    let name: String
    let latency: Double
}

@State private var selection: Set<String> = []
@State private var sortState: LGGridSortState = .unsorted

LGDataGrid(
    rows: records,
    columns: [
        LGDataGridColumn(id: "name", title: "服务名", width: 180, isPinnedLeading: true, comparator: { a, b in
            a.name.localizedStandardCompare(b.name)
        }) { row in
            Text(row.name)
        },
        LGDataGridColumn(id: "latency", title: "延迟 (ms)", width: 110, alignment: .trailing, comparator: { a, b in
            a.latency < b.latency ? .orderedAscending : (a.latency > b.latency ? .orderedDescending : .orderedSame)
        }) { row in
            Text(String(format: "%.1f", row.latency)).monospacedDigit()
        },
    ],
    density: .regular,
    striped: true,
    selectionMode: .multiple,
    selection: $selection,
    sortState: $sortState,
    maxHeight: 360,
    detail: { row in
        Text("服务详情：\(row.name)")
    },
    footer: {
        Text("共 \(records.count) 条记录，已选中 \(selection.count) 项")
    }
)
```

---

## 10. 12 类图表与多图联动

全部图表均使用纯 SwiftUI `Canvas`/`Path` 绘制（零外部图表库），支持三种风格（`.lgChartStyle(.liquidGlass | .solid | .minimal)`）、右侧 Y 轴默认对齐、Fritsch-Carlson 单调三次样条（无过冲）、色彩+线型+符号双通道编码、键盘方向键导航（>50 点自动分桶），以及一键切换无障碍数据表 `LGChartDataTable`。

- **趋势类**：`LGLineChart`、`LGAreaChart`（含堆叠与区间带）、`LGSparkline`、`LGComposedChart`（面积 + 柱 + 线 + 散点混合，支持双 Y 轴）
- **对比类**：`LGBarChart`（分组 / 堆叠，纵向 / 横向，支持正负双向基线）、`LGDonutChart`（饼图 / 环形图）、`LGRangeBarChart`（区间条 / 甘特时间线）、`LGWaterfallChart`（瀑布桥接图）
- **分布类**：`LGScatterChart`（散点 / 面积比例气泡 + OLS 回归趋势线）、`LGHeatMap`（6 阶单色亮度热力矩阵）、`LGHistogram`（自动分箱 + 高斯 KDE 密度曲线 + 均值/中位数标记）、`LGBoxPlot`（Tukey 五数概括 + 须线 + 离群点）

### 多图光标联动示例

```swift
@State private var syncGroup = LGChartSyncGroup()

VStack(spacing: LG.Space.md) {
    LGLineChart(
        labels: ["周一", "周二", "周三", "周四", "周五"],
        series: [LGLineSeries(name: "请求量", values: [120, 184, 165, 240, 210])],
        title: "请求趋势",
        syncID: "requests"
    )
    LGBarChart(
        labels: ["周一", "周二", "周三", "周四", "周五"],
        series: [LGBarSeries(name: "错误数", values: [3, 5, 2, 7, 4])],
        title: "错误分布",
        syncID: "errors"
    )
}
.lgChartSync(syncGroup)
.lgChartStyle(.liquidGlass)
```

---

## 11. 平台适配与无障碍

### 11.1 macOS 专属能力

- **无边框透明窗口**：搭配 `.windowStyle(.hiddenTitleBar)` 使用 `LGPigmentBackground()` 时，`LGWindowGlassCoordinator` 会以引用计数安全接管 `NSWindow` 的 `isOpaque` 与 `backgroundColor`，并在所有视图卸载时恢复原值。
- **空白区拖动窗口**：在顶部栏/背景挂载 `LGWindowDragStrip()`，不会拦截按钮点击。
- **获取宿主 `NSWindow`**：使用 `LGWindowAnchor { window in ... }`。
- **Instant Tooltip**：`.lgTooltip("提示文本", edge: .top)` 在 macOS 上使用无延迟玻璃 `NSPanel`，内置 CJK 尾部防截断测量（`LGTooltipTextLayout`）。

### 11.2 iOS 专属能力

- **双侧边缘右滑/左滑返回**：`detailView.lgDualEdgeSwipeBack { dismiss() }`。
- **横向滑动切换 Tab**：`tabContent.lgHorizontalTabSwipe(onPrevious: { ... }, onNext: { ... })`，内置 `LGSwipeInteractionGuard` 防止滑动结束瞬间误触按钮。
- **弹窗自适应**：所有内置选择器均应用 `.lgPopoverBody()`，在 iPad 与大屏设备上保持真正 Popover 形态而非强行拉满全屏 Sheet。
- **流体背景加速**：`LGPigmentCanvasUIView` 与 macOS 对齐，采用 `192×192` 12 段高斯衰减 `CGGradient` 缓存纹理与 `CABasicAnimation`（15–30fps 节能漂移），彻底告别主线程同步 `CoreImage` 模糊。

### 11.3 无障碍保障

- **减少动态效果（`accessibilityReduceMotion`）**：流动背景自动静止，浮起/缩放/弹跳动效自动降级为淡入淡出或瞬时切换。
- **减少透明度（`accessibilityReduceTransparency`）**：所有玻璃表面自动退化为实底 `theme.windowBase` / `theme.cardTint` 并移除背景模糊。
- **增强对比度（`colorSchemeContrast == .increased` / macOS 系统设置）**：状态色与图表序列对比度自动提升至 `>= 4.5:1`，边框加粗至 `1.2–1.5pt`。
- **键盘导航与 VoiceOver**：`LGFocusButton`、`LGSegmentedControl`、`LGTimeInput`、全部图表、`LGSlideToConfirm`、`LGStepper` 等均已实现键盘操作或无障碍动作（例如滑动确认支持 VoiceOver 双击直接触发，无需手势拖拽）。

---

## 12. 多语言本地化

- `Package.swift` 默认语言为 `zh-Hans`，资源文件位于 `Sources/LiquidGlassUI/Resources/Localizable.xcstrings`。
- 当前共内置 **209 条**词条，`zh-Hans` 与 `en` 100% 完整对齐。
- `LGStrings` 会显式根据 `Locale.preferredLanguages` 解析本地化包，因此即使在没有 `Info.plist` 的 SwiftPM 命令行或预览可执行文件中，也能正确匹配系统语言。
- 宿主应用无需任何额外初始化即可自动获得全部内置组件的中英文文案。

---

## 13. 组件全景清单

- **设计规范基础（`Tokens/`）**：`LG`、`LGTextStyle`（18 档排版层级，11pt 可读底限与光学字距）、`LGText`、`LGLink`、`LGIcon`、`LGElevation`、`LGLayer`、`LGConcentric`、`LGControlSize`、`LGPhysics`、`LGMotion`、`LGSurfaceLevel`（`.lgSolidSurface`）、`LGComponentConfig`、`LGComponentOverrides`。
- **表面与背景（`Surfaces/`）**：`LGPigmentBackground`、`LGNoiseOverlay`、`.lgCard()`、`.lgSheetBackground()`、`.lgSheetPanel()`、`.lgPanelGlass()`、`.lgPopoverGlass()`、`.lgPopoverBody()`、`.lgSubtleFill()`、`.lgFloatingGlass()`、`LGGlassEffectContainer`、`.lgToolbarSurface()`、`.lgSeamlessBottomFade()`、`LGSoftVerticalDivider`。
- **焦点与提示（`Focus/`、`Tooltips/`）**：`LGFocusVisibilityModel`、`.lgFocusVisibilityScope()`、`.lgFocusPageActivity()`、`LGFocusButton`、`LGButtonGlassSurface`、`LGCardFloatModifier`、`LGInteractionFeedback`、`LGCardInteractionLayer`、`.lgMenuTrigger()`、`.lgInputFocusRing()`、`.lgBorderedInput()`、`.lgTooltip()`、`LGPopoverPanelController`。
- **基础与布局（`Basic/`、`Kit/`）**：`LGScrollView`、`LGSplitter`、`LGDivider`、`LGSoftDivider`、`LGWatermark`、`LGFlowLayout`、`LGContainer`、`LGSimpleGrid`、`LGCenter`、`LGStack`、`LGGroup`、`LGSpacer`、`LGAppShell`（响应式三栏壳层）。
- **玻璃与交互模式（`Patterns/`）**：`LGGlassVariant`、`.lgGlass()`、`LGTintedBudget`、`.lgSheetSurface(detent:)`、`LGActionButton`、`LGSlideToConfirm`、`LGToolbar` / `LGToolbarGroup` / `LGToolbarSpacer` / `LGToolbarButton`、`.lgScrollEdgeFade()`、`LGDock`、`LGCommandPalette`、`LGFuzzy`、`LGCommandRecents`、`LGHoverCard`、`LGTip` / `LGTipStore`、`LGUndoStack` / `.lgUndoShortcuts()` / `LGUndoToast`、`LGToastCenter` / `LGToastStack` / `.lgToastOverlay()`。
- **表单与选择控件（`Controls/`、`Kit/`）**：`LGForm`、`LGFormItem`、`LGInput`、`LGSearchField`、`LGSecureField`、`LGTextEditor`、`LGInputOTP`、`LGInputTag`、`LGAutocomplete`、`LGMentionInput`、`LGSelectField`、`LGMultiSelect`、`LGSegmentedControl`、`LGToggleButton`、`LGToggleGroup`、`LGCascader`、`LGTreeSelect`、`LGSwitch`、`LGCheckbox`、`LGCheckboxGroup`、`LGInputNumber`、`LGRadioGroup`、`LGRatingBar`、`LGStepper`、`LGGlassSlider`、`LGThrottledSlider`、`LGRangeSlider`、`LGCalendar`、`LGDatePicker`、`LGDateRangePicker`、`LGTimePicker`、`LGTimeInput`、`LGColorPicker`、`LGColorPickerPanel`、`LGTransfer`、`LGUploadDropzone`。
- **数据展示与指标（`DataDisplay/`、`Kit/`）**：`LGRollingNumber`、`LGStatisticCard`、`LGGauge`、`LGActivityRings`、`LGAvatar`（带缓存解码）、`LGAvatarGroup`、`LGBadge` / `.lgBadge(...)`、`LGDataGrid`、`LGStatistic`、`LGCountdown`、`LGMetricTile`、`LGMetricBand`、`LGStatPill`、`LGCarousel`、`LGCollapse`、`LGDisclosureCard`、`LGDescriptions`、`LGKeyValueRow`、`LGTimeline`、`LGTree`、`LGDataTable`、`LGTableSurface`、`LGImage`、`LGImageLightbox`、`LGResult`、`LGTourOverlay`、`LGStatusChip`、`LGFilterChip`、`LGTag`、`LGSkeleton`、`LGSkeletonParagraph`、`LGSkeletonGroup`、`LGProgress`、`LGGradientProgressBar`、`LGProgressRing`、`LGPulsingGlow`、`LGPosterCardContent`、`LGEntityRowContent`、`LGEntityRowCard`、`LGIconBadge`、`LGInfiniteScrollSentinel`。
- **导航组件（`Navigation/`）**：`LGSidebar`、`LGMenu`、`LGPageHeader`、`LGSegmentedTabs`、`LGTabs`、`LGBreadcrumb`、`LGSteps`、`LGDropdown`、`LGAnchor`、`LGAffixContainer`、`LGBacktop`、`LGPaginationBar`、`LGSheetTopBar`、`LGSheetTitle`、`LGSheetIconButton`、`.lgSheetFrame()`、`LGTrailingPanel`、`LGBackSlot`、`LGWindowDragStrip`、`LGWindowAnchor`、iOS `.lgDualEdgeSwipeBack()` / `.lgHorizontalTabSwipe()`。
- **反馈组件（`Feedback/`）**：`LGAlert`、`LGNotice`、`LGCallout`、`LGToastManager` / `.lgToastHost()`、`LGMessageManager` / `.lgMessageHost()`、`LGNotificationManager` / `.lgNotificationHost()`、`LGPopconfirm`、`LGPopover`、`.lgDialog()`、`.lgDrawer()`、`.lgConfirmationDialog()`、`LGConfirmationRole`、`LGConfirmationCancelPlacement`、`.lgLoading()`（300ms 防闪）、`LGEmptyState` / `LGUnavailableView` / `LGEmptyPlaceholder`、`LGRefreshWarningBanner`、`LGStatusDetailContent`、`LGCopyButton`、`LGFloatingActionButton`。
- **12 类图表（`Charts/`）**：`LGLineChart`、`LGBarChart`、`LGAreaChart`、`LGDonutChart`、`LGSparkline`、`LGComposedChart`、`LGScatterChart`、`LGRangeBarChart`、`LGHeatMap`、`LGHistogram`、`LGBoxPlot`、`LGWaterfallChart`、`LGChartSyncGroup`、`LGChartHeader`、`LGChartDataTable`。

---

## 14. React 网页版组件库与 GitHub Pages 部署

[`web/`](web/README.md) 目录提供与 Swift 版对齐的 React 19 + TypeScript 组件库及 7 大分区互动演示页，直接复用 `lg-export-tokens` 导出的 CSS 变量与 JSON 设计令牌。

### 14.1 本地启动与测试

```bash
cd web
npm install
npm run dev         # 启动开发预览 http://localhost:5173
npm run typecheck   # TypeScript 严格模式检查
npm test            # Node 内置测试（11 项，需 Node 22.6+）
npm run bench       # 纯函数性能基准
npm run build       # 构建静态站点至 web/dist（相对路径 base: './'）
npm run preview     # 预览构建产物 http://127.0.0.1:4173
```

### 14.2 在 React 项目中接入示例

引入导出的样式表与核心组件样式（顺序固定）：

```tsx
import { useState } from 'react';
import './styles/generated/liquid-glass.css';
import './styles/base.css';
import './styles/surfaces.css';
import './styles/components.css';
import {
  LGButton,
  LGCard,
  LGGlassSlider,
  LGLineChart,
  LGPigmentBackground,
  LGThemeProvider,
  LGToastProvider,
  LGTooltipProvider,
  useLGTheme,
  useLGToast,
} from './lib/index.ts';

function DemoPanel() {
  const { preferences, updatePreferences, isDark } = useLGTheme();
  const { push } = useLGToast();
  const [intensity, setIntensity] = useState(Math.round(preferences.backgroundIntensity * 100));

  return (
    <div style={{ position: 'relative', minHeight: '100vh', padding: 24 }}>
      <LGPigmentBackground />
      <LGCard interactive style={{ position: 'relative', maxWidth: 640, margin: '0 auto' }}>
        <div style={{ display: 'flex', gap: 10, marginBottom: 16 }}>
          <LGButton
            kind="prominent"
            onClick={() => push({ title: '已应用外观配置', tone: 'success' })}
          >
            保存配置
          </LGButton>
          <LGButton onClick={() => updatePreferences({ mode: isDark ? 'light' : 'dark' })}>
            切换{isDark ? '浅色' : '深色'}
          </LGButton>
          <LGButton onClick={() => updatePreferences({ dynamicGlass: !preferences.dynamicGlass })}>
            {preferences.dynamicGlass ? '关闭液态玻璃' : '开启液态玻璃'}
          </LGButton>
        </div>

        <LGGlassSlider
          value={intensity}
          onChange={(v) => {
            setIntensity(v);
            updatePreferences({ backgroundIntensity: v / 100 });
          }}
        />

        <LGLineChart
          title="访问趋势"
          labels={['1月', '2月', '3月', '4月', '5月']}
          series={[{ id: 'pv', name: '访问量', values: [24, 38, 34, 58, 72] }]}
          unit="k"
        />
      </LGCard>
    </div>
  );
}

export function App() {
  return (
    <LGThemeProvider>
      <LGTooltipProvider>
        <LGToastProvider>
          <DemoPanel />
        </LGToastProvider>
      </LGTooltipProvider>
    </LGThemeProvider>
  );
}
```

### 14.3 挂载到 GitHub Pages

仓库已内置 [`.github/workflows/pages.yml`](.github/workflows/pages.yml)，且 [`web/vite.config.ts`](web/vite.config.ts) 已配置 `base: './'` 适配子路径静态托管：

1. 将代码推送至 GitHub 仓库的 `main` 分支。
2. 打开仓库 **Settings → Pages → Build and deployment**，将 **Source** 切换为 **GitHub Actions**。
3. 等待 `Deploy React Showcase to GitHub Pages` 工作流跑绿（也可在 **Actions** 页手动触发 `workflow_dispatch`），即可访问：`https://jiliang6666.github.io/LiquidGlassUI/`。

---

## 15. Web / HTML 插件 Token 导出

使用 `lg-export-tokens` CLI 将全部或指定色系导出为 JSON / CSS 自定义属性与玻璃工具类：

```bash
# 导出全部 14 套色系（同时生成 tokens.json 与 liquid-glass.css）
swift run lg-export-tokens --format both --output ./dist-tokens

# 仅导出单套色系 CSS 到标准输出
swift run lg-export-tokens --format css --palette canglan > canglan.css

# 查看全部参数
swift run lg-export-tokens --help
```

**CLI 参数**：
- `--format json|css|both`（未指定 `--output` 时默认 `css` 输出至 stdout；`both` 必须配合 `--output`）
- `--palette <id|all>`（默认 `all`）
- `--output, -o <dir>`（输出目录，自动创建）

导出的 `liquid-glass.css` 包含：
- `--lg-space-*`、`--lg-radius-*`、`--lg-motion-*` 与全部 19 项 `--lg-*` 语义色变量；
- `[data-lg-theme="<id>"]` 与 `[data-lg-mode="dark"]` 作用域变量及 `@media (prefers-color-scheme: dark)` 自动适配；
- 工具类 `.lg-card`、`.lg-panel-glass`、`.lg-subtle-fill`、`.lg-floating-glass`、`.lg-focus-ring`；
- `@media (prefers-reduced-transparency: reduce)` 与 `@media (prefers-reduced-motion: reduce)` 降级样式。

HTML 示例：

```html
<html data-lg-theme="canglan" data-lg-mode="dark">
  <head>
    <link rel="stylesheet" href="./dist-tokens/liquid-glass.css" />
  </head>
  <body>
    <div class="lg-card">与原生端保持一致的语义色彩与圆角</div>
    <button class="lg-floating-glass lg-focus-ring">悬浮按钮</button>
  </body>
</html>
```

---

## 16. 性能设计要点与实测基准

- **O(1) 对比度计算**：`LGColor.adjustedForContrast` 使用线性光亮度闭式求解替代二分迭代 `pow()`。
- **主题解析分层缓存**：`LGThemeResolver` 将色彩载荷与透明度标量解耦（拖动透明度/强度滑块不触发色彩重算），并使用 `O(1)` 环形缓冲区淘汰；`LGPaletteCatalog.palette(id:)` 对内置色系实现零锁 `O(1)` 字典查找。
- **零 CoreImage 流体背景（双端统一）**：macOS 与 iOS 均采用 `192×192`（单纹理约 `147 KB`）12 段高斯衰减 `CGGradient` 缓存纹理与 `CABasicAnimation`（15–30fps），支持滚动暂停与完整入参相等短路。
- **头像缓存与图表/网格缓存**：`LGAvatar` 缓存解码结果（`32 MB` / `128` 项）；`LGHistogram`、`LGBoxPlot`、`LGDataGrid` 缓存分箱/统计/排序索引，消除 120Hz 悬停重算。

**Release（`-c release`）实测参考**（macOS arm64，通过 `swift test -c release --filter PerformanceBenchmarksTests` 复现）：

| 基准项 | 实测耗时 |
|---|---|
| `LGColor.adjustedForContrast` × 10,000 | ~`1.97 ms` |
| `LGThemeResolver.resolve`（14 色系 × 20 轮 = 280 次） | ~`0.61 ms` |
| 透明度/强度滑块扫描（14 色系 × 20 步 = 280 次） | ~`0.34 ms` |
| `LGPigmentCanvasView` 全色系纹理生成（14 × 3 = 42 张） | ~`10.91 ms` |
| `LGChartMath.monotoneCubicControlPoints`（500 点 × 50 轮） | ~`0.24 ms` |
| `LGChartMath.kdeBins`（1,000 样本 × 20 轮） | ~`2.83 ms` |
| `LGFuzzy.rank`（500 条目 × 40 查询） | ~`32.65 ms` |

> *注：iOS 端 `LGPigmentCanvasUIView` 已通过 iOS Simulator 编译验证，尚未在 iOS 真机上采集 Instruments GPU 帧耗时。*

---

## 17. 常见问题排查（FAQ）

| 现象 | 原因 | 解决方法 |
|---|---|---|
| 系统 `.popover` 弹框四个角出现双重圆角/奇怪边线 | 在系统 `.popover` 内部重复使用了 `.lgPopoverGlass()` 或 `.lgCard()` | 系统 `.popover` 内部统一使用 **`.lgPopoverBody()`**；`.lgPopoverGlass()` 仅用于自定义浮层。 |
| 悬浮控件没有液态玻璃折射，显示为实底 | 系统低于 macOS 26 / iOS 26，或系统开启了「减少透明度」，或 `preferences.dynamicGlass == false` | 属预期无障碍/低版本降级行为，可在「外观与定制」面板的动态玻璃说明中查看当前生效状态。 |
| 色卡缩略图区域出现多余窗口透明采样或性能偏慢 | 在小尺寸缩略图上使用 `LGPigmentBackground()` 时默认 `allowsWindowGlass: true` | 小预览图传 `allowsWindowGlass: false`，或参考 `LGAppearanceSettingsPanel` 使用纯 SwiftUI 径向渐变。 |
| macOS 使用 `.windowStyle(.hiddenTitleBar)` 后无法拖拽移动窗口 | SwiftUI 层未开启背景拖拽桥接 | 在顶栏/背景区域挂载 `LGWindowDragStrip()`（不会阻塞内部按钮交互）。 |
| 点击输入框或按钮后出现系统蓝色粗框 | 未禁用系统默认 focus ring 或缺少焦点作用域 | 在根视图挂载 `.lgFocusVisibilityScope()` 与 `.focusEffectDisabled()`。 |
| 切换色系或深浅模式后个别文字/图标颜色不跟着变化 | 视图内硬编码了 `.blue` / `.red` / `.green` 等系统色 | 改用 `@Environment(\.lgThemeTokens)` 的 `theme.accent`、`theme.danger`、`theme.success`、`theme.highlight` 等语义色。 |
| 同一页面弹出超过 3 个 `.tinted` 玻璃控件控制台有提示 | 触发 `LGTintedBudget` 设计预算提示 | `.tinted` 建议仅用于主行动点，常规控件使用 `.regular`；测试或独立面板可通过 `.lgTintedBudget(...)` 隔离作用域。 |

---

## 18. 本地开发、测试与预览

### Swift（macOS / iOS）

```bash
# 编译全部目标（macOS）
swift build

# 运行全部 Debug 单元测试（11 个套件，86 项测试）
swift test

# 运行 Release 性能基准测试
swift test -c release --filter PerformanceBenchmarksTests

# 启动交互式组件预览应用
swift run LiquidGlassGallery

# 推荐：以 Release 模式启动最流畅的预览体验
swift build -c release --product LiquidGlassGallery
"$(swift build -c release --show-bin-path)/LiquidGlassGallery"

# iOS Simulator 编译验证（将 <SIM_UDID> 替换为本机可用模拟器 UDID）
xcodebuild build -scheme LiquidGlassUI -destination 'platform=iOS Simulator,id=<SIM_UDID>' -skipPackagePluginValidation -quiet
xcodebuild build -scheme LiquidGlassSettings -destination 'platform=iOS Simulator,id=<SIM_UDID>' -skipPackagePluginValidation -quiet
```

### React 网页版（`web/`）

```bash
cd web
npm ci              # 按锁文件安装依赖
npm run typecheck   # tsc --noEmit
npm test            # Node 内置单元测试（11 项，需 Node 22.6+）
npm run bench       # 核心数学与图表性能基准
npm run build       # 构建生产静态包（web/dist，相对路径 base: './'）
```

---

## 19. 许可证

MIT — 详见 [LICENSE](LICENSE)。
