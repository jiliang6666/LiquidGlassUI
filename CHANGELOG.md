# Changelog

本文件记录 `LiquidGlassUI` 的所有重要变更，格式遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [Unreleased]

## [0.1.1] - 2026-12-25

### 新增

- **新增 2 套淡雅浅色主题（内置色系扩展至 16 套）**：
  - `suwu`（素雾微光：雾白青灰 · 晨露蓝 · 软银）与 `ruanmi`（暖杏轻纱：米白亚麻 · 浅燕麦 · 柔雾杏），并在 Web 端新增「淡雅浅色」色系分组；同步通过 `lg-export-tokens` 重新导出 `tokens.json` 与 `liquid-glass.css`。
  - `LGThemeResolver` 针对高亮度浅色主色自动压深深色模式画布与卡片微染，确保全部 16 套色系在浅/深/增强对比度模式下均保持 WCAG 对比度且不改变既有 14 套色系。
  - GitHub Pages 网页版默认主题切换为浅色模式的 **素雾微光（`suwu`）**（`STORAGE_KEY` 升级为 `v2`，`index.html` 预设属性防闪屏）；Swift 原生端默认色系仍为 **云山积雪（`yunshan`）**。
- **双端通用业务卡片补齐**：
  - Swift 与 React 双端新增 `LGActionCard`（图标徽章、标题、状态胶囊、副标题/标签与右侧箭头）、`LGTaskProgressCard`（标题/状态、等宽百分比、渐变进度条、当前条目与底部统计胶囊）及纯函数辅助 `LGTaskProgressMath`。
  - React 端新增 `LGPosterCardContent`（与 Swift 对齐的 `2:3` 海报骨架、双行截断标题与 `standard` / `compact` 预设），并扩展 `LGIconBadge` 支持 `imageSrc` 图片加载与失败自动回退 SVG 图标。
- **文档、截图与演示页升级**：
  - 根 `README.md` 与 `web/README.md` 同步 16 套色系、最新性能数据与测试数，并重拍 macOS 原生及 React 网页版演示截图（新增 `docs/screenshots/web-overview.png`）。
  - 简化双端 `LGAppearanceSettingsPanel` 高级调色为 6 个核心角色（保留可选展开的 19 项专家角色），优化总览与指标卡片网格布局。

### 修复与优化

- **液态玻璃光学与双轨进度/仪表重绘**：优化双端弧形玻璃边框与键盘触发焦点光环；重绘进度条、进度环、仪表盘、活动圆环与滑块（液态玻璃开启采用纯极光双色渐变与柔光，关闭切换为纯平单色哑光零光晕）。
- **双端滚动与渲染性能优化**：
  - SwiftUI 端移除根级 `@Published pointerScrolling` 环境广播，`LGScrollView` 采用原生 `.onScrollGeometryChange` / `.onScrollPhaseChange`，`LGTooltipAnchorBridge` 改为仅悬停时懒挂载，`LGDataGrid` 预计算列宽并隔离单行悬停，未溢出时不嵌套纵向滚动；macOS `-O Release` 实测「数据与图表」主线程活跃采样下降 **56.5%**，稳态往返滚动 CPU 渐变着色 `rgba64_shade` 降至 **0**。
  - 双端 `LGRollingNumber`、`LGStatistic`、`LGStatisticCard`、`LGGauge`、`LGActivityRings` 默认 `animatesOnAppear` / `animateOnMount = false`，消除滚入视口与切页时的并发动画风暴与数字重影（动态数值更新仍保留平滑过渡）。
  - React 端将实时 `<feTurbulence>` 噪点与 SVG `drop-shadow` 滤镜替换为静态纹理与矢量光晕底描边，图表页默认展示「趋势序列」（可切换「全部 12 类」），移除大卡片的 `content-visibility: auto` 避免滚入卡顿尖峰；ProMotion 120Hz 真机实测全部 12 类图表页达 **120.2 fps**（最差帧 **9.3 ms**）。
