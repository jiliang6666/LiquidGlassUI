<div align="center">

# LiquidGlassUI

**一套零外部依赖的跨端液态玻璃（Liquid Glass）设计系统与组件库**  
让 macOS / iOS 原生应用与 React 网页共享同一套通透光影、色彩对比度与交互语言。

<p>
  <a href="https://jiliang6666.github.io/LiquidGlassUI/"><img src="https://img.shields.io/badge/Live%20Demo-GitHub%20Pages-1F8A80?style=flat-square&logo=githubpages&logoColor=white" alt="在线演示" /></a>
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0" />
  <img src="https://img.shields.io/badge/Apple-macOS%2014%2B%20%7C%20iOS%2017%2B-3B5B8C?style=flat-square&logo=apple&logoColor=white" alt="macOS 与 iOS" />
  <img src="https://img.shields.io/badge/React-19-20232A?style=flat-square&logo=react&logoColor=61DAFB" alt="React 19" />
  <img src="https://img.shields.io/badge/Version-0.1.1-4B5563?style=flat-square" alt="版本 0.1.1" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-52796F?style=flat-square" alt="MIT 许可证" /></a>
</p>

<p>
  <a href="https://jiliang6666.github.io/LiquidGlassUI/"><strong>在线互动组件库</strong></a> ·
  <a href="#一项目概览与视觉预览">视觉预览</a> ·
  <a href="#二快速开始">快速开始</a> ·
  <a href="#三核心设计体系">设计体系</a> ·
  <a href="#四组件与交互全景">组件全景</a> ·
  <a href="#五工程能力与性能基准">工程与基准</a> ·
  <a href="#六开发指南与常见问题">开发与 FAQ</a>
</p>

</div>

---

## 一、项目概览与视觉预览

**LiquidGlassUI** 专为追求细腻质感、高性能与高可定制性的应用而设计，同时提供 **Swift Package**、**React 19 组件库** 与 **CSS/JSON 设计令牌导出工具**。无论你在做原生桌面/移动应用，还是网页后台与插件页面，都可以开箱获得一致的色彩、圆角、动效与无障碍回退体验。

### 为什么选择 LiquidGlassUI

| 特性 | 它为你解决什么问题 |
| :--- | :--- |
| **零第三方依赖** | Swift 端仅用 `Foundation` / `SwiftUI` 与系统原生框架；React 端仅用 `react` / `react-dom`，不捆绑额外 UI、CSS、图标或图表库。 |
| **双轨液态玻璃** | 内容区采用轻光学渐变底板，长时间阅读干净通透且不拖慢帧率；悬浮工具栏、胶囊与弹窗在 `macOS 26+` / `iOS 26+` 自动启用原生 `.glassEffect(...)`，低版本或关闭开关时平滑回退到高对比度实底。 |
| **16 套高对比度色系** | 内置 8 套东方典雅矿彩、6 套现代撞色与 2 套淡雅浅色（素雾微光、暖杏轻纱），覆盖 19 项语义色角色；切换色系与浅/深外观时自动校准对比度，保障文本与主按钮清晰可读。 |
| **双端同源令牌** | 附带 `lg-export-tokens` 命令行工具，将原生端色盘、间距、圆角与动效参数一键导出为 `tokens.json` 与 `liquid-glass.css`，原生与 Web 视觉始终同步。 |
| **覆盖常用与进阶组件** | 从排版、按钮、表单、导航、反馈弹层到虚拟化数据网格、`⌘K` 命令面板、惯性滑动确认与 12 类矢量图表，一套库即可搭完完整业务界面。 |
| **默认中文 · 双语对齐** | 内置简体中文（`zh-Hans`）与英文（`en`）共 209 条词条 1:1 对齐，无需额外初始化即可匹配系统语言。 |

### 在线互动演示与实拍截图

