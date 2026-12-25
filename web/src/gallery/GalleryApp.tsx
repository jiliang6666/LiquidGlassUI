import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  LG_PALETTE_GROUPS,
  LG_PALETTES,
  LGBacktop,
  LGButton,
  LGCommandPalette,
  LGDialog,
  LGDrawer,
  LGIcon,
  LGIconButton,
  LGPageHeader,
  LGPigmentBackground,
  LGScrollView,
  LGSegmentedControl,
  LGSidebar,
  LGSwitch,
  LGThemeProvider,
  LGToastProvider,
  LGTooltipProvider,
  LGTourOverlay,
  LGWatermark,
  useLGTheme,
  useLGToast,
  type LGAppearanceMode,
  type LGCommandItem,
  type LGCornerPreset,
  type LGSidebarItem,
} from '../lib/index.ts';
import { AppearanceSection } from './AppearanceSection.tsx';
import { DataAndChartsSection } from './DataAndChartsSection.tsx';
import { FormsSection } from './FormsSection.tsx';
import { NavAndFeedbackSection } from './NavAndFeedbackSection.tsx';
import { MotionSection, OverviewSection, type GallerySectionID } from './OverviewAndMotion.tsx';

const SECTION_META: Record<GallerySectionID, { title: string; subtitle: string }> = {
  overview: { title: '总览与快速上手', subtitle: '实时仪表盘预览、3 步快速接入、材质变体与三栏应用壳' },
  appearance: { title: '外观与定制', subtitle: '16 套色系、液态玻璃开关、透明度、圆角、动效与子树覆写' },
  motion: { title: '基础与动效', subtitle: '异步防连点按钮、惯性滑动确认、海拔阴影与 3D 翻转卡片' },
  forms: { title: '表单组件', subtitle: '按钮、选择、步进评分、文本校验、多选树、滑块与双月日期区间' },
  data: { title: '数据与图表', subtitle: '滚动画数、仪表盘、多圈活动环、12 类 SVG 图表与高密度数据网格' },
  nav: { title: '导航组件', subtitle: '悬浮玻璃工具栏、余弦程序坞、标签页、菜单、锚点与分页' },
  feedback: { title: '反馈与弹层', subtitle: '6 方位堆栈通知、悬停卡片、一次性提示、防闪骨架屏与模态窗口' },
};

interface ComponentSearchEntry {
  id: string;
  title: string;
  subtitle: string;
  section: GallerySectionID;
  anchor: string;
  icon: string;
  keywords: string[];
}