- 修复 Swift `LGActionCard` / `LGTaskProgressCard` 与 React `LGCard` 在非标准圆角预设（如 `.pill`）下的圆角二次缩放问题，并消除 Swift 端冗余的 `.accessibilityElement(children: .combine)` 包裹与无显式圆角时的多余环境对象拷贝。
- 修复 React 端 `LGActionCard` 内层 `LGCard` 产生重复 `tabIndex="0"` 嵌套焦点的问题，新增 `disabled` 与 `useLGOverrides()` 支持；修复 `LGIconBadge` 图片加载失败后更新 `imageSrc` 不恢复的缺陷，并补充 `loading="lazy" decoding="async"` 与 `React.memo` 渲染优化。
- 重新基于公共源 `https://registry.npmjs.org` 生成 `web/package-lock.json`，修复 GitHub Pages 自动部署流程。
- 单元测试总数提升至 Swift **89 项**（11 个套件）、Web **13 项**。

## [0.1.0] - 2026-12-22

首个开源预发布版本。

### 新增

- **核心模块 `LiquidGlassCore`（纯 Foundation，零外部依赖）**：
  - `LGColor`：支持 3/4/6/8 位 Hex 解析、线性 sRGB 混色、WCAG 2.x 相对亮度对比度、O(1) 闭式对比度自动校正与 OKLab 感知色差。
  - `LGPaletteCatalog`：内置 14 套色系（8 套经典矿彩 + 6 套现代撞色），支持线程安全的自定义色系注册与旧背景色迁移。
  - `LGAppearancePreferences` / `LGThemeResolver`：带 Schema 版本校验与写保护的外观配置模型，以及分层缓存（透明度/强度标量解耦、O(1) 环形淘汰）的语义色解析器。
  - `LGAppearanceStorage`：内置内存、`UserDefaults` 与原子写入 `JSON` 文件 3 种存储实现。
  - `LGDesignMetrics` 与无头交互/悬停状态机。
- **SwiftUI 组件库 `LiquidGlassUI`（macOS 14+ / iOS 17+，Swift 6.0 严格并发）**：
  - 双轨玻璃表面与 `LGPigmentBackground`（双端统一的缓存 `192×192` 12 段高斯衰减 `CGGradient` 纹理 + GPU `CALayer` 漂移，低版本与减少透明度模式自动降级）。
  - 统一焦点与即时提示系统（`LGFocusButton`、`LGFocusVisibilityModel`、`.lgInputFocusRing()`、macOS 无延迟胶囊 Tooltip）。
  - 完整组件集：表单与输入（36 个控件）、导航、反馈、数据展示、交互模式（命令面板、通知中心、撤销栈、异步操作按钮、滑动确认、工具栏/Dock、虚拟化网格）以及 12 类纯 SwiftUI 图表（含 `LGChartSyncGroup` 多图联动与无障碍数据表切换）。
  - 两层自定义契约：`组件显式参数 > .lgOverrides > .lgComponentConfig > 内置默认值`，新增 `LGComponentOverrides.controlHeight` 与 `LGFocusButton.scalesCornerRadius`。
  - 默认简体中文（`zh-Hans`）与英文（`en`）双语本地化，共 209 条词条 1:1 完整对齐。
- **设置面板 `LiquidGlassSettings`**：
  - 开箱即用的 `LGAppearanceSettingsPanel`（外观模式、14 套色卡与色点悬停模块提示、强度/光晕/透明度/柔和度节流滑块、悬浮玻璃实时预览、按浅/深外观独立作用域的高级调色与自定义语义色槽）。
- **跨端导出工具 `lg-export-tokens`**：
  - 支持导出 `tokens.json` 与 `liquid-glass.css`（包含设计度量、19 项语义色变量、浅/深模式与无障碍降级样式）。
- **示例应用 `LiquidGlassGallery`**：
  - 全中文交互式组件预览应用，新增关闭液态玻璃开关以实时预览低版本 macOS 兼容回退效果。
- **React 19 网页版组件库与在线演示（`web/`）**：
  - 基于 React 19 + TypeScript 5 + Vite 6 + 原生 CSS Variables 构建，零额外 UI / CSS / 图标 / 图表框架依赖，直接消费 `lg-export-tokens` 导出令牌。
  - 覆盖 7 大交互分区（外观与定制、总览与排版、基础与动效、表单组件、数据与图表、导航组件、反馈与弹层），支持 14 套唯一色系与 19 色点悬停提示、关闭液态玻璃回退、12 类响应式 SVG 图表、`⌘K` 命令面板、移动端抽屉导航自适应。
  - 新增 `web/tests/core.test.ts`（11 项单元测试）、`web/tests/bench.mjs`（性能基准）以及 `web/vite.config.ts`（`base: './'`）相对路径静态构建配置。
