import React, { useState } from 'react';
import {
  LGActionButton,
  LGActionCard,
  LGAppShell,
  LGButton,
  LGCard,
  LGCopyButton,
  LGFlipCard,
  LGGauge,
  LGGlassSurface,
  LGIcon,
  LGLink,
  LGProgress,
  LGRollingNumber,
  LGScrollView,
  LGSimpleGrid,
  LGSlideToConfirm,
  LGSparkline,
  LGSplitter,
  LGStatisticCard,
  LGSwitch,
  LGTaskProgressCard,
  LGText,
  useLGTheme,
  useLGToast,
  usePresence,
} from '../lib/index.ts';

export type GallerySectionID =
  | 'overview'
  | 'appearance'
  | 'motion'
  | 'forms'
  | 'data'
  | 'nav'
  | 'feedback';

// MARK: - Shared Showcase Components (DemoCard & DemoCodeBlock)

export function DemoCodeBlock({
  code,
  language = 'JSX',
}: {
  code: string;
  language?: string;
}) {
  const { isDark } = useLGTheme();
  return (
    <div
      style={{
        borderRadius: 12,
        overflow: 'hidden',
        border: isDark
          ? '0.6px solid rgba(255, 255, 255, 0.12)'
          : '0.6px solid rgba(15, 23, 42, 0.09)',
        background: isDark ? 'rgba(6, 10, 18, 0.54)' : 'rgba(15, 23, 42, 0.045)',
      }}
    >
      <div
        className="lg-row"
        style={{
          justifyContent: 'space-between',
          padding: '6px 10px 6px 12px',
          borderBottom: isDark
            ? '0.5px solid rgba(255, 255, 255, 0.08)'
            : '0.5px solid rgba(15, 23, 42, 0.07)',
        }}
      >
        <span
          style={{
            fontSize: 10.5,
            fontWeight: 650,
            letterSpacing: '0.06em',
            color: 'var(--lg-fg-subtle)',
            fontFamily: 'var(--lg-font-mono)',
          }}
        >
          {language}
        </span>
        <LGCopyButton value={code} label="复制示例代码" />
      </div>
      <pre
        style={{
          margin: 0,
          padding: '11px 14px',
          overflowX: 'auto',
          fontSize: 12,
          lineHeight: 1.62,
          fontFamily: 'var(--lg-font-mono)',
          color: 'var(--lg-fg)',
        }}
      >
        <code>{code.trim()}</code>
      </pre>
    </div>
  );
}