const COMPONENT_INDEX: readonly ComponentSearchEntry[] = [
  { id: 'c.hero', title: '实时仪表盘与快速上手', subtitle: 'Overview · Quick Start', section: 'overview', anchor: 'demo-quickstart', icon: 'sparkles', keywords: ['quick start', '入门', '上手', 'LGThemeProvider', 'LGPigmentBackground'] },
  { id: 'c.typography', title: '排版与链接 <LGText />', subtitle: 'LGText / LGLink', section: 'overview', anchor: 'demo-typography', icon: 'textformat', keywords: ['typography', 'text', 'link', '字体', '排版'] },
  { id: 'c.surfaces', title: '玻璃材质表面 <LGGlassSurface />', subtitle: 'Regular / Clear / Tinted', section: 'overview', anchor: 'demo-surfaces', icon: 'sparkles', keywords: ['glass', 'surface', 'card', '材质', '表面'] },
  { id: 'c.layout', title: '应用壳与分栏 <LGAppShell />', subtitle: 'LGAppShell / LGSplitter / LGScrollView', section: 'overview', anchor: 'demo-layout', icon: 'sidebarLeft', keywords: ['shell', 'splitter', 'scrollview', '三栏', '分栏', '刷新'] },
  { id: 'c.actionbtn', title: '异步防连点与滑动确认 <LGActionButton />', subtitle: 'LGActionButton / LGSlideToConfirm', section: 'motion', anchor: 'demo-async-action', icon: 'hand', keywords: ['async', 'slide', 'confirm', '防连点', '滑动确认'] },
  { id: 'c.flip', title: '阴影层级与翻转卡 <LGFlipCard />', subtitle: 'Elevation 0-4 / LGFlipCard', section: 'motion', anchor: 'demo-elevation-flip', icon: 'layers', keywords: ['elevation', 'flip', '3d', '阴影', '翻转'] },
  { id: 'c.buttons', title: '按钮与状态胶囊 <LGButton />', subtitle: 'LGButton / LGPillButton / LGStatusChip / LGFilterChip', section: 'forms', anchor: 'demo-buttons', icon: 'sparkles', keywords: ['button', 'pill', 'chip', 'status', 'filter', '按钮', '胶囊', '状态'] },
  { id: 'c.toggles', title: '开关、单选与分段 <LGSwitch />', subtitle: 'LGSwitch / LGCheckbox / LGRadioGroup / LGSegmentedControl', section: 'forms', anchor: 'demo-toggles', icon: 'sliders', keywords: ['switch', 'checkbox', 'radio', 'segmented', 'toggle', '开关', '单选', '复选', '分段'] },
  { id: 'c.stepper', title: '步进、数值与评分 <LGStepper />', subtitle: 'LGStepper / LGInputNumber / LGRatingBar', section: 'forms', anchor: 'demo-stepper-rating', icon: 'star', keywords: ['stepper', 'number', 'rating', '步进', '评分', '星级'] },
  { id: 'c.inputs', title: '文本、密码、OTP 与标签输入 <LGInput />', subtitle: 'LGInput / LGSearchField / LGSecureField / LGInputOTP / LGInputTag', section: 'forms', anchor: 'demo-inputs', icon: 'search', keywords: ['input', 'search', 'password', 'otp', 'tag', 'autocomplete', 'mention', '输入', '密码', '验证码'] },
  { id: 'c.selects', title: '下拉、多选与级联树 <LGSelectField />', subtitle: 'LGSelectField / LGMultiSelect / LGTreeSelect / LGCascader', section: 'forms', anchor: 'demo-selects', icon: 'list', keywords: ['select', 'multiselect', 'tree', 'cascader', '下拉', '多选', '树选择', '级联'] },
  { id: 'c.sliders', title: '玻璃滑块与调色 <LGGlassSlider />', subtitle: 'LGGlassSlider / LGRangeSlider / LGColorPicker', section: 'forms', anchor: 'demo-sliders-color', icon: 'paintpalette', keywords: ['slider', 'range', 'color', 'picker', '滑块', '区间', '调色', '颜色'] },
  { id: 'c.date', title: '日期区间、时钟与上传 <LGDateRangePicker />', subtitle: 'LGDatePicker / LGDateRangePicker / LGTimePicker / LGTransfer / LGUploadDropzone', section: 'forms', anchor: 'demo-date-upload', icon: 'calendar', keywords: ['date', 'time', 'transfer', 'upload', '日期', '时间', '穿梭', '上传'] },
  { id: 'c.statistic', title: '滚动统计卡与数字 <LGStatisticCard />', subtitle: 'LGStatisticCard / LGRollingNumber / LGCountUp / LGMetricTile', section: 'data', anchor: 'demo-metrics', icon: 'gauge', keywords: ['statistic', 'rolling', 'countup', 'metric', 'kpi', '统计', '指标', '滚动数字'] },
  { id: 'c.gauge', title: '仪表盘与活动圆环 <LGGauge />', subtitle: 'LGGauge / LGActivityRings / LGAvatarGroup / LGCountdown', section: 'data', anchor: 'demo-metrics', icon: 'gauge', keywords: ['gauge', 'activity', 'rings', 'avatar', 'badge', 'countdown', '仪表盘', '圆环', '头像', '倒计时'] },
  { id: 'c.charts', title: '12 类液态玻璃图表总览', subtitle: 'LGChartSyncProvider · 趋势 / 对比 / 分布', section: 'data', anchor: 'demo-charts', icon: 'chart', keywords: ['chart', 'charts', '图表', '数据可视化'] },
  { id: 'c.linechart', title: '折线图与面积图 <LGLineChart />', subtitle: 'LGLineChart / LGAreaChart / LGComposedChart', section: 'data', anchor: 'demo-chart-line', icon: 'chart', keywords: ['line', 'area', 'composed', '折线图', '面积图', '复合图'] },
  { id: 'c.sparkline', title: '迷你趋势线 <LGSparkline />', subtitle: '响应式宽度 · 末端光晕点 · 平直居中', section: 'data', anchor: 'demo-chart-sparkline', icon: 'chart', keywords: ['sparkline', '迷你趋势', '微折线'] },
  { id: 'c.barchart', title: '柱状图与环形图 <LGBarChart />', subtitle: 'LGBarChart / LGDonutChart / LGWaterfallChart / LGRangeBarChart', section: 'data', anchor: 'demo-chart-bar', icon: 'chart', keywords: ['bar', 'donut', 'waterfall', 'range', '柱状图', '环形图', '瀑布图', '区间图'] },
  { id: 'c.distchart', title: '散点、热力、直方与箱线图 <LGScatterChart />', subtitle: 'LGScatterChart / LGHeatMap / LGHistogram / LGBoxPlot', section: 'data', anchor: 'demo-chart-scatter', icon: 'chart', keywords: ['scatter', 'heatmap', 'histogram', 'boxplot', '散点图', '热力图', '直方图', '箱线图'] },
  { id: 'c.datagrid', title: '高密度数据网格 <LGDataGrid />', subtitle: '排序 · 筛选 · 多选 · 列宽拖拽 · 展开详情', section: 'data', anchor: 'demo-datagrid', icon: 'table', keywords: ['datagrid', 'table', 'grid', '表格', '数据网格'] },
  { id: 'c.carousel', title: '轮播视图 <LGCarousel />', subtitle: '水平拖拽手势与指示点', section: 'data', anchor: 'demo-carousel', icon: 'layers', keywords: ['carousel', 'slider', '轮播'] },
  { id: 'c.collapse', title: '折叠面板与时间轴 <LGCollapse />', subtitle: 'LGCollapse / LGDisclosureCard / LGTimeline / LGDescriptions', section: 'data', anchor: 'demo-info-collapse', icon: 'list', keywords: ['collapse', 'disclosure', 'timeline', 'descriptions', '折叠', '时间轴', '描述列表'] },
  { id: 'c.taskcard', title: '任务进度与业务卡 <LGTaskProgressCard />', subtitle: 'LGActionCard / LGTaskProgressCard / LGPosterCardContent', section: 'data', anchor: 'demo-business-cards', icon: 'layers', keywords: ['task', 'progress', 'action', 'poster', '任务', '进度', '海报'] },
  { id: 'c.toolbar', title: '悬浮工具栏与程序坞 <LGToolbar />', subtitle: 'LGToolbar / LGDock / LGCommandPalette', section: 'nav', anchor: 'demo-toolbar-dock', icon: 'dock', keywords: ['toolbar', 'dock', 'command', '工具栏', '程序坞', '命令面板'] },
  { id: 'c.tabs', title: '标签页 <LGTabs />', subtitle: '内容面板切换与角标', section: 'nav', anchor: 'demo-tabs', icon: 'layers', keywords: ['tabs', 'tab', '标签页'] },
  { id: 'c.menu', title: '菜单、面包屑与步骤条 <LGMenu />', subtitle: 'LGMenu / LGDropdown / LGBreadcrumb / LGSteps', section: 'nav', anchor: 'demo-menus-steps', icon: 'signpost', keywords: ['menu', 'dropdown', 'breadcrumb', 'steps', '菜单', '下拉', '面包屑', '步骤'] },
  { id: 'c.anchor', title: '锚点目录与分页器 <LGAnchor />', subtitle: 'LGAnchor / LGPaginationBar', section: 'nav', anchor: 'demo-anchor-pagination', icon: 'list', keywords: ['anchor', 'pagination', '锚点', '分页'] },
  { id: 'c.toast', title: '6 方位堆栈通知 <LGToastProvider />', subtitle: 'useLGToast · 重复聚合 · 拖拽关闭', section: 'feedback', anchor: 'demo-toast', icon: 'bell', keywords: ['toast', 'notification', '通知', '堆栈'] },
  { id: 'c.overlays', title: '浮层、气泡确认与对话框 <LGPopover />', subtitle: 'LGHoverCard / LGPopover / LGPopconfirm / LGDialog / LGDrawer', section: 'feedback', anchor: 'demo-overlays', icon: 'window', keywords: ['popover', 'hovercard', 'popconfirm', 'dialog', 'drawer', 'tour', '浮层', '对话框', '抽屉'] },
  { id: 'c.banners', title: '提示条与警告 <LGTip />', subtitle: 'LGTip / LGAlert / LGCallout', section: 'feedback', anchor: 'demo-banners', icon: 'sparkles', keywords: ['tip', 'alert', 'callout', '提示', '警告'] },
  { id: 'c.skeleton', title: '进度、防闪骨架与空态 <LGSkeletonGroup />', subtitle: 'LGProgress / LGProgressRing / LGSkeletonGroup / LGEmptyState / LGResult', section: 'feedback', anchor: 'demo-progress-skeleton', icon: 'refresh', keywords: ['progress', 'skeleton', 'empty', 'result', 'loading', '骨架', '进度', '空态', '结果'] },
];