> [!TIP]
> 无需本地编译，直接打开 **[在线互动组件库](https://jiliang6666.github.io/LiquidGlassUI/)**（默认浅色模式 · **素雾微光 `suwu`**），即可实时体验 7 大分类、16 套色系（含新增「淡雅浅色」）、深浅色与液态玻璃开关、`⌘K` 命令面板、拖拽分栏及 12 类图表。

#### macOS 原生 SwiftUI（`LiquidGlassGallery`）

| 液态玻璃模式 · 素雾微光（工作台总览） | 低版本兼容回退（关闭液态玻璃） |
| :---: | :---: |
| <img src="docs/screenshots/gallery-overview.png" alt="macOS 液态玻璃模式工作台总览" width="100%" /> | <img src="docs/screenshots/gallery-classic-fallback.png" alt="macOS 低版本实底回退效果" width="100%" /> |

#### React 19 网页版（`web/` · GitHub Pages）

| 总览与快速上手（素雾微光 · 默认浅色） | 外观与定制 · 16 套色系（素雾微光 · 淡雅浅色） |
| :---: | :---: |
| <img src="docs/screenshots/web-overview.png" alt="React 总览与快速上手" width="100%" /> | <img src="docs/screenshots/web-appearance-light.png" alt="React 浅色模式与 16 套色系" width="100%" /> |

| 深色模式 · 现代撞色（珊瑚海盐） | 表单与输入控件 |
| :---: | :---: |
| <img src="docs/screenshots/web-appearance-dark.png" alt="React 深色模式珊瑚海盐色系" width="100%" /> | <img src="docs/screenshots/web-forms.png" alt="React 表单与输入控件" width="100%" /> |

| 12 类液态玻璃图表（默认趋势序列） | 导航组件（标签页 · 菜单 · 步骤条 · 分页） |
| :---: | :---: |
| <img src="docs/screenshots/web-charts.png" alt="React 数据展示与 12 类图表" width="100%" /> | <img src="docs/screenshots/web-navigation-dock.png" alt="React 导航组件与分页器" width="100%" /> |

| 反馈弹层与 6 方位聚合通知 | 移动端自适应（`390×844`） |
| :---: | :---: |
| <img src="docs/screenshots/web-feedback-toast.png" alt="React 反馈弹层与聚合通知" width="100%" /> | <img src="docs/screenshots/web-mobile.png" alt="React 移动端自适应效果 (390×844)" width="260" /> |

---

## 二、快速开始

根据你的技术栈选择对应接入方式：

| 接入端 | 运行要求 | 入口模块 / 目录 | 适合场景 |
| :--- | :--- | :--- | :--- |
| **Swift 原生** | Swift `6.0` · `macOS 14+` / `iOS 17+` | `LiquidGlassCore` · `LiquidGlassUI` · `LiquidGlassSettings` | 原生桌面与移动应用 |
| **React 网页** | Node `22.6+`（测试）· React `19` · Vite `6` | [`web/`](web/README.md)（导出入口 `src/lib/index.ts`） | Web 应用、管理台、组件演示站 |
| **纯 HTML / 插件** | 任意现代浏览器 | `lg-export-tokens` 导出产物 | 独立网页、桌面应用内嵌 HTML 插件 |

### 2.1 Swift Package（macOS / iOS）

#### ① 添加依赖

在 `Package.swift` 中引入（也可在 Xcode 通过 **File → Add Package Dependencies…** 添加仓库地址）：

```swift
// swift-tools-version: 6.0
dependencies: [
    .package(url: "https://github.com/jiliang6666/LiquidGlassUI.git", from: "0.1.1"),
    // 本地联调可用：.package(path: "../LiquidGlassUI"),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "LiquidGlassCore", package: "LiquidGlassUI"),     // 仅色彩/主题/存储层
            .product(name: "LiquidGlassUI", package: "LiquidGlassUI"),       // 完整 SwiftUI 组件库
            .product(name: "LiquidGlassSettings", package: "LiquidGlassUI"), // 可选：内置外观设置面板
        ]
    ),
]
```

#### ② 在根场景挂载主题与全局宿主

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
        ]
    )
    @State private var toastCenter = LGToastCenter(maxVisible: 3)
    @State private var messageManager = LGMessageManager()
    @State private var notificationManager = LGNotificationManager()

    var body: some Scene {
        WindowGroup {
            ContentView(toastCenter: toastCenter)
                .lgThemeScope(store: appearance)                     // 注入主题色、光晕参数与外观模式
                .lgComponentConfig(.default)                        // 全局密度 / 圆角 / 动效（可选）
                .lgOverrides(LGComponentOverrides())                // 全局或子树级覆写（可选）
                .lgChartStyle(.liquidGlass)                         // 图表风格（可选）
                .lgFocusVisibilityScope()                           // 键盘导航焦点环与滚动防抖
                .lgToastOverlay(toastCenter, placement: .topCenter) // 全局通知堆栈
                .lgMessageHost(manager: messageManager)
                .lgNotificationHost(manager: notificationManager)
                .focusEffectDisabled()                              // 关闭系统默认蓝框
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}
```

#### ③ 编写首个页面

```swift
struct ContentView: View {
    let toastCenter: LGToastCenter
    @State private var query = ""
    @State private var enabled = true
    @Environment(\.lgThemeTokens) private var theme

    var body: some View {
        ZStack {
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

> [!IMPORTANT]
> 业务视图请统一通过 `@Environment(\.lgThemeTokens)` 读取语义色（如 `theme.accent`、`theme.success`、`theme.warning`、`theme.danger`、`theme.border`），**避免硬编码 `.blue` / `.red` 等系统色**，这样切换 16 套色系及深浅色时全界面才能保持和谐统一。

---

### 2.2 React 19 网页版（`web/`）

#### ① 本地运行演示页

```bash
cd web
npm ci              # 按公共源锁文件安装依赖
npm run dev         # 启动开发服务器 http://localhost:5173
```

#### ② 在 React 页面中接入组件

按固定顺序引入 4 份样式表，并用 `LGThemeProvider`、`LGTooltipProvider`、`LGToastProvider` 包裹应用根部（完整说明见 [web/README.md](web/README.md)）：

```tsx
import { useState } from 'react';
import './styles/generated/liquid-glass.css';
import './styles/base.css';
import './styles/surfaces.css';
import './styles/components.css';
import {
  LGButton, LGCard, LGGlassSlider, LGLineChart, LGPigmentBackground,
  LGThemeProvider, LGToastProvider, LGTooltipProvider, useLGTheme, useLGToast,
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
          <LGButton kind="prominent" onClick={() => push({ title: '已应用外观配置', tone: 'success' })}>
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
          onChange={(v) => { setIntensity(v); updatePreferences({ backgroundIntensity: v / 100 }); }}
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

> 网页版默认以**浅色模式 + 素雾微光（`suwu`）**打开（`LG_DEFAULT_PREFERENCES`），用户切换偏好后会自动保存在 `localStorage` 中。

---

### 2.3 纯 HTML / 插件页面（Token 导出 CLI）

使用内置的 `lg-export-tokens` 工具，将全量或单套色系导出为 JSON 与 CSS 变量：

```bash
# 同时导出 tokens.json 与 liquid-glass.css（全部 16 套色系）
swift run lg-export-tokens --format both --output ./dist-tokens

# 仅导出单套色系 CSS 至标准输出
swift run lg-export-tokens --format css --palette canglan > canglan.css

# 查看全部参数（--format json|css|both、--palette <id|all>、--output|-o <dir>）
swift run lg-export-tokens --help
```

导出的 `liquid-glass.css` 内置间距/圆角/动效变量、全部 19 项语义色、`[data-lg-theme]` 与 `[data-lg-mode="dark"]` 作用域、基础玻璃工具类以及无障碍媒体查询降级：

```html
<html data-lg-theme="canglan" data-lg-mode="dark">
  <head><link rel="stylesheet" href="./dist-tokens/liquid-glass.css" /></head>
  <body>
    <div class="lg-card">与原生端保持一致的色彩与圆角</div>
    <button class="lg-floating-glass lg-focus-ring">悬浮按钮</button>
  </body>
</html>
```

---

## 三、核心设计体系

### 3.1 色彩系统：16 套内置色系与 19 项语义色

Swift 原生端默认色系为 **`yunshan`（云山积雪）**，GitHub Pages 网页演示默认使用浅色模式的 **`suwu`（素雾微光）**。全部色系均包含 19 项语义角色，并支持按 `色系 ID → light / dark → 角色键` 独立覆写，互不影响。

| 典雅矿彩（8 套） | ID | 调性 | 现代撞色（6 套） | ID | 调性 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 碧岫流金 | `bixiu` | 青碧 · 浅绿 · 淡金 | 苍澜炽金 | `canglan` | 深海钴蓝 · 炽烈流金 · 冰湖青 |
| 赭霞凝露 | `zhexia` | 赭粉 · 杏白 · 暖金 | 翡翠丹朱 | `feicui` | 孔雀翡翠 · 丹朱赤红 · 鎏金 |
| **云山积雪**（默认） | `yunshan` | 黛蓝 · 蓝灰 · 雪白 | 暮霄流紫 | `muxiao` | 暮夜靛紫 · 落霞珊瑚 · 湖水青 |
| 青岚紫烟 | `qinglan` | 青碧 · 烟紫 · 米金 | 墨羽松石 | `moyu` | 玄墨青灰 · 绿松石青 · 琥珀铜 |
| 秋崖照晚 | `qiuya` | 深赭 · 浅金 · 灰橄榄 | 琉璃青橙 | `liuli` | 琉璃群青 · 澄橘暖阳 · 碧青 |
| 绛雪疏影 | `jiangxue` | 绛红 · 淡粉 · 雪色 | 珊瑚海盐 | `shanhu` | 珊瑚玫橘 · 海盐青蓝 · 鼠尾草绿 |
| 烟萝映棠 | `yanluo` | 烟紫 · 棠粉 · 素白 | | | |
| 松风留白 | `songfeng` | 墨绿 · 灰绿 · 米纸 | | | |

| 淡雅浅色（2 套 · 新增） | ID | 调性 |
| :--- | :--- | :--- |
| **素雾微光** | `suwu` | 雾白青灰 · 晨露蓝 · 软银（极简清冷留白） |
| **暖杏轻纱** | `ruanmi` | 米白亚麻 · 浅燕麦 · 柔雾杏（温润纸感留白） |

> 高亮度浅色主色在深色模式下会由 `LGThemeResolver` 自动压深画布基调与卡片微染，确保深浅两套外观与增强对比度均通过 WCAG 校验。

<details>
<summary><strong>展开查看：19 项语义色角色、自定义品牌色系、自定义语义色与 <code>LGColor</code> 工具</strong></summary>

#### 19 项语义色角色

| 分类 | 角色键 | 主要作用于 |
| :--- | :--- | :--- |
| 画布与光晕 | `primary`、`secondary`、`companion`、`paper`、`cardTint` | 流动背景光晕、窗口底板与卡片微染 |
| 交互与边框 | `accent`、`accentSecondary`、`highlight`、`icon`、`selection`、`selectionStroke`、`focus`、`border` | 主按钮、选中态、图标、焦点环与细边框 |
| 图表序列 | `chartTertiary`、`chartQuaternary` | 与强调色、高亮色、状态色组成 8 色图表序列 |
| 状态语义 | `info`、`success`、`warning`、`danger` | 提示条、通知、进度条与危险操作 |

#### 注册自定义品牌色系（须在创建 Store 前调用）

```swift
if let primary = LGColor(hex: "#1C4E80"),
   let secondary = LGColor(hex: "#EA6A47"),
   let companion = LGColor(hex: "#0091D5"),
   let paper = LGColor(hex: "#F4F6F9") {
    let brand = LGPalette(
        id: "my_brand",
        name: "极光品牌",
        subtitle: "海蓝 · 暖橘 · 冰青",
        primary: primary, secondary: secondary, companions: [companion], paper: paper,
        cardTint: LGColor(hex: "#EAF0F7"), highlight: LGColor(hex: "#D9822B"),
        chartTertiary: LGColor(hex: "#2B908F"), chartQuaternary: LGColor(hex: "#7E57C2")
    )
    LGPaletteCatalog.register(brand) // 内置色系 ID 受保护，不会被覆盖
}
```

#### 声明业务语义色与 `LGColor` 工具

```swift
let slots = [
    LGCustomColorDescriptor(key: "tag.priority", title: "优先级标签", fallbackHex: "#C43B4B")!,
    LGCustomColorDescriptor(key: "tag.archived", title: "归档状态", fallbackHex: "#6E7F91")!,
]
let store = LGAppearanceStore(storage: storage, customColorDescriptors: slots)
let badgeColor = theme.customColor("tag.priority") // 自动保障 WCAG 对比度
```

- 解析支持 `#RGB` / `#RGBA` / `#RRGGBB` / `#RRGGBBAA`（有无 `#` 均可）
- `mixed(with:amount:)` 线性光 sRGB 混色，过渡自然不发灰
- `contrastRatio(with:)` 计算 WCAG 2.x 相对亮度对比度（`1.0 ~ 21.0`）
- `adjustedForContrast(against:minimum:target:)` O(1) 对比度自动校正，尽量保留色相饱和度
- `perceptualDistanceSquared(to:)` 基于 OKLab 感知色差，用于将旧单色背景匹配到最接近的内置色系

</details>

---

### 3.2 双轨液态玻璃与空间层级

将**大面积内容表面**与**小面积悬浮控件**明确拆分到两条渲染轨道，兼顾通透美感与高帧率可读性：

| 轨道 | 修饰符 | 适用场景 | 设计要点 |
| :--- | :--- | :--- | :--- |
| **轨道 1 · 光学表面** | `.lgCard(radius:tint:elevated:)` | 主内容卡片、表单与图表容器 | 轻渐变微染 + 顶部高光 + 细边框 + 轻阴影，避免内容区大面积重模糊 |
| | `.lgSubtleFill(radius:)` | 次级行、指标块、占位底 | 低存在感衬底 |
| | `.lgPanelGlass(radius:tint:)` | 玻璃面板/弹窗内部嵌合区 | 防止「玻璃叠玻璃」产生双重折射发白 |
| | `.lgPopoverBody()` | 系统 `.popover { }` 根视图 | 不重复绘制圆角外壳，iPad 上保持原生 Popover 形态 |
| **轨道 2 · 动态玻璃** | `.lgFloatingGlass(in:tone:tint:interactive:)` | 悬浮胶囊、HUD、返回顶部 | 搭配 `LGGlassEffectContainer` 合并相邻采样 |
| | `.lgPopoverGlass(radius:)` | 自定义浮层、命令面板、通知卡 | 仅用于自定义浮层，勿套在系统 `.popover` 内部 |
| | `.lgGlass(_:cornerRadius:interactive:)` | 统一玻璃变体 | 支持 `.regular` / `.clear` / `.tinted`（`.tinted` 建议同屏 ≤ 3 处） |
| | `.lgSheetSurface(detent:cornerRadius:)` | 可展开 Sheet | 半高通透玻璃 + 拖拽条；全高平滑过渡为实底保障阅读 |

- **统一 Z 轴层级（`LGLayer`）**：`canvas(0)` → `content(10)` → `shell(100)` → `floating(300)` → `modal(900)` → `toast(1000)`
- **同心圆角与控件阶梯**：`LGConcentric.radius(outer:padding:minimum:)` 自动贴合嵌套圆角；`LGControlSize`（`.small` / `.regular` / `.large`）对应输入框 `26/32/38pt`、按钮 `30/36/42pt`、玻璃按钮 `32/40/48pt`、分段控件 `22/26/32pt`

---

### 3.3 外观状态持久化与设置面板

`LiquidGlassSettings` 提供开箱即用的 **`LGAppearanceSettingsPanel`**，集成外观模式、16 套色卡（底部 6 个核心色点悬停显示作用模块）、背景/卡片透明度与柔和度滑块、悬浮玻璃实时预览，以及精简后的 **6 个核心角色**高级调色（可选展开全部 19 项专家角色与自定义色槽）。

| 内置存储 | 介质 | 特点 |
| :--- | :--- | :--- |
| `InMemoryAppearanceStorage` | 内存（线程安全） | 不落盘，适合 Preview / Demo / 单元测试 |
| `UserDefaultsAppearanceStorage` | `UserDefaults` | 轻量 JSON，适合大多数 macOS / iOS 应用 |
| `JSONFileAppearanceStorage` | 指定 JSON 文件 | `.atomic` 原子替换写入，自动建目录，损坏时保留原文件 |

> [!NOTE]
> **高版本 Schema 写保护**：读取到更高版本 `schemaVersion` 或损坏的 JSON 时，`store.blocksSaving` 会自动置为 `true` 阻止覆写磁盘文件，并通过 `store.warningMessage` 给出可读提示。

```swift
LGAppearanceSettingsPanel(
    selection: Binding(get: { store.active }, set: { store.updateDraft($0) }),
    systemColorScheme: systemColorScheme,
    warningMessage: store.warningMessage,
    isEditable: !store.blocksSaving,
    sliderStyle: .glass, // 或 .system
    customColorSlots: store.customColorDescriptors
) {
    try? store.commitDraft()
}
```

<details>
<summary><strong>展开查看：草稿保存模式、自定义存储协议与旧版配置迁移</strong></summary>

#### 草稿模式（点「保存」落盘，点「取消」还原）

```swift
VStack(spacing: 0) {
    LGAppearanceSettingsPanel(
        selection: Binding(get: { store.active }, set: { store.updateDraft($0) }),
        systemColorScheme: systemColorScheme,
        warningMessage: store.warningMessage,
        isEditable: !store.blocksSaving,
        customColorSlots: store.customColorDescriptors
    )
    .padding(LG.Space.lg)
    LGSoftDivider()
    HStack {
        Spacer()
        LGFocusButton(kind: .bordered) { store.cancelEditing(); dismiss() } label: { _ in Text("取消") }
        LGFocusButton(kind: .prominent, isEnabled: !store.blocksSaving) {
            try? store.commitDraft(); dismiss()
        } label: { _ in Text("保存") }
    }
    .padding(LG.Space.md)
}
.onAppear { store.beginEditing() }
```

#### 实现 `LGAppearanceStorage` 接入 SQLite / Keychain / CloudKit

```swift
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
        try myDB.writeAppearanceData(try JSONEncoder().encode(selection))
    }
}
```

#### 扁平键值解码与旧单色背景迁移

```swift
let decoded = LGAppearancePreferences.decode(
    schemaVersion: row["schema_version"], paletteID: row["palette_id"],
    intensity: row["intensity"], motion: row["motion"], dynamicGlass: row["dynamic_glass"],
    overrides: row["overrides_json"], legacyLightBackground: row["legacy_bg_hex"],
    glow: row["glow"], transparency: row["card_transparency"],
    softness: row["softness"], backgroundTransparency: row["background_transparency"]
)
if decoded.needsRepair && !decoded.futureSchema {
    // 安全写回修复后的 decoded.preferences
}
let nearestID = LGPaletteCatalog.migratedID(legacyLightBackground: "#EEF3F5")
```

</details>

---

### 3.4 全局与局部定制（`.lgComponentConfig` & `.lgOverrides`）

所有基础控件默认带有舒适的尺寸与圆角，同时也开放了统一的四级覆写优先级：  
**组件显式参数 > 最近子树 `.lgOverrides` > `.lgComponentConfig` 全局预设 > 内置默认值**

```swift
var config = LGComponentConfig.default
config.density = .compact            // .compact(0.85x) / .regular(1.0x) / .spacious(1.18x)
config.corners = .soft               // .sharp / .standard / .soft / .pill
config.motion = .snappy              // .instant / .snappy / .smooth / .bouncy
config.fontDesign = .rounded         // .default / .rounded / .serif / .monospaced
config.fontScale = 1.05              // 范围 0.8...1.4
config.borderWidthScale = 1.0        // 范围 0.0...3.0
config.shadowIntensity = 0.8         // 范围 0.0...2.0
config.scrollbarVisibility = .auto   // .auto / .always / .hidden

rootView
    .lgComponentConfig(config)
    .lgOverrides { ov in
        ov.controlSize = .small
        ov.controlHeight = 36        // 单行控件高度（最低 16pt）
        ov.tint = theme.highlight    // 仅影响中性强调态，不会覆盖 danger/warning/success
        ov.cornerRadius = 10         // 显式传值（含 0）不会被全局圆角预设二次缩放
        ov.contentInsets = EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        ov.glassElevation = true
        ov.animationScale = 0.8      // 0...4，设为 0 可关闭动画
    }
```

- **表单控件（`Controls/`，36 个）**：全量接入 `.lgOverrides`，35 个接入 `.lgComponentConfig`；开关、复选、滑块、评分条均支持独立轨道/星标/高度/圆角/着色参数。
- **高频展示、导航、反馈与图表**：`Navigation/`、`Feedback/`、`DataDisplay/`、`Kit/`（16 个组件）及 12 类图表共享基座均已接入 `.lgOverrides`；`Patterns/` 与部分低频容器主要响应 `.lgComponentConfig` 与显式参数。

---

## 四、组件与交互全景

### 4.1 7 大组件分类索引

| 分类 | 代表组件（点击下方折叠块查看全部 150+ 符号） |
| :--- | :--- |
| **基础与排版** | `LGText`（18 档排版层级，11pt 底限）、`LGIcon`、`LGPigmentBackground`、`LGSplitter`、`LGScrollView`、`LGWatermark`、`LGAppShell` |
| **表单与输入** | `LGInput`、`LGSearchField`、`LGSecureField`、`LGInputOTP`、`LGInputTag`、`LGSelectField`、`LGMultiSelect`、`LGCascader`、`LGTreeSelect`、`LGGlassSlider`、`LGRangeSlider`、`LGDateRangePicker`、`LGTimePicker`、`LGColorPicker`、`LGTransfer`、`LGUploadDropzone`、`LGRatingBar` |
| **导航与布局** | `LGSidebar`、`LGPageHeader`、`LGTabs`、`LGSegmentedTabs`、`LGBreadcrumb`、`LGSteps`、`LGDropdown`、`LGPaginationBar`、`LGBacktop`、`LGToolbar`、`LGDock` |
| **数据展示** | `LGStatisticCard`、`LGRollingNumber`、`LGGauge`、`LGActivityRings`、`LGAvatarGroup`、`LGBadge`、`LGDataGrid`、`LGActionCard`、`LGTaskProgressCard`、`LGPosterCardContent`、`LGCarousel`、`LGTimeline`、`LGTree`、`LGDescriptions`、`LGImageLightbox` |
| **反馈与弹层** | `LGDialog`、`LGDrawer`、`LGConfirmationDialog`、`LGPopconfirm`、`LGPopover`、`LGAlert`、`LGNotice`、`LGTip`、`LGToastCenter`、`LGProgress`、`LGSkeletonGroup`、`LGEmptyState`、`LGResult` |
| **交互模式** | `LGFocusButton`、`LGActionButton`（异步防连点）、`LGSlideToConfirm`（惯性滑动确认）、`LGCommandPalette`（`⌘K` 模糊搜索）、`LGHoverCard`、`LGUndoStack` / `LGUndoToast`、`LGTourOverlay` |
| **12 类图表** | 折线、面积、迷你趋势线、复合图、柱状图、环形图、区间条/甘特、瀑布图、散点/气泡、热力矩阵、直方图 + KDE、箱线图 |

<details>
<summary><strong>点击展开：按源码模块列出的完整 Swift 组件与修饰符清单</strong></summary>

- **设计规范（`Tokens/`）**：`LG`、`LGTextStyle`、`LGText`、`LGLink`、`LGIcon`、`LGElevation`、`LGLayer`、`LGConcentric`、`LGControlSize`、`LGPhysics`、`LGMotion`、`LGSurfaceLevel`、`LGComponentConfig`、`LGComponentOverrides`
- **表面与背景（`Surfaces/`）**：`LGPigmentBackground`、`LGNoiseOverlay`、`.lgCard()`、`.lgSheetBackground()`、`.lgSheetPanel()`、`.lgPanelGlass()`、`.lgPopoverGlass()`、`.lgPopoverBody()`、`.lgSubtleFill()`、`.lgFloatingGlass()`、`LGGlassEffectContainer`、`.lgToolbarSurface()`、`.lgSeamlessBottomFade()`、`LGSoftVerticalDivider`
- **焦点与提示（`Focus/`、`Tooltips/`）**：`LGFocusVisibilityModel`、`.lgFocusVisibilityScope()`、`.lgFocusPageActivity()`、`LGFocusButton`、`LGButtonGlassSurface`、`LGCardFloatModifier`、`LGInteractionFeedback`、`LGCardInteractionLayer`、`.lgMenuTrigger()`、`.lgInputFocusRing()`、`.lgBorderedInput()`、`.lgTooltip()`、`LGPopoverPanelController`
- **基础与布局（`Basic/`、`Kit/`）**：`LGScrollView`、`LGSplitter`、`LGDivider`、`LGSoftDivider`、`LGWatermark`、`LGFlowLayout`、`LGContainer`、`LGSimpleGrid`、`LGCenter`、`LGStack`、`LGGroup`、`LGSpacer`、`LGAppShell`
- **玻璃与交互模式（`Patterns/`）**：`LGGlassVariant`、`.lgGlass()`、`LGTintedBudget`、`.lgSheetSurface(detent:)`、`LGActionButton`、`LGSlideToConfirm`、`LGToolbar` / `LGToolbarGroup` / `LGToolbarSpacer` / `LGToolbarButton`、`.lgScrollEdgeFade()`、`LGDock`、`LGCommandPalette`、`LGFuzzy`、`LGCommandRecents`、`LGHoverCard`、`LGTip` / `LGTipStore`、`LGUndoStack` / `.lgUndoShortcuts()` / `LGUndoToast`、`LGToastCenter` / `LGToastStack` / `.lgToastOverlay()`
- **表单与选择（`Controls/`、`Kit/`）**：`LGForm`、`LGFormItem`、`LGInput`、`LGSearchField`、`LGSecureField`、`LGTextEditor`、`LGInputOTP`、`LGInputTag`、`LGAutocomplete`、`LGMentionInput`、`LGSelectField`、`LGMultiSelect`、`LGSegmentedControl`、`LGToggleButton`、`LGToggleGroup`、`LGCascader`、`LGTreeSelect`、`LGSwitch`、`LGCheckbox`、`LGCheckboxGroup`、`LGInputNumber`、`LGRadioGroup`、`LGRatingBar`、`LGStepper`、`LGGlassSlider`、`LGThrottledSlider`、`LGRangeSlider`、`LGCalendar`、`LGDatePicker`、`LGDateRangePicker`、`LGTimePicker`、`LGTimeInput`、`LGColorPicker`、`LGColorPickerPanel`、`LGTransfer`、`LGUploadDropzone`
- **数据展示（`DataDisplay/`、`Kit/`）**：`LGRollingNumber`、`LGStatisticCard`、`LGGauge`、`LGActivityRings`、`LGAvatar`、`LGAvatarGroup`、`LGBadge` / `.lgBadge(...)`、`LGDataGrid`、`LGStatistic`、`LGCountdown`、`LGMetricTile`、`LGMetricBand`、`LGStatPill`、`LGCarousel`、`LGCollapse`、`LGDisclosureCard`、`LGDescriptions`、`LGKeyValueRow`、`LGTimeline`、`LGTree`、`LGDataTable`、`LGTableSurface`、`LGImage`、`LGImageLightbox`、`LGResult`、`LGTourOverlay`、`LGStatusChip`、`LGFilterChip`、`LGTag`、`LGSkeleton`、`LGSkeletonParagraph`、`LGSkeletonGroup`、`LGProgress`、`LGGradientProgressBar`、`LGProgressRing`、`LGPulsingGlow`、`LGPosterCardContent`、`LGEntityRowContent`、`LGEntityRowCard`、`LGActionCard`、`LGTaskProgressCard`、`LGTaskProgressMath`、`LGIconBadge`、`LGInfiniteScrollSentinel`
- **导航组件（`Navigation/`）**：`LGSidebar`、`LGMenu`、`LGPageHeader`、`LGSegmentedTabs`、`LGTabs`、`LGBreadcrumb`、`LGSteps`、`LGDropdown`、`LGAnchor`、`LGAffixContainer`、`LGBacktop`、`LGPaginationBar`、`LGSheetTopBar`、`LGSheetTitle`、`LGSheetIconButton`、`.lgSheetFrame()`、`LGTrailingPanel`、`LGBackSlot`、`LGWindowDragStrip`、`LGWindowAnchor`、iOS `.lgDualEdgeSwipeBack()` / `.lgHorizontalTabSwipe()`
- **反馈组件（`Feedback/`）**：`LGAlert`、`LGNotice`、`LGCallout`、`LGToastManager` / `.lgToastHost()`、`LGMessageManager` / `.lgMessageHost()`、`LGNotificationManager` / `.lgNotificationHost()`、`LGPopconfirm`、`LGPopover`、`.lgDialog()`、`.lgDrawer()`、`.lgConfirmationDialog()`、`LGConfirmationRole`、`LGConfirmationCancelPlacement`、`.lgLoading()`、`LGEmptyState` / `LGUnavailableView` / `LGEmptyPlaceholder`、`LGRefreshWarningBanner`、`LGStatusDetailContent`、`LGCopyButton`、`LGFloatingActionButton`
- **图表组件（`Charts/`）**：`LGLineChart`、`LGBarChart`、`LGAreaChart`、`LGDonutChart`、`LGSparkline`、`LGComposedChart`、`LGScatterChart`、`LGRangeBarChart`、`LGHeatMap`、`LGHistogram`、`LGBoxPlot`、`LGWaterfallChart`、`LGChartSyncGroup`、`LGChartHeader`、`LGChartDataTable`

</details>

### 4.2 12 类矢量图表与多图联动

Swift 端使用纯 SwiftUI `Canvas`/`Path` 绘制，React 端使用零依赖 SVG 绘制；统一支持三种风格（**液态玻璃 / 经典实底 / 极简无框**）、右侧 Y 轴对齐、Fritsch-Carlson 无过冲平滑样条、色彩 + 线型 + 符号双通道编码，以及一键切换无障碍数据表 `LGChartDataTable`。

| 图表家族 | 包含组件 |
| :--- | :--- |
| **趋势类** | `LGLineChart` · `LGAreaChart`（堆叠/区间带） · `LGSparkline` · `LGComposedChart`（面积/柱/线/散点混合，双 Y 轴） |
| **对比类** | `LGBarChart`（分组/堆叠/双向基线） · `LGDonutChart` · `LGRangeBarChart`（区间/甘特） · `LGWaterfallChart` |
| **分布类** | `LGScatterChart`（散点/气泡 + OLS 回归线） · `LGHeatMap`（6 阶单色亮度） · `LGHistogram`（自动分箱 + 高斯 KDE） · `LGBoxPlot`（Tukey 五数 + 离群点） |

```swift
@State private var syncGroup = LGChartSyncGroup()

VStack(spacing: LG.Space.md) {
    LGLineChart(labels: ["周一", "周二", "周三", "周四", "周五"],
                series: [LGLineSeries(name: "请求量", values: [120, 184, 165, 240, 210])],
                title: "请求趋势", syncID: "requests")
    LGBarChart(labels: ["周一", "周二", "周三", "周四", "周五"],
               series: [LGBarSeries(name: "错误数", values: [3, 5, 2, 7, 4])],
               title: "错误分布", syncID: "errors")
}
.lgChartSync(syncGroup)
.lgChartStyle(.liquidGlass)
```

### 4.3 高频交互模式代码片段

<details>
<summary><strong>展开查看：通知中心 · <code>⌘K</code> 命令面板 · 撤销栈 · 防连点与滑动确认 · 通用操作卡/进度卡 · 虚拟化数据网格</strong></summary>

#### 通知中心 `LGToastCenter`（重复聚合、悬停暂停、6 角定位）

```swift
toastCenter.info("正在同步元数据", coalesceKey: "sync.status")
toastCenter.success("同步完成", message: "已更新 24 条记录")
toastCenter.post(
    "发现新版本", message: "点击立即查看更新内容",
    tone: .info, actionTitle: "查看", duration: .zero, // 常驻直到手动关闭
    action: { openReleaseNotes() }
)
```

#### 全局命令面板（`⌘K` + 模糊搜索 + 最近记录）

```swift
@State private var showPalette = false
@State private var recents = LGCommandRecents(maxCount: 5, userDefaults: .standard, storageKey: "myapp.command.recents")

let commands = [
    LGCommandItem(id: "theme.dark", title: "切换深色模式", subtitle: "外观",
                  category: "外观", systemImage: "moon.stars",
                  shortcutHint: "⇧⌘D", keywords: ["dark", "night", "深色"]) { toggleDarkMode() },
]

workspaceView.lgCommandPalette(isPresented: $showPalette, items: commands,
                               placeholder: "搜索命令、页面或设置…",
                               recents: recents, enableShortcut: true)
```

#### 撤销栈与定时撤销提示条

```swift
@State private var undoStack = LGUndoStack(initial: "初始内容", capacity: 50, coalescingWindow: 0.6)
editorView
    .lgUndoShortcuts(canUndo: undoStack.canUndo, canRedo: undoStack.canRedo,
                     onUndo: { _ = undoStack.undo() }, onRedo: { _ = undoStack.redo() })
    .overlay(alignment: .bottom) {
        if showUndoToast {
            LGUndoToast(message: "已删除 1 个项目", duration: 5.0) { _ = undoStack.undo() } onDismiss: { showUndoToast = false }
                .padding(.bottom, LG.Space.lg)
        }
    }
```

#### 异步防连点与惯性滑动确认

```swift
LGActionButton("发布变更", systemImage: "paperplane", minimumPendingDuration: .milliseconds(350)) {
    try await publishChanges()
}
LGSlideToConfirm(title: "滑动以清空缓存", tint: theme.danger, resetsAfter: .seconds(2)) {
    try await clearAllCaches()
}
```

#### 通用操作卡与任务进度卡（`LGActionCard` / `LGTaskProgressCard`）

```swift
LGActionCard(
    title: "色彩令牌同步器",
    subtitle: "v1.2.0",
    tagText: "工具",
    statusText: "已就绪",
    statusTint: theme.success,
    systemImage: "paintpalette"
) { openDetail() }

LGTaskProgressCard(
    title: "资源构建",
    isActive: true,
    statusText: "运行中",
    current: 18,
    total: 24,
    activeItemName: "liquid-glass.css",
    detail: "正在校验对比度"
) {
    HStack(spacing: LG.Space.sm) {
        LGStatPill(count: 16, label: "成功", color: theme.success)
        LGStatPill(count: 2, label: "警告", color: theme.warning)
    }
}
```

#### 虚拟化数据网格 `LGDataGrid`

```swift
LGDataGrid(
    rows: records,
    columns: [
        LGDataGridColumn(id: "name", title: "服务名", width: 180, isPinnedLeading: true,
                         comparator: { $0.name.localizedStandardCompare($1.name) }) { Text($0.name) },
        LGDataGridColumn(id: "latency", title: "延迟 (ms)", width: 110, alignment: .trailing,
                         comparator: { $0.latency < $1.latency ? .orderedAscending : ($0.latency > $1.latency ? .orderedDescending : .orderedSame) }) {
            Text(String(format: "%.1f", $0.latency)).monospacedDigit()
        },
    ],
    density: .regular, striped: true, selectionMode: .multiple,
    selection: $selection, sortState: $sortState, maxHeight: 360,
    detail: { Text("服务详情：\($0.name)") },
    footer: { Text("共 \(records.count) 条记录，已选中 \(selection.count) 项") }
)
```

</details>

---

## 五、工程能力与性能基准

### 5.1 平台适配、无障碍与本地化

| 维度 | 核心能力 |
| :--- | :--- |
| **macOS 专属** | `LGWindowGlassCoordinator` 引用计数安全接管透明窗口 · `LGWindowDragStrip()` 背景拖拽不拦截点击 · `LGWindowAnchor` 获取宿主 `NSWindow` · 无延迟玻璃 `NSPanel` Tooltip（内置 CJK 防截断） |
| **iOS 专属** | `.lgDualEdgeSwipeBack()` 双侧边缘返回 · `.lgHorizontalTabSwipe()` 横滑切 Tab（含防误触保护） · `.lgPopoverBody()` 大屏自适应 Popover · 缓存高斯纹理 + `CABasicAnimation` 节能背景 |
| **无障碍与回退** | 自动响应 `ReduceMotion`、`ReduceTransparency` 与增强对比度（`>= 4.5:1`、边框加粗）；全组件支持键盘导航或 VoiceOver 动作（如滑动确认双击直触发） |
| **双语本地化** | 默认 `zh-Hans`，内置 `Localizable.xcstrings`（209 条词条中英 1:1 对齐）；`LGStrings` 按 `Locale.preferredLanguages` 显式匹配，命令行与预览进程同样生效 |

### 5.2 性能设计与实测基准

- **滚动零阻塞与按需挂载**：
  - SwiftUI 端移除根级 `@Published pointerScrolling` 环境广播，`LGScrollView` 在 macOS 15+ / iOS 18+ 使用原生 `.onScrollGeometryChange` / `.onScrollPhaseChange`；`LGTooltipAnchorBridge` 仅悬停时懒挂载；`LGDataGrid` 预计算列宽并按行隔离悬停，未溢出时不嵌套纵向滚动拦截滚轮。
  - 双端 `LGRollingNumber`、`LGStatistic`、`LGStatisticCard`、`LGGauge`、`LGActivityRings` 默认关闭滚入/挂载入场动画（`animatesOnAppear` / `animateOnMount = false`），避免滚入视口时产生重影与并发渐变重绘，动态更新数值时仍保留完整平滑过渡。
  - React 端使用静态 64×64 噪点纹理替代实时 `<feTurbulence>`、SVG 矢量光晕底描边替代 `drop-shadow` 滤镜，图表页默认展示「趋势序列」（可一键切换「全部 12 类」），并移除大卡片的 `content-visibility: auto` 以避免滚入同步布局尖峰。
- **双端真机滚动实测**：
  - macOS `-O Release`（`120Hz` 连续滚轮采样，「数据与图表」页）：主线程活跃采样从 `803` 降至 `349`（**-56.5%**），`CABackingStoreUpdate_` 从 `186` 降至 `27`（**-85.5%**），稳态往返滚动 CPU 渐变着色 `rgba64_shade` 降至 `0`。
  - React `ego-browser`（ProMotion `120Hz`）：默认趋势序列 `117.1 fps`（平均 `8.54 ms`），全部 12 类 SVG 图表全开 `120.2 fps`（平均 `8.32 ms` / 最差帧 `9.3 ms`），表单组件 `120.0 fps`，外观与定制 `120.5 fps`。
- **双轨进度与仪表美学**：液态玻璃模式下进度条、进度环、仪表盘、活动圆环与滑块采用纯极光双色渐变与柔和光晕；关闭液态玻璃时自动切换为纯平单色哑光与零光晕，兼容状态一目了然。
- **O(1) 对比度求解**：线性亮度解析解替代二分迭代 `pow()`，毫秒级处理上万次色值校正。
- **分层缓存**：`LGThemeResolver` 将色彩计算与透明度滑块解耦（拖滑块零重算）；内置色系零锁 `O(1)` 查找。
- **零 CoreImage 流体背景**：双端统一采用 `192×192`（单纹理约 `147 KB`）12 段高斯衰减 `CGGradient` 缓存纹理与 GPU 漂移，滚动期间自动暂停。
- **组件级缓存**：`LGAvatar` 解码缓存（`32 MB` / `128` 项）；`LGHistogram`、`LGBoxPlot`、`LGDataGrid` 缓存统计与排序索引。

| 基准项 | Swift Release（macOS arm64） | React Web（Node `bench.mjs`） |
| :--- | :---: | :---: |
| 对比度自动校正 × 10,000 | ~`1.97 ms` | ~`6.61 ms` |
| 主题色盘解析（16 × 20 = 320 次） | ~`0.61 ms` | ~`0.51 ms` |
| 透明度 / 强度滑块扫描（320 次） | ~`0.34 ms` | — |
| 流体背景纹理生成（16 × 3 = 48 张） | ~`10.91 ms` | — |
| 单调三次样条（500 点 × 50 轮） | ~`0.24 ms` | ~`8.86 ms` |
| 高斯 KDE 分箱（1,000 × 20 轮） | ~`2.83 ms` | ~`8.37 ms` |
| 箱线图统计（1,000 × 100 轮） | — | ~`12.73 ms` |
| 模糊搜索（500 条 × 40 查询） | ~`32.65 ms` | ~`4.29 ms` |

---

## 六、开发指南与常见问题

### 6.1 仓库目录结构

```text
LiquidGlassUI/
├── Sources/
│   ├── LiquidGlassCore/       # 色彩数学、16 套色系、配置与存储协议（纯 Foundation）
│   ├── LiquidGlassUI/         # SwiftUI 组件全集（14 个功能目录 + 本地化资源）
│   ├── LiquidGlassSettings/   # 外观设置面板与通用表单控件
│   └── LGExportTokens/        # tokens.json / liquid-glass.css 导出 CLI
├── Examples/
│   └── LiquidGlassGallery/    # macOS 交互式 SwiftUI 预览应用
├── Tests/                     # 11 个测试套件，共 89 项 Swift 单元测试与基准
├── web/                       # React 19 + TypeScript 5 + Vite 6 网页版组件库与演示站
│   ├── src/lib/               # 可复用组件库（导出入口 index.ts）
│   ├── src/gallery/           # 7 大分区交互式演示页（GitHub Pages 站点源）
│   └── tests/                 # 13 项纯函数单测（core.test.ts）与性能基准（bench.mjs）
├── docs/screenshots/          # 双端演示截图
└── .github/workflows/         # ci.yml（macOS/iOS/Web）与 pages.yml（GitHub Pages）
```

### 6.2 本地开发、测试与部署命令

| Swift（macOS / iOS） | React 网页版（`web/`） |
| :--- | :--- |
| `swift build` — 编译全部目标 | `cd web && npm ci` — 安装依赖 |
| `swift test` — 11 套件 / **89 项**测试 | `npm run dev` — 开发预览（`:5173`） |
| `swift test -c release --filter PerformanceBenchmarksTests` | `npm run typecheck` — TS 严格检查 |
| `swift run LiquidGlassGallery` — 启动 SwiftUI 预览 | `npm test` — **13 项**单测（Node `22.6+`） |
| `xcodebuild build -scheme LiquidGlassUI -destination 'platform=iOS Simulator,id=<SIM_UDID>' -skipPackagePluginValidation -quiet` | `npm run bench` / `npm run build` / `npm run preview` |

> **GitHub Pages 自动部署**：[`web/vite.config.ts`](web/vite.config.ts) 已配置 `base: './'`，推送至 `main` 的 `web/**` 变更会自动触发 [`.github/workflows/pages.yml`](.github/workflows/pages.yml) 构建并发布到 [https://jiliang6666.github.io/LiquidGlassUI/](https://jiliang6666.github.io/LiquidGlassUI/)。

### 6.3 常见问题排查（FAQ）

| 现象 | 原因 | 解决方法 |
| :--- | :--- | :--- |
| 系统 `.popover` 出现双重圆角或边线 | 在系统 `.popover` 内部误用了 `.lgPopoverGlass()` 或 `.lgCard()` | 根视图统一改用 **`.lgPopoverBody()`** |
| 悬浮控件显示实底而非折射玻璃 | 系统低于 macOS 26 / iOS 26、开启了「减少透明度」或关闭了动态玻璃开关 | 属预期降级行为，可在外观面板查看当前生效状态 |
| 小尺寸色卡缩略图渲染偏慢 | `LGPigmentBackground()` 默认 `allowsWindowGlass: true` | 传入 `allowsWindowGlass: false`，或改用纯径向渐变 |
| macOS `.hiddenTitleBar` 下无法拖窗口 | 未挂载背景拖拽桥接 | 在顶栏/背景区域挂载 `LGWindowDragStrip()` |
| 控件出现系统默认蓝色粗框 | 缺少焦点作用域或未禁用系统焦点环 | 在根视图挂载 `.lgFocusVisibilityScope()` 与 `.focusEffectDisabled()` |
| 切换色系后个别元素颜色不变 | 视图内硬编码了 `.blue` / `.red` / `.green` 等系统色 | 改用 `theme.accent` / `theme.danger` / `theme.success` 等语义色 |
| 同屏多处 `.tinted` 玻璃控制台提示 | 触发 `LGTintedBudget` 设计预算 | `.tinted` 仅用于主行动点，常规控件改用 `.regular` |

### 6.4 更新日志与许可证

- **版本记录**：参见 [CHANGELOG.md](CHANGELOG.md)（当前版本 `0.1.1`）
- **开源协议**：MIT — 详见 [LICENSE](LICENSE)