export function DemoCard({
  id,
  title,
  tags,
  description,
  icon,
  trailing,
  code,
  defaultCodeOpen = false,
  children,
}: {
  id?: string;
  title: string;
  tags?: readonly string[];
  description?: string;
  icon?: string;
  trailing?: React.ReactNode;
  code?: string;
  defaultCodeOpen?: boolean;
  children: React.ReactNode;
}) {
  const { colors, isDark, config } = useLGTheme();
  const [showCode, setShowCode] = useState(defaultCodeOpen);
  const codePresence = usePresence(showCode, 250);
  const instant = config.motion === 'instant';

  return (
    <LGCard id={id} padding={20} style={{ scrollMarginTop: 18 }}>
      <div
        style={{
          display: 'flex',
          alignItems: 'flex-start',
          justifyContent: 'space-between',
          flexWrap: 'wrap',
          gap: 10,
          marginBottom: 14,
        }}
      >
        <div style={{ flex: '1 1 260px', minWidth: 0 }}>
          <div className="lg-row-wrap" style={{ gap: 7, alignItems: 'center' }}>
            {icon && <LGIcon name={icon} size={15} style={{ color: colors.accent, flexShrink: 0 }} />}
            <h2 style={{ margin: 0, fontSize: 15, fontWeight: 650, letterSpacing: '-0.015em' }}>{title}</h2>
            {tags && tags.length > 0 && (
              <div className="lg-row-wrap" style={{ gap: 5 }}>
                {tags.map((tag) => (
                  <span
                    key={tag}
                    style={{
                      fontSize: 11,
                      fontWeight: 550,
                      fontFamily: 'var(--lg-font-mono)',
                      padding: '1.5px 7px',
                      borderRadius: 999,
                      color: colors.accent,
                      background: `color-mix(in srgb, ${colors.accent} ${isDark ? 20 : 11}%, transparent)`,
                      border: `0.6px solid color-mix(in srgb, ${colors.accent} 24%, transparent)`,
                      whiteSpace: 'nowrap',
                    }}
                  >
                    {tag}
                  </span>
                ))}
              </div>
            )}
          </div>
          {description && (
            <div className="lg-text-callout lg-muted" style={{ marginTop: 4, lineHeight: 1.5 }}>
              {description}
            </div>
          )}
        </div>

        {(trailing || code) && (
          <div className="lg-row-wrap" style={{ gap: 8, flexShrink: 0, alignItems: 'center' }}>
            {trailing}
            {code && (
              <button
                type="button"
                className="lg-focusable"
                aria-expanded={showCode}
                onClick={() => setShowCode((s) => !s)}
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 5,
                  padding: '4px 10px',
                  borderRadius: 999,
                  fontSize: 11.5,
                  fontWeight: 550,
                  cursor: 'pointer',
                  color: showCode ? colors.accent : 'var(--lg-fg-muted)',
                  background: showCode
                    ? `color-mix(in srgb, ${colors.accent} ${isDark ? 22 : 12}%, transparent)`
                    : 'color-mix(in srgb, var(--lg-fg) 6%, transparent)',
                  border: `0.6px solid ${showCode ? colors.accent : 'color-mix(in srgb, var(--lg-fg) 14%, transparent)'}`,
                  transition: instant ? 'none' : 'all 150ms ease',
                }}
              >
                <span style={{ fontFamily: 'var(--lg-font-mono)', fontSize: 11 }}>{'</>'}</span>
                <span>{showCode ? '收起代码' : '查看代码'}</span>
              </button>
            )}
          </div>
        )}
      </div>

      <div>{children}</div>

      {code && (
        <div
          style={{
            display: 'grid',
            gridTemplateRows: showCode ? '1fr' : '0fr',
            opacity: showCode ? 1 : 0,
            marginTop: showCode ? 14 : 0,
            transition: instant ? 'none' : 'grid-template-rows 240ms var(--lg-motion-ease), opacity 200ms ease, margin-top 200ms ease',
          }}
        >
          <div style={{ overflow: 'hidden' }}>
            {codePresence.mounted && <DemoCodeBlock code={code} />}
          </div>
        </div>
      )}
    </LGCard>
  );
}

// MARK: - OverviewSection (Landing Page + Quick Start + Typography + Surfaces + Layout)

const QUICKSTART_SNIPPET = `import {
  LGThemeProvider,
  LGPigmentBackground,
  LGCard,
  LGStatisticCard,
  LGButton,
} from './lib';

export function App() {
  return (
    <LGThemeProvider>
      <LGPigmentBackground />
      <LGCard padding={20}>
        <LGStatisticCard title="实时请求" value="12,480" unit="req/s" trend="+14.2%" trendLabel="较上周" />
        <LGButton kind="prominent" style={{ marginTop: 12 }}>立即开始</LGButton>
      </LGCard>
    </LGThemeProvider>
  );
}`;

interface HeroTelemetry {
  activeUsers: number;
  userTrend: string;
  userSpark: number[];
  latencyMs: number;
  latencyTrend: string;
  latencySpark: number[];
  errorRate: number;
  errorTrend: string;
  errorSpark: number[];
  healthScore: number;
  syncProgress: number;
  taskDone: number;
  taskTotal: number;
  taskStage: string;
}