// MARK: - Isolated Backtop (scroll ticks NEVER re-render GalleryShell)

const GalleryBacktop = React.memo(function GalleryBacktop({
  containerRef,
}: {
  containerRef: React.RefObject<HTMLDivElement | null>;
}) {
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    const root = containerRef.current;
    const scroller = root?.querySelector('.lg-gallery-scroll') as HTMLElement | null;
    if (!scroller) return;
    const onScroll = () => {
      const next = scroller.scrollTop > 220;
      setVisible((prev) => (prev === next ? prev : next));
    };
    onScroll();
    scroller.addEventListener('scroll', onScroll, { passive: true });
    return () => scroller.removeEventListener('scroll', onScroll);
  }, [containerRef]);

  return (
    <LGBacktop
      visible={visible}
      onClick={() => containerRef.current?.querySelector('.lg-gallery-scroll')?.scrollTo({ top: 0, behavior: 'smooth' })}
    />
  );
});

// MARK: - Persistent Top-Bar Quick Theme Switcher Popover

function QuickThemePopover({
  compact,
  onOpenFullAppearance,
}: {
  compact: boolean;
  onOpenFullAppearance: () => void;
}) {
  const { preferences, updatePreferences, config, updateConfig, colors, isDark, usesDynamicGlass } = useLGTheme();
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (e: PointerEvent) => {
      if (wrapRef.current && !wrapRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    window.addEventListener('pointerdown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      window.removeEventListener('pointerdown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [open]);

  const currentPalette = useMemo(
    () => LG_PALETTES.find((p) => p.id === preferences.paletteID) ?? LG_PALETTES[0],
    [preferences.paletteID]
  );

  return (
    <div ref={wrapRef} style={{ position: 'relative', display: 'inline-flex' }}>
      {compact ? (
        <LGIconButton
          icon="paintpalette"
          label="快速换肤"
          active={open}
          onClick={() => setOpen((o) => !o)}
        />
      ) : (
        <LGButton
          size="small"
          leadingIcon="paintpalette"
          onClick={() => setOpen((o) => !o)}
        >
          快速换肤 · {currentPalette?.name ?? '主题'}
        </LGButton>
      )}

      {open && (
        <div
          className="lg-popover-glass"
          role="dialog"
          aria-label="快速换肤"
          style={{
            position: 'absolute',
            top: 'calc(100% + 8px)',
            right: 0,
            zIndex: 90,
            width: 344,
            maxWidth: 'calc(100vw - 24px)',
            maxHeight: 'min(78vh, 560px)',
            overflowY: 'auto',
            borderRadius: 16,
            padding: 14,
            display: 'flex',
            flexDirection: 'column',
            gap: 12,
          }}
        >
          <div className="lg-row" style={{ justifyContent: 'space-between' }}>
            <div className="lg-row" style={{ gap: 6 }}>
              <LGIcon name="paintpalette" size={14} style={{ color: colors.accent }} />
              <span style={{ fontSize: 13, fontWeight: 650 }}>快速换肤</span>
            </div>
            <span className="lg-text-caption lg-muted">{currentPalette?.name}</span>
          </div>

          {/* Mode + Glass + Corners */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div className="lg-row" style={{ justifyContent: 'space-between', gap: 8 }}>
              <span className="lg-text-caption lg-muted">外观模式</span>
              <LGSegmentedControl<LGAppearanceMode>
                size="small"
                value={preferences.mode}
                onChange={(mode) => updatePreferences({ mode })}
                options={[
                  { value: 'light', label: '浅色' },
                  { value: 'dark', label: '深色' },
                  { value: 'system', label: '系统' },
                ]}
              />
            </div>
            <div className="lg-row" style={{ justifyContent: 'space-between', gap: 8 }}>
              <span className="lg-text-caption lg-muted">液态玻璃效果</span>
              <LGSwitch
                size="small"
                checked={usesDynamicGlass}
                onChange={(dynamicGlass) => updatePreferences({ dynamicGlass })}
              />
            </div>
            <div className="lg-row" style={{ justifyContent: 'space-between', gap: 8 }}>
              <span className="lg-text-caption lg-muted">圆角预设</span>
              <LGSegmentedControl<LGCornerPreset>
                size="small"
                value={config.corners}
                onChange={(corners) => updateConfig({ corners })}
                options={[
                  { value: 'sharp', label: '锐利' },
                  { value: 'soft', label: '柔和' },
                  { value: 'pill', label: '胶囊' },
                ]}
              />
            </div>
          </div>

          <div className="lg-soft-divider" />

          {/* 14 Palettes grouped */}
          {LG_PALETTE_GROUPS.map((group) => (
            <div key={group.title} style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
              <span className="lg-text-caption lg-subtle" style={{ fontWeight: 600 }}>
                {group.title} · {group.subtitle}
              </span>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, minmax(0, 1fr))', gap: 6 }}>
                {group.ids.map((pid) => {
                  const p = LG_PALETTES.find((item) => item.id === pid);
                  if (!p) return null;
                  const scheme = isDark ? p.dark : p.light;
                  const selected = preferences.paletteID === p.id;
                  return (
                    <button
                      key={p.id}
                      type="button"
                      className="lg-focusable"
                      onClick={() => updatePreferences({ paletteID: p.id })}
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        gap: 7,
                        padding: '6px 8px',
                        borderRadius: 10,
                        cursor: 'pointer',
                        textAlign: 'left',
                        color: 'var(--lg-fg)',
                        background: selected
                          ? `color-mix(in srgb, ${scheme.accent} ${isDark ? 24 : 14}%, transparent)`
                          : 'color-mix(in srgb, var(--lg-fg) 4%, transparent)',
                        border: selected
                          ? `1px solid ${scheme.accent}`
                          : '0.6px solid color-mix(in srgb, var(--lg-fg) 10%, transparent)',
                      }}
                    >
                      <span
                        aria-hidden="true"
                        style={{
                          width: 16,
                          height: 16,
                          borderRadius: '50%',
                          flexShrink: 0,
                          background: `linear-gradient(135deg, ${scheme.accent} 0%, ${scheme.accentSecondary} 100%)`,
                          border: '1px solid rgba(255,255,255,0.55)',
                        }}
                      />
                      <span
                        style={{
                          fontSize: 11.5,
                          fontWeight: selected ? 650 : 500,
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                          whiteSpace: 'nowrap',
                        }}
                      >
                        {p.name}
                      </span>
                    </button>
                  );
                })}
              </div>
            </div>
          ))}

          <div className="lg-soft-divider" />
          <LGButton
            size="small"
            leadingIcon="sliders"
            onClick={() => {
              setOpen(false);
              onOpenFullAppearance();
            }}
            style={{ width: '100%', justifyContent: 'center' }}
          >
            打开完整外观与透明度定制
          </LGButton>
        </div>
      )}
    </div>
  );
}