- **GitHub CI 与 Pages 自动部署**：
  - `.github/workflows/ci.yml` 新增 `web` 任务（Node 22 执行 `typecheck` / `test` / `build`）。
  - 新增 `.github/workflows/pages.yml` 自动构建并部署 `web/dist` 至 GitHub Pages。
  - 补充 macOS 原生与 React 网页版组件展示截图至 `docs/screenshots/`，完善中英文文档与接入示例。

### 修复

- 统一 `LGSearchField`（`.compact`）、`.lgBorderedInput` 与 `LGSettingsInputSurface` 的圆角和线宽缩放，消除切换圆角预设时的四角错位。
- 修复多处调用 `LGFocusButton` 时已解析圆角被二次缩放的问题（`.sharp` / `.soft` / `.pill`）。
- 恢复 `LGSwitchTrack` 上的 `.id(usesGlassChrome)`，避免实时切换动态玻璃开关时残留旧图层。
- 补齐 `liquid-glass.css` 中缺失的 `--lg-motion-focus-ring` CSS 变量，与 `tokens.json` 保持一致。
- **深色模式视觉与对比度优化**：新增 `LGColor.adjustedForDarkContrast(against:minimum:)` 闭式色相保持提亮算法；修复深色模式下 `defaultCardTint` 误混入浅色纸底导致卡片发白、`glassBaseAlpha` 过透发灰，以及 `LGWindowBackdropGlass` 未同步 `NSAppearance` 的问题。
- **关闭液态玻璃回退修复**：修复 Swift 端关闭液态玻璃后 `LGSlideToConfirm` 与多处手势拖拽坐标空间/`contentShape` 问题；新增 `LGButtonGlassSurface.prominentFallbackForegroundColor` 保证全部 14 套色系浅/深模式 `.prominent` 按钮均达 WCAG AA 对比度；补充 `LGFloatingGlass` 深色回退作用域与 `LGChartStyle.resolved(usesDynamicGlass:)` 图表降级。
- **React 端无障碍与交互修复**：补齐 `LGCommandPalette`、`LGDrawer`、`LGImageLightbox` 的 `role="dialog"` / `aria-modal` / `aria-label` 与 `LGSelectField` / `LGColorPicker` / `LGCascader` 的 `aria-haspopup` / `aria-expanded`；`LGPopover` 改为支持 `Escape` 关闭；`LGToastCard` 增加 `role="status"` / `role="alert"` 与 `aria-live`；`LGInputOTP` 聚焦时全选以便直接覆盖输入；修正演示页顶栏命令面板按钮重复显示 `⌘` 符号的问题。
- 修复 `LiquidGlassGallery` 侧栏「显示水印」缺失 SF Symbol（`drop.halftone` → `drop.fill`），并将 5 处过期「8 套」文案更新为「14 套」。
- 优化 `LGToastCenter`、图表边界（负值基线、堆叠圆角、零值饼图命中、极值刻度防溢出）以及 `LGDataGrid` / `LGTransfer` / `LGTreeSelect` / `LGAvatar` 性能与缓存。

### 验证范围与已知说明

- 已通过 Swift 端 macOS Debug 全目标编译、`swift test`（11 个套件，**86 项测试**）与 iOS Simulator 编译（`LiquidGlassSettings`）。
- 已通过 React 端 `npm run typecheck`、`npm test`（**11 项测试**）、`npm run build`（`base: './'`），以及桌面（`1280×800`）与移动端（`390×844`）全分区浏览器交互与无障碍复验。
- 尚未在 `macOS 14/15` 实体机、iOS/Android 真机、Safari/Firefox 浏览器上完成真机视觉/触控与 Instruments GPU 帧耗时采样；`Patterns/` 与部分低频容器目前主要响应 `.lgComponentConfig` 与显式参数；GitHub Actions CI 与 GitHub Pages 需在首次推送至 `main` 后于远端确认执行。