const HERO_SNAPSHOTS: readonly HeroTelemetry[] = [
  {
    activeUsers: 18420,
    userTrend: '+16.4%',
    userSpark: [112, 128, 125, 144, 152, 168, 179, 184],
    latencyMs: 11.4,
    latencyTrend: '0.0%',
    latencySpark: [11.6, 11.4, 11.5, 11.4, 11.3, 11.5, 11.4, 11.4],
    errorRate: 0.18,
    errorTrend: '-0.06%',
    errorSpark: [0.34, 0.29, 0.31, 0.26, 0.24, 0.22, 0.2, 0.18],
    healthScore: 94,
    syncProgress: 0.76,
    taskDone: 38,
    taskTotal: 50,
    taskStage: '正在同步 14 套光学色系与玻璃令牌',
  },
  {
    activeUsers: 24960,
    userTrend: '+28.9%',
    userSpark: [134, 148, 162, 180, 198, 215, 232, 250],
    latencyMs: 9.8,
    latencyTrend: '-14.0%',
    latencySpark: [13.2, 12.6, 11.9, 11.2, 10.8, 10.4, 10.1, 9.8],
    errorRate: 0.12,
    errorTrend: '持平',
    errorSpark: [0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12],
    healthScore: 98,
    syncProgress: 0.92,
    taskDone: 46,
    taskTotal: 50,
    taskStage: '已完成深浅双模式 WCAG AA 对比度校准',
  },
  {
    activeUsers: 14850,
    userTrend: '+6.2%',
    userSpark: [120, 118, 126, 130, 136, 138, 144, 149],
    latencyMs: 14.6,
    latencyTrend: '+2.1%',
    latencySpark: [12.8, 13.0, 13.4, 13.8, 14.1, 14.3, 14.5, 14.6],
    errorRate: 0.24,
    errorTrend: '-0.03%',
    errorSpark: [0.38, 0.35, 0.32, 0.3, 0.28, 0.27, 0.25, 0.24],
    healthScore: 86,
    syncProgress: 0.58,
    taskDone: 29,
    taskTotal: 50,
    taskStage: '正在同步双轨光学材质与柔和极光光晕',
  },
];

