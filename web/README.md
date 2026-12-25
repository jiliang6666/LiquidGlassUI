# LiquidGlassUI · React 版本

与 Swift 版共用同一套设计令牌（由 `lg-export-tokens` 导出），基于 **React 19 + TypeScript 5 + Vite 6 + 原生 CSS Variables** 构建，零额外 UI / CSS / 图标 / 图表框架依赖。

- **在线演示（GitHub Pages）**：[https://jiliang6666.github.io/LiquidGlassUI/](https://jiliang6666.github.io/LiquidGlassUI/)
- **界面截图**：参见仓库根目录 [README.md](../README.md#在线互动演示与实拍截图)。
- **默认主题**：浅色模式 + **素雾微光（`suwu`）**（Swift 原生端默认色系仍为 `yunshan` 云山积雪）。

## 快速开始

```bash
cd web
npm install
npm run dev      # 启动本地开发预览 (http://localhost:5173)
```

## 在 React 应用中使用组件

引入样式表（顺序固定），并用 `LGThemeProvider`、`LGTooltipProvider`、`LGToastProvider` 包裹应用根部：

```tsx
import './styles/generated/liquid-glass.css';
import './styles/base.css';
import './styles/surfaces.css';
import './styles/components.css';
import {
  LGButton,
  LGCard,
  LGPigmentBackground,
  LGThemeProvider,
  LGToastProvider,
  LGTooltipProvider,
  useLGToast,
} from './lib/index.ts';

function Home() {
  const { push } = useLGToast();
  return (
    <div style={{ position: 'relative', minHeight: '100vh', padding: 24 }}>
      <LGPigmentBackground />
      <LGCard interactive style={{ position: 'relative', maxWidth: 480, margin: '0 auto' }}>
        <LGButton kind="prominent" onClick={() => push({ title: '操作已完成', tone: 'success' })}>
          弹出聚合通知
        </LGButton>
      </LGCard>
    </div>
  );
}

export function App() {
  return (
    <LGThemeProvider>
      <LGTooltipProvider>
        <LGToastProvider>
          <Home />
        </LGToastProvider>
      </LGTooltipProvider>
    </LGThemeProvider>
  );
}
```

> 更多组件用法与自定义属性（颜色、圆角、高度、玻璃开关、12 类图表）可参考 `src/gallery/` 中的 7 大分区示例实现。

## 部署到 GitHub Pages

`vite.config.ts` 已设置 `base: './'`，可直接托管在子路径上：

1. 推送至 GitHub `main` 分支。
2. 在仓库 **Settings → Pages → Source** 中选择 **GitHub Actions**。
3. [`.github/workflows/pages.yml`](../.github/workflows/pages.yml) 会在 `web/` 变更或手动触发时自动完成 `typecheck`、`test`、`build` 并发布 `web/dist/`。

## 常用命令

```bash
npm run tokens:export   # 从 ../Sources/LGExportTokens 重新同步 liquid-glass.css 与 tokens.json
npm run typecheck       # TypeScript 严格模式检查
npm test                # 运行纯函数与 16 套色系 WCAG AA 对比度单元测试
npm run build           # 生产构建（输出到 dist/）
npm run preview         # 预览生产构建产物 (http://127.0.0.1:4173)
```

## 目录结构

- `src/styles/generated/`：由 `lg-export-tokens` 自动导出的 `liquid-glass.css` 与 `tokens.json`（请勿手改）
- `src/styles/`：`base.css`、`surfaces.css`、`components.css`
- `src/lib/`：可复用的 React 组件库（统一从 `src/lib/index.ts` 导出）
  - `core/`：色彩对比度 math、16 套色盘解析（含 2 套淡雅浅色）、主题/覆写/图表风格 Context、物理与图表/网格/日历/模糊搜索算法、内联 SVG 图标集
  - `surfaces/`：流动背景画布、噪点纹理、双轨光学卡片、高透/着色玻璃表面、分割线、水印、可拖分栏、3D 翻转卡片
  - `tooltips/`：单实例零延迟无阻塞 Tooltip、安全悬停桥 HoverCard
  - `controls/`：按钮、异步防连点按钮、惯性滑动确认、开关、复选/单选/分段切换、评分、步进、输入框、OTP、标签输入、自动补全、@ 提及、滑块、双端滑块、色盘、级联/树选择/多选下拉、日历/日期区间/时间选择、穿梭框、上传
  - `layout/` & `navigation/`：布局原语、三栏应用壳、侧栏、页头、标签页、面包屑、步骤条、菜单、下拉、分页、回到顶部、悬浮玻璃工具栏、余弦放大程序坞
  - `feedback/`：对话框、抽屉、确认框、气泡确认、分步引导、图片灯箱、`⌘K` 模糊命令面板、一次性提示、6 方位堆栈通知中心、警告/提示条、进度条、300ms 防闪骨架组、空状态、结果页
  - `data/` & `charts/`：头像组、徽章、支持图片回退的 `LGIconBadge`、指标卡、通用操作卡 `LGActionCard`、任务进度卡 `LGTaskProgressCard`、`2:3` 海报骨架 `LGPosterCardContent`、仪表盘、活动圆环、轮播、时间轴、折叠面板、高密度数据网格（排序/Shift 多选/列宽拖拽/展开详情）、12 类响应式 SVG 图表
  - `settings/`：`LGAppearanceSettingsPanel`（16 套色系、6 项核心色点悬停提示与可选 19 角色专家调色、深浅色、液态玻璃开关、透明度/柔和度/动效调节与实时预览）
- `src/gallery/`：7 大分区完整交互演示应用
- `tests/core.test.ts`：Node 内置测试套件（13 项单测，`node --experimental-strip-types --test`）

> 说明：`package.json` 的 `overrides` 将 `rollup` 固定为 `npm:@rollup/wasm-node@4.68.8`，以兼容不同平台与代理源环境下缺失原生二进制可选依赖的情况。