// MARK: - GalleryShell

function GalleryShell() {
  const { preferences, updatePreferences, isDark } = useLGTheme();
  const { push } = useLGToast();
  const [section, setSection] = useState<GallerySectionID>('overview');
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [isMobile, setIsMobile] = useState(() =>
    typeof window !== 'undefined' ? window.innerWidth <= 760 : false
  );
  const [showWatermark, setShowWatermark] = useState(false);
  const [showPalette, setShowPalette] = useState(false);
  const [showDialog, setShowDialog] = useState(false);
  const [showDrawer, setShowDrawer] = useState(false);
  const [showTour, setShowTour] = useState(false);
  const [overrideTintKey, setOverrideTintKey] = useState('default');
  const [overrideRadius, setOverrideRadius] = useState(10);
  const [overrideHeight, setOverrideHeight] = useState(34);
  const [pendingAnchor, setPendingAnchor] = useState<string | null>(null);
  const scrollWrapRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    const mq = window.matchMedia('(max-width: 760px)');
    const sync = () => setIsMobile(mq.matches);
    sync();
    mq.addEventListener('change', sync);
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setShowPalette((o) => !o);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => {
      mq.removeEventListener('change', sync);
      window.removeEventListener('keydown', onKey);
    };
  }, []);

  useEffect(() => {
    if (!pendingAnchor) return;
    let raf2 = 0;
    const raf1 = requestAnimationFrame(() => {
      raf2 = requestAnimationFrame(() => {
        const target = document.getElementById(pendingAnchor);
        if (target) {
          target.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }
        setPendingAnchor(null);
      });
    });
    return () => {
      cancelAnimationFrame(raf1);
      cancelAnimationFrame(raf2);
    };
  }, [section, pendingAnchor]);

  const selectSection = useCallback((id: GallerySectionID, anchor?: string) => {
    setSection(id);
    setMobileMenuOpen(false);
    if (anchor) {
      setPendingAnchor(anchor);
    } else {
      scrollWrapRef.current?.querySelector('.lg-gallery-scroll')?.scrollTo({ top: 0, behavior: 'smooth' });
    }
  }, []);

  const primaryItems: LGSidebarItem[] = [
    { id: 'overview', title: '总览与上手', icon: 'home', isSelected: section === 'overview', onClick: () => selectSection('overview') },
    { id: 'appearance', title: '外观与定制', icon: 'paintpalette', isSelected: section === 'appearance', onClick: () => selectSection('appearance') },
    { id: 'motion', title: '基础与动效', icon: 'sparkles', isSelected: section === 'motion', onClick: () => selectSection('motion') },
    { id: 'forms', title: '表单组件', icon: 'sliders', isSelected: section === 'forms', onClick: () => selectSection('forms') },
    { id: 'data', title: '数据与图表', icon: 'chart', isSelected: section === 'data', onClick: () => selectSection('data') },
    { id: 'nav', title: '导航组件', icon: 'signpost', isSelected: section === 'nav', onClick: () => selectSection('nav') },
    { id: 'feedback', title: '反馈与弹层', icon: 'bell', isSelected: section === 'feedback', onClick: () => selectSection('feedback') },
  ];

  const paletteItems: LGCommandItem[] = useMemo(() => {
    const navEntries: LGCommandItem[] = [
      { id: 'nav.overview', title: '总览与快速上手', subtitle: '实时仪表盘预览、3 步上手与排版材质', category: '分类导航', icon: 'home', keywords: ['overview', 'home', '总览', '上手'], action: () => selectSection('overview') },
      { id: 'nav.appearance', title: '外观与定制', subtitle: '16 套色系、透明度、液态玻璃开关与全局形态', category: '分类导航', icon: 'paintpalette', keywords: ['appearance', 'theme', '外观', '主题'], action: () => selectSection('appearance') },
      { id: 'nav.motion', title: '基础与动效', subtitle: '异步动作、惯性滑动确认与海拔层级', category: '分类导航', icon: 'sparkles', keywords: ['motion', 'animation', '动效'], action: () => selectSection('motion') },
      { id: 'nav.forms', title: '表单组件', subtitle: '按钮、输入、滑块、双月日期区间与上传', category: '分类导航', icon: 'sliders', keywords: ['forms', '表单'], action: () => selectSection('forms') },
      { id: 'nav.data', title: '数据与图表', subtitle: '滚动画数、12 类 SVG 图表与高密度数据网格', category: '分类导航', icon: 'chart', keywords: ['data', 'charts', '数据', '图表'], action: () => selectSection('data') },
      { id: 'nav.nav', title: '导航组件', subtitle: '工具栏、余弦程序坞、标签页与分页', category: '分类导航', icon: 'signpost', keywords: ['nav', 'navigation', '导航'], action: () => selectSection('nav') },
      { id: 'nav.feedback', title: '反馈与弹层', subtitle: '6 方位通知中心、浮层与防闪骨架屏', category: '分类导航', icon: 'bell', keywords: ['feedback', 'overlay', '反馈', '弹层'], action: () => selectSection('feedback') },
    ];

    const componentEntries: LGCommandItem[] = COMPONENT_INDEX.map((item) => ({
      id: item.id,
      title: item.title,
      subtitle: item.subtitle,
      category: '组件直达',
      icon: item.icon,
      keywords: item.keywords,
      action: () => selectSection(item.section, item.anchor),
    }));

    const themePaletteEntries: LGCommandItem[] = LG_PALETTES.map((p) => ({
      id: `palette.${p.id}`,
      title: `切换配色：${p.name}`,
      subtitle: `${p.subtitle} (${p.id})`,
      category: '16 套色系',
      icon: 'paintpalette',
      keywords: [p.id, p.name, p.subtitle, '色盘', '配色', '主题', 'palette'],
      action: () => {
        updatePreferences({ paletteID: p.id });
        push({ title: `已切换色盘：${p.name}`, tone: 'success' });
      },
    }));

    const actionEntries: LGCommandItem[] = [
      { id: 'act.glass', title: preferences.dynamicGlass ? '关闭液态玻璃效果' : '开启液态玻璃效果', subtitle: '实时切换玻璃折射与经典实底回退', category: '快捷操作', icon: 'drop', keywords: ['glass', 'fallback', '玻璃', '回退'], action: () => updatePreferences({ dynamicGlass: !preferences.dynamicGlass }) },
      { id: 'act.mode', title: isDark ? '切换为浅色模式' : '切换为深色模式', category: '快捷操作', icon: isDark ? 'sun' : 'moon', keywords: ['dark', 'light', 'mode', '浅色', '深色'], action: () => updatePreferences({ mode: isDark ? 'light' : 'dark' }) },
      { id: 'act.dialog', title: '打开玻璃对话框', category: '演示弹层', icon: 'window', action: () => setShowDialog(true) },
      { id: 'act.drawer', title: '打开右侧抽屉', category: '演示弹层', icon: 'sidebarRight', action: () => setShowDrawer(true) },
      { id: 'act.tour', title: '启动分步引导', category: '演示弹层', icon: 'flag', action: () => setShowTour(true) },
    ];

    return [...navEntries, ...componentEntries, ...themePaletteEntries, ...actionEntries];
  }, [preferences.dynamicGlass, isDark, updatePreferences, selectSection, push]);

  const meta = SECTION_META[section];

  return (
    <>
      <LGPigmentBackground />
      {showWatermark && <LGWatermark text="LiquidGlassUI · React" />}

      <div className="lg-gallery-shell">
        {!isMobile && (
          <LGSidebar
            primaryItems={primaryItems}
            collapsed={sidebarCollapsed}
            onToggleCollapse={() => setSidebarCollapsed((c) => !c)}
            secondaryItems={[
              { id: 'cmd', title: '搜索组件与配色 (⌘K)', icon: 'command', onClick: () => setShowPalette(true) },
              { id: 'dlg', title: '对话框', icon: 'window', onClick: () => setShowDialog(true) },
              { id: 'drw', title: '抽屉面板', icon: 'sidebarRight', onClick: () => setShowDrawer(true) },
              { id: 'tur', title: '分步引导', icon: 'flag', onClick: () => setShowTour(true) },
              { id: 'wm', title: showWatermark ? '隐藏水印' : '显示水印', icon: 'drop', onClick: () => setShowWatermark((w) => !w) },
            ]}
          />
        )}

        <div className="lg-gallery-main" ref={scrollWrapRef}>
          <LGPageHeader
            title={meta.title}
            subtitle={meta.subtitle}
            leading={
              isMobile ? (
                <LGIconButton
                  icon="menu"
                  label="打开导航菜单"
                  size={30}
                  onClick={() => setMobileMenuOpen(true)}
                />
              ) : undefined
            }
            trailing={
              <>
                <QuickThemePopover
                  compact={isMobile}
                  onOpenFullAppearance={() => selectSection('appearance')}
                />
                <LGIconButton
                  icon={isDark ? 'sun' : 'moon'}
                  label={isDark ? '切换浅色模式' : '切换深色模式'}
                  onClick={() => updatePreferences({ mode: isDark ? 'light' : 'dark' })}
                />
                {isMobile ? (
                  <LGIconButton
                    icon="command"
                    label="打开命令面板"
                    onClick={() => setShowPalette(true)}
                  />
                ) : (
                  <LGButton size="small" leadingIcon="search" onClick={() => setShowPalette(true)}>
                    ⌘K
                  </LGButton>
                )}
              </>
            }
          />

          <LGScrollView className="lg-gallery-scroll">
            <div style={{ maxWidth: 1120, margin: '0 auto' }}>
              {section === 'overview' && (
                <OverviewSection
                  onNavigate={(id) => selectSection(id)}
                  onOpenPalette={() => setShowPalette(true)}
                />
              )}
              {section === 'appearance' && (
                <AppearanceSection
                  overrideTintKey={overrideTintKey}
                  setOverrideTintKey={setOverrideTintKey}
                  overrideRadius={overrideRadius}
                  setOverrideRadius={setOverrideRadius}
                  overrideHeight={overrideHeight}
                  setOverrideHeight={setOverrideHeight}
                />
              )}
              {section === 'motion' && <MotionSection />}
              {section === 'forms' && <FormsSection />}
              {section === 'data' && <DataAndChartsSection focusAnchor={pendingAnchor} />}
              {section === 'nav' && (
                <NavAndFeedbackSection
                  mode="nav"
                  onOpenPalette={() => setShowPalette(true)}
                  onOpenDialog={() => setShowDialog(true)}
                  onOpenDrawer={() => setShowDrawer(true)}
                  onOpenTour={() => setShowTour(true)}
                />
              )}
              {section === 'feedback' && (
                <NavAndFeedbackSection
                  mode="feedback"
                  onOpenPalette={() => setShowPalette(true)}
                  onOpenDialog={() => setShowDialog(true)}
                  onOpenDrawer={() => setShowDrawer(true)}
                  onOpenTour={() => setShowTour(true)}
                />
              )}
            </div>
          </LGScrollView>
        </div>
      </div>

      <GalleryBacktop containerRef={scrollWrapRef} />

      <LGCommandPalette isOpen={showPalette} onClose={() => setShowPalette(false)} items={paletteItems} />

      <LGDialog
        isOpen={showDialog}
        onClose={() => setShowDialog(false)}
        title="玻璃模态对话框"
        footer={
          <>
            <LGButton onClick={() => setShowDialog(false)}>关闭</LGButton>
            <LGButton kind="prominent" onClick={() => { setShowDialog(false); push({ title: '已确认对话框操作', tone: 'success' }); }}>
              确认
            </LGButton>
          </>
        }
      >
        <p style={{ margin: 0, color: 'var(--lg-fg-muted)', lineHeight: 1.65 }}>
          统一的光学磨砂外壳、高光细边与 <code>ESC</code> 关闭行为；在关闭液态玻璃时自动切换为实底高对比表面。
        </p>
      </LGDialog>

      <LGDrawer isOpen={mobileMenuOpen} onClose={() => setMobileMenuOpen(false)} edge="left" width={250} title="导航菜单">
        <nav style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
          {primaryItems.map((item) => (
            <button
              key={item.id}
              type="button"
              className="lg-sidebar-item lg-focusable"
              data-selected={item.isSelected ? 'true' : 'false'}
              onClick={item.onClick}
            >
              <LGIcon name={item.icon} size={15} />
              <span>{item.title}</span>
            </button>
          ))}
        </nav>
      </LGDrawer>

      <LGDrawer isOpen={showDrawer} onClose={() => setShowDrawer(false)} title="右侧抽屉面板">
        <div className="lg-col" style={{ gap: 12 }}>
          <p style={{ margin: 0, color: 'var(--lg-fg-muted)', lineHeight: 1.6 }}>
            适合放置检查器、筛选器或详情表单，支持点击遮罩或按 Esc 关闭。
          </p>
          <div className="lg-row" style={{ gap: 8 }}>
            <LGIcon name="sparkles" size={15} style={{ color: 'var(--lg-accent)' }} />
            <span style={{ fontWeight: 600 }}>与当前色盘实时联动</span>
          </div>
        </div>
      </LGDrawer>

      <LGTourOverlay
        isOpen={showTour}
        onClose={() => setShowTour(false)}
        steps={[
          { id: '1', title: '顶部「快速换肤」随时生效', description: '在任意组件页点击右上角「快速换肤」，即时切换 16 套色系、深浅色、液态玻璃开关与圆角预设。' },
          { id: '2', title: '组件清晰标注 + 代码一键复制', description: '每个演示卡片均附带 <LG... /> API 标签与可展开 JSX 示例代码，开箱即用。' },
          { id: '3', title: '⌘K 全量组件与配色搜索', description: '随时按下 ⌘K（Windows 为 Ctrl+K），输入中英文组件名或色盘名（如「统计」「Slider」「碧岫」）直达目标。' },
        ]}
      />
    </>
  );
}

export function GalleryApp() {
  return (
    <LGThemeProvider>
      <LGTooltipProvider>
        <LGToastProvider>
          <GalleryShell />
        </LGToastProvider>
      </LGTooltipProvider>
    </LGThemeProvider>
  );
}