export function OverviewSection({
  onNavigate,
  onOpenPalette,
}: {
  onNavigate?: (id: GallerySectionID) => void;
  onOpenPalette?: () => void;
}) {
  const { colors, isDark, usesDynamicGlass } = useLGTheme();
  const { push } = useLGToast();
  const [clearDims, setClearDims] = useState(false);
  const [snapIdx, setSnapIdx] = useState(0);
  const [scrollEvents, setScrollEvents] = useState(3);
  const telemetry = HERO_SNAPSHOTS[snapIdx];

  const cycleTelemetry = () => {
    setSnapIdx((i) => (i + 1) % HERO_SNAPSHOTS.length);
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Inspiring Hero + Live Interactive Dashboard Preview */}
      <LGCard
        id="demo-hero"
        padding={24}
        elevated
        style={{
          scrollMarginTop: 18,
          background: isDark
            ? `radial-gradient(circle at 90% 10%, color-mix(in srgb, ${colors.accent} 20%, transparent), transparent 52%), radial-gradient(circle at 8% 92%, color-mix(in srgb, ${colors.accentSecondary} 14%, transparent), transparent 48%)`
            : `radial-gradient(circle at 90% 10%, color-mix(in srgb, ${colors.accent} 14%, transparent), transparent 54%), radial-gradient(circle at 8% 92%, color-mix(in srgb, ${colors.accentSecondary} 10%, transparent), transparent 48%)`,
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', flexWrap: 'wrap', gap: 14 }}>
          <div style={{ flex: '1 1 380px', minWidth: 0 }}>
            <div
              className="lg-row-wrap"
              style={{ gap: 8, marginBottom: 10 }}
            >
              <span
                style={{
                  fontSize: 11,
                  fontWeight: 650,
                  padding: '3px 10px',
                  borderRadius: 999,
                  color: colors.accent,
                  background: `color-mix(in srgb, ${colors.accent} ${isDark ? 22 : 13}%, transparent)`,
                  border: `0.6px solid color-mix(in srgb, ${colors.accent} 28%, transparent)`,
                }}
              >
                React 19 · 零第三方 UI 依赖 · 14 套同步色系
              </span>
              <span className="lg-text-caption lg-muted">
                当前渲染：{usesDynamicGlass ? '液态玻璃折射' : '经典实底回退'}
              </span>
            </div>
            <h1 style={{ margin: 0, fontSize: 24, fontWeight: 720, letterSpacing: '-0.025em', lineHeight: 1.25 }}>
              通透克制的液态玻璃组件体系
            </h1>
            <p className="lg-text-callout lg-muted" style={{ margin: '8px 0 0', maxWidth: 640, lineHeight: 1.6 }}>
              所有组件共享原生 CSS Variables 与 WCAG 对比度保障，开箱即得滚动画数、12 类交互图表、高密度表格与 14 套实时可切换主题。右上角「快速换肤」随时切换全局色系。
            </p>
          </div>

          <div className="lg-row-wrap" style={{ gap: 8, alignItems: 'center' }}>
            <LGButton kind="prominent" leadingIcon="refresh" onClick={cycleTelemetry}>
              随机刷新实时数据
            </LGButton>
            {onNavigate && (
              <LGButton leadingIcon="paintpalette" onClick={() => onNavigate('appearance')}>
                完整外观定制
              </LGButton>
            )}
            {onOpenPalette && (
              <LGButton leadingIcon="search" onClick={onOpenPalette}>
                ⌘K 搜组件
              </LGButton>
            )}
          </div>
        </div>

        {/* Live Animated Dashboard Strip */}
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
            gap: 12,
            marginTop: 20,
            alignItems: 'stretch',
          }}
        >
          <LGStatisticCard
            title="实时在线会话"
            numericValue={telemetry.activeUsers}
            unit="人"
            trend={telemetry.userTrend}
            trendLabel="较昨日"
            icon="users"
            sparkline={telemetry.userSpark}
          />
          <LGStatisticCard
            title="主渲染帧延迟"
            numericValue={telemetry.latencyMs}
            decimals={1}
            unit="ms"
            trend={telemetry.latencyTrend}
            trendLabel="基线对比"
            icon="zap"
            sparkline={telemetry.latencySpark}
          />
          <LGStatisticCard
            title="异常率"
            numericValue={telemetry.errorRate}
            decimals={2}
            unit="%"
            trend={telemetry.errorTrend}
            trendLabel="近 24 小时"
            icon="success"
            sparkline={telemetry.errorSpark}
          />
        </div>

        {/* Live Progress Optical Strip (contrasts Liquid Glass ON vs Classic OFF on landing) */}
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
            gap: 12,
            marginTop: 12,
            alignItems: 'stretch',
          }}
        >
          <LGCard
            padding="12px 14px"
            style={{
              display: 'flex',
              flexDirection: 'column',
              justifyContent: 'space-between',
              gap: 6,
              minWidth: 0,
            }}
          >
            <div className="lg-row" style={{ justifyContent: 'space-between', gap: 8 }}>
              <span className="lg-text-callout lg-muted" style={{ fontWeight: 550 }}>系统健康度</span>
              <span className="lg-tabular" style={{ fontSize: 12, color: colors.accent, fontWeight: 650 }}>
                <LGRollingNumber value={telemetry.healthScore} suffix=" / 100" />
              </span>
            </div>
            <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', flex: 1 }}>
              <LGGauge value={telemetry.healthScore} label="综合评分" size={104} />
            </div>
          </LGCard>
          <LGTaskProgressCard
            title="光学资源构建"
            isActive
            statusText={usesDynamicGlass ? '液态流光' : '经典实底'}
            current={telemetry.taskDone}
            total={telemetry.taskTotal}
            activeItemName={telemetry.taskStage}
          />
          <LGCard
            padding="12px 14px"
            style={{ display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: 10, minWidth: 0 }}
          >
            <LGProgress progress={telemetry.syncProgress} label="玻璃折射同步" />
            <LGProgress progress={0.92} status="success" label="对比度校验" />
          </LGCard>
        </div>
      </LGCard>

      {/* 3-Step Quick Start */}
      <DemoCard
        id="demo-quickstart"
        title="3 步快速上手"
        tags={['<LGThemeProvider />', '<LGPigmentBackground />', '<LGCard />']}
        description="无需配置 Tailwind 或额外样式预处理器，引入 Provider 后即可直接组合所有液态玻璃组件。"
        icon="sparkles"
      >
        <LGSimpleGrid minItemWidth={210} gap={12} style={{ marginBottom: 14 }}>
          {[
            { step: '01', name: '包裹主题 Provider', desc: '使用 <LGThemeProvider> 注入 14 套色系、深浅色与圆角动效令牌。' },
            { step: '02', name: '铺设流动光学底景', desc: '放置 <LGPigmentBackground />，滚动时自动节流且支持关闭玻璃回退。' },
            { step: '03', name: '按需组合业务组件', desc: '直接引入卡片、表单、统计指标或 12 类 SVG 图表，自动响应主题变化。' },
          ].map((item) => (
            <div
              key={item.step}
              className="lg-subtle-fill"
              style={{ padding: '12px 14px', borderRadius: 12, display: 'flex', flexDirection: 'column', gap: 4 }}
            >
              <span className="lg-tabular" style={{ fontSize: 11, fontWeight: 700, color: colors.accent }}>
                STEP {item.step}
              </span>
              <div style={{ fontSize: 13.5, fontWeight: 650 }}>{item.name}</div>
              <div className="lg-text-caption lg-muted" style={{ lineHeight: 1.5 }}>{item.desc}</div>
            </div>
          ))}
        </LGSimpleGrid>
        <DemoCodeBlock code={QUICKSTART_SNIPPET} />
      </DemoCard>

      {/* Clickable Category Navigator */}
      {onNavigate && (
        <DemoCard
          id="demo-categories"
          title="组件全景导览"
          description="点击下方任一分类直达对应交互演示，或随时按 ⌘K 按中英文名称搜索任意组件与配色。"
          icon="grid"
        >
          <LGSimpleGrid minItemWidth={240} gap={10}>
            <LGActionCard
              title="外观与定制"
              subtitle="14 色系 · 透明度 · 子树覆写"
              tagText="Theme"
              icon="paintpalette"
              onClick={() => onNavigate('appearance')}
            />
            <LGActionCard
              title="基础与动效"
              subtitle="异步防连点 · 滑动确认 · 3D 翻转"
              tagText="Motion"
              icon="sparkles"
              tint={colors.accentSecondary}
              onClick={() => onNavigate('motion')}
            />
            <LGActionCard
              title="表单组件"
              subtitle="输入校验 · 多选树 · 滑块与日期区间"
              tagText="Forms"
              icon="sliders"
              tint={colors.chartTertiary}
              onClick={() => onNavigate('forms')}
            />
            <LGActionCard
              title="数据与图表"
              subtitle="滚动画数 · 12 类图表 · 数据网格"
              tagText="Data"
              icon="chart"
              tint={colors.highlight}
              onClick={() => onNavigate('data')}
            />
            <LGActionCard
              title="导航组件"
              subtitle="工具栏 · 余弦程序坞 · 标签页与锚点"
              tagText="Nav"
              icon="signpost"
              tint={colors.info}
              onClick={() => onNavigate('nav')}
            />
            <LGActionCard
              title="反馈与弹层"
              subtitle="6 方位堆栈通知 · 浮层 · 防闪骨架"
              tagText="Feedback"
              icon="bell"
              tint={colors.success}
              onClick={() => onNavigate('feedback')}
            />
          </LGSimpleGrid>
        </DemoCard>
      )}

      {/* Typography */}
      <DemoCard
        id="demo-typography"
        title="字体与排版规范"
        tags={['<LGText />', '<LGLink />']}
        description="统一标题阶梯、等宽数字对齐（tabular-nums）与 11px 可读性底线，全局跟随 fontScale 与 fontDesign。"
        icon="textformat"
        code={`<LGText variant="largeTitle">Large Title</LGText>
<LGText variant="body">正文内容</LGText>
<LGText variant="metric" tone="accent">99.4%</LGText>
<LGLink href="https://example.com" external>外部链接</LGLink>`}
      >
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          <LGText variant="largeTitle">Large Title · 液态玻璃组件库</LGText>
          <LGText variant="title">Title · 光学折射与无界流动背景</LGText>
          <LGText variant="headline">Headline · 三态分离：悬停 / 选中 / 键盘焦点</LGText>
          <LGText variant="body">Body · 所有视觉变量由 <code>lg-export-tokens</code> 导出并与原生令牌 100% 同步。</LGText>
          <LGText variant="callout" tone="secondary">Callout · 次级说明文字保持柔和对比度，不抢占主层级视觉重心。</LGText>
          <LGText variant="caption" tone="tertiary">Caption · 11px 辅助信息、时间戳与徽章文案。</LGText>
          <div className="lg-row-wrap" style={{ gap: 18, marginTop: 4 }}>
            <LGText variant="metric" tone="accent">99.4%</LGText>
            <LGText variant="code">--lg-accent: {colors.accent}</LGText>
            <LGLink href="https://github.com/jiliang6666/LiquidGlassUI" external>查看仓库</LGLink>
          </div>
        </div>
      </DemoCard>

      {/* Glass Surface Variants */}
      <DemoCard
        id="demo-surfaces"
        title="液态玻璃材质变体"
        tags={['<LGGlassSurface />']}
        description="提供 regular（常规）、clear（高透通感）与 tinted（主题着色）三种材质；关闭液态玻璃时自动回退为实底表面。"
        icon="sparkles"
        trailing={
          <div className="lg-row" style={{ gap: 8 }}>
            <span className="lg-text-caption lg-muted">Clear 压暗底图</span>
            <LGSwitch checked={clearDims} onChange={setClearDims} size="small" />
          </div>
        }
        code={`<LGGlassSurface variant="regular" cornerRadius={16} padding={16} interactive>常规光学玻璃</LGGlassSurface>
<LGGlassSurface variant="clear" dimsBackdrop cornerRadius={16} padding={16}>高透通感玻璃</LGGlassSurface>
<LGGlassSurface variant="tinted" cornerRadius={16} padding={16}>主题着色玻璃</LGGlassSurface>`}
      >
        <LGSimpleGrid minItemWidth={210} gap={14}>
          <LGGlassSurface variant="regular" cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Regular · 常规光学玻璃</div>
            <div className="lg-text-caption lg-muted" style={{ marginTop: 4 }}>适用于工具栏、浮层、Toast 与常驻操作面板。</div>
          </LGGlassSurface>
          <LGGlassSurface variant="clear" dimsBackdrop={clearDims} cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Clear · 高透通感玻璃</div>
            <div className="lg-text-caption" style={{ opacity: 0.78, marginTop: 4 }}>适合叠加在海报、渐变或视频画面上方。</div>
          </LGGlassSurface>
          <LGGlassSurface variant="tinted" tint={colors.accent} cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Tinted · 主题着色玻璃</div>
            <div className="lg-text-caption" style={{ opacity: 0.8, marginTop: 4 }}>用于关键确认操作与强调型状态卡。</div>
          </LGGlassSurface>
        </LGSimpleGrid>
      </DemoCard>

      {/* Layout Primitives & Pull-to-Refresh ScrollView */}
      <DemoCard
        id="demo-layout"
        title="三栏应用壳、可拖分栏与刷新滚动容器"
        tags={['<LGAppShell />', '<LGSplitter />', '<LGScrollView />']}
        description="边到边无界三栏壳、全局坐标可拖分栏（双击重置 50%），以及独立的下拉/点击刷新滚动区。"
        icon="sidebarLeft"
        code={`<LGAppShell height={146} sidebar={...} content={...} inspector={...} />
<LGSplitter height={116} first={...} second={...} />
<LGScrollView refreshTitle="刷新动态流" onRefresh={fetchLatest}>...</LGScrollView>`}
      >
        <LGSimpleGrid cols={1} gap={14}>
          <LGAppShell
            height={146}
            sidebar={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>导航栏</span><span className="lg-text-caption lg-muted">总览</span><span className="lg-text-caption lg-muted">组件</span><span className="lg-text-caption lg-muted">设置</span></div>}
            content={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>主内容区</span><span className="lg-text-caption lg-muted">边到边连续流动背景贯穿侧栏、正文与右侧检查器，无硬分割盒。</span></div>}
            inspector={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>检查器</span><span className="lg-text-caption lg-muted">选中项属性与实时令牌。</span></div>}
          />
          <LGSimpleGrid minItemWidth={300} gap={14}>
            <LGSplitter
              height={128}
              first={<div><div style={{ fontWeight: 600, fontSize: 12.5 }}>左侧面板</div><div className="lg-text-caption lg-muted">拖动中间手柄自由调整比例（双击重置为 50%），采用全局坐标无抖动。</div></div>}
              second={<div><div style={{ fontWeight: 600, fontSize: 12.5 }}>右侧面板</div><div className="lg-text-caption lg-muted">支持经典回退模式下的顺滑拖拽。</div></div>}
            />
            <div
              className="lg-subtle-fill"
              style={{ borderRadius: 14, overflow: 'hidden', height: 128, display: 'flex', flexDirection: 'column' }}
            >
              <LGScrollView
                refreshTitle="点击刷新动态流"
                onRefresh={async () => {
                  await new Promise((r) => setTimeout(r, 550));
                  setScrollEvents((n) => n + 1);
                  push({ title: '动态流已刷新', tone: 'success' });
                }}
                style={{ padding: 10 }}
              >
                <div className="lg-row" style={{ justifyContent: 'space-between', marginBottom: 6 }}>
                  <span style={{ fontSize: 12.5, fontWeight: 600 }}>LGScrollView 独立刷新容器</span>
                  <span className="lg-text-caption lg-tabular lg-muted">已拉取 {scrollEvents} 次</span>
                </div>
                <LGSparkline values={[12, 18, 15, 24, 29, 26, 35, 38]} width="100%" height={36} />
              </LGScrollView>
            </div>
          </LGSimpleGrid>
        </LGSimpleGrid>
      </DemoCard>
    </div>
  );
}

// MARK: - MotionSection

export function MotionSection() {
  const { colors } = useLGTheme();
  const { push } = useLGToast();
  const [flipped, setFlipped] = useState(false);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <DemoCard
        id="demo-async-action"
        title="异步防连点按钮与惯性滑动确认"
        tags={['<LGActionButton />', '<LGSlideToConfirm />']}
        description="内置异步态锁定、失败摇晃反馈与高风险操作滑动确认，开启或关闭液态玻璃均稳定跟手。"
        icon="hand"
        code={`<LGActionButton title="提交发布任务" icon="send" onAction={async () => await publish()} />
<LGSlideToConfirm title="滑动清空本地缓存" tint={colors.danger} onConfirm={clearCache} />`}
      >
        <div className="lg-row-wrap" style={{ gap: 14, marginBottom: 16 }}>
          <LGActionButton
            title="提交发布任务"
            icon="send"
            onAction={async () => {
              await new Promise((r) => setTimeout(r, 900));
              push({ title: '任务已完成', message: '已执行异步防连点动作', tone: 'success' });
            }}
          />
          <LGActionButton
            title="模拟失败重试"
            icon="warning"
            tint={colors.danger}
            onAction={async () => {
              await new Promise((r) => setTimeout(r, 700));
              throw new Error('simulated');
            }}
          />
        </div>
        <div style={{ maxWidth: 420 }}>
          <LGSlideToConfirm
            title="滑动清空本地缓存"
            pendingTitle="正在清理…"
            confirmedTitle="已清空缓存"
            tint={colors.danger}
            onConfirm={async () => {
              await new Promise((r) => setTimeout(r, 700));
              push({ title: '缓存已清空', message: '已验证滑动确认在两种模式下均可拖动', tone: 'warning' });
            }}
          />
        </div>
      </DemoCard>

      <DemoCard
        id="demo-elevation-flip"
        title="海拔阴影层级与 3D 翻转卡片"
        tags={['.lg-elev-0..4', '<LGFlipCard />']}
        description="五档渐进海拔阴影跟随全局阴影强度倍率；LGFlipCard 使用 preserve-3d 实现正反面自然翻转。"
        icon="layers"
        code={`<LGFlipCard
  isFlipped={flipped}
  onToggle={() => setFlipped((f) => !f)}
  front={<LGCard padding={18}>正面内容</LGCard>}
  back={<LGCard padding={18} tint={colors.accent}>背面详情</LGCard>}
/>`}
      >
        <LGSimpleGrid minItemWidth={140} gap={14}>
          {[0, 1, 2, 3, 4].map((lv) => (
            <div
              key={lv}
              className={`lg-elev-${lv}`}
              style={{
                padding: 16,
                borderRadius: 14,
                background: 'rgba(var(--lg-card-tint-rgb), 0.72)',
                border: '0.6px solid color-mix(in srgb, var(--lg-border) 55%, transparent)',
                textAlign: 'center',
              }}
            >
              <div style={{ fontWeight: 650 }}>Level {lv}</div>
              <div className="lg-text-caption lg-muted">海拔层级</div>
            </div>
          ))}
        </LGSimpleGrid>

        <div style={{ marginTop: 18, maxWidth: 340 }}>
          <LGFlipCard
            isFlipped={flipped}
            onToggle={() => setFlipped((f) => !f)}
            front={
              <LGCard padding={18} elevated>
                <div style={{ fontWeight: 650 }}>点击翻转卡片（正面）</div>
                <div className="lg-text-caption lg-muted" style={{ marginTop: 6 }}>使用 CSS 3D preserve-3d 与弹性缓动。</div>
              </LGCard>
            }
            back={
              <LGCard padding={18} elevated tint={colors.accent}>
                <div style={{ fontWeight: 650 }}>卡片背面详情</div>
                <div className="lg-text-caption lg-muted" style={{ marginTop: 6 }}>再次点击平滑翻回正面。</div>
              </LGCard>
            }
          />
        </div>
      </DemoCard>
    </div>
  );
}
