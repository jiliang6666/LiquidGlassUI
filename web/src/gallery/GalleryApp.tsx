import { useEffect, useMemo, useRef, useState } from 'react';
import {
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
  LGSidebar,
  LGThemeProvider,
  LGToastProvider,
  LGTooltipProvider,
  LGTourOverlay,
  LGWatermark,
  useLGTheme,
  useLGToast,
  type LGCommandItem,
  type LGSidebarItem,
} from '../lib/index.ts';
import { AppearanceSection } from './AppearanceSection.tsx';
import { DataAndChartsSection } from './DataAndChartsSection.tsx';
import { FormsSection } from './FormsSection.tsx';
import { NavAndFeedbackSection } from './NavAndFeedbackSection.tsx';
import { MotionSection, OverviewSection } from './OverviewAndMotion.tsx';

type SectionID = 'appearance' | 'overview' | 'motion' | 'forms' | 'data' | 'nav' | 'feedback';

const SECTION_META: Record<SectionID, { title: string; subtitle: string }> = {
  appearance: { title: '外观与定制', subtitle: '14 套色系、液态玻璃开关、透明度、圆角、动效与子树覆写' },
  overview: { title: '总览与排版', subtitle: '字体规范、液态玻璃材质变体与响应式三栏应用壳' },
  motion: { title: '基础与动效', subtitle: '阴影层级、异步防连点按钮、惯性滑动确认与 3D 翻转' },
  forms: { title: '表单组件', subtitle: '输入框、多选、树选择、双月日期区间、分段时钟与上传' },
  data: { title: '数据与图表', subtitle: '12 类液态玻璃 SVG 图表、仪表盘、活动圆环与高密度数据网格' },
  nav: { title: '导航组件', subtitle: '悬浮玻璃工具栏、余弦程序坞、命令面板、菜单与分页' },
  feedback: { title: '反馈与弹层', subtitle: '6 方位堆栈通知、悬停卡片、一次性提示、骨架屏与对话框' },
};

function GalleryShell() {
  const { preferences, updatePreferences, isDark, usesDynamicGlass } = useLGTheme();
  const { push } = useLGToast();
  const [section, setSection] = useState<SectionID>('appearance');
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
  const [showBacktop, setShowBacktop] = useState(false);
  const [overrideTintKey, setOverrideTintKey] = useState('default');
  const [overrideRadius, setOverrideRadius] = useState(10);
  const [overrideHeight, setOverrideHeight] = useState(34);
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

  const selectSection = (id: SectionID) => {
    setSection(id);
    setMobileMenuOpen(false);
  };

  const primaryItems: LGSidebarItem[] = [
    { id: 'appearance', title: '外观与定制', icon: 'paintpalette', isSelected: section === 'appearance', onClick: () => selectSection('appearance') },
    { id: 'overview', title: '总览与排版', icon: 'textformat', isSelected: section === 'overview', onClick: () => selectSection('overview') },
    { id: 'motion', title: '基础与动效', icon: 'sparkles', isSelected: section === 'motion', onClick: () => selectSection('motion') },
    { id: 'forms', title: '表单组件', icon: 'sliders', isSelected: section === 'forms', onClick: () => selectSection('forms') },
    { id: 'data', title: '数据与图表', icon: 'chart', isSelected: section === 'data', onClick: () => selectSection('data') },
    { id: 'nav', title: '导航组件', icon: 'signpost', isSelected: section === 'nav', onClick: () => selectSection('nav') },
    { id: 'feedback', title: '反馈与弹层', icon: 'bell', isSelected: section === 'feedback', onClick: () => selectSection('feedback') },
  ];

  const paletteItems: LGCommandItem[] = useMemo(
    () => [
      { id: 'nav.appearance', title: '外观与定制', subtitle: '色盘、透明度、液态玻璃开关与全局形态', category: '导航', icon: 'paintpalette', action: () => setSection('appearance') },
      { id: 'nav.overview', title: '总览与排版', subtitle: '字体规范、材质变体与三栏应用壳', category: '导航', icon: 'textformat', action: () => setSection('overview') },
      { id: 'nav.motion', title: '基础与动效', subtitle: '异步动作、惯性滑动确认与海拔层级', category: '导航', icon: 'sparkles', action: () => setSection('motion') },
      { id: 'nav.forms', title: '表单组件', subtitle: '输入、滑块、双月日期区间与上传', category: '导航', icon: 'sliders', action: () => setSection('forms') },
      { id: 'nav.data', title: '数据与图表', subtitle: '12 类 SVG 图表与高密度数据网格', category: '导航', icon: 'chart', action: () => setSection('data') },
      { id: 'nav.nav', title: '导航组件', subtitle: '工具栏、余弦程序坞与分页', category: '导航', icon: 'signpost', action: () => setSection('nav') },
      { id: 'nav.feedback', title: '反馈与弹层', subtitle: '6 方位通知中心与骨架屏', category: '导航', icon: 'bell', action: () => setSection('feedback') },
      { id: 'act.glass', title: preferences.dynamicGlass ? '关闭液态玻璃效果' : '开启液态玻璃效果', subtitle: '实时切换玻璃折射与经典实底回退', category: '操作', icon: 'drop', action: () => updatePreferences({ dynamicGlass: !preferences.dynamicGlass }) },
      { id: 'act.mode', title: isDark ? '切换为浅色模式' : '切换为深色模式', category: '操作', icon: isDark ? 'sun' : 'moon', action: () => updatePreferences({ mode: isDark ? 'light' : 'dark' }) },
      { id: 'act.dialog', title: '打开玻璃对话框', category: '演示', icon: 'window', action: () => setShowDialog(true) },
      { id: 'act.drawer', title: '打开右侧抽屉', category: '演示', icon: 'sidebarRight', action: () => setShowDrawer(true) },
      { id: 'act.tour', title: '启动分步引导', category: '演示', icon: 'flag', action: () => setShowTour(true) },
    ],
    [preferences.dynamicGlass, isDark, updatePreferences]
  );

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
              { id: 'cmd', title: '命令面板 (⌘K)', icon: 'command', onClick: () => setShowPalette(true) },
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
                {isMobile ? (
                  <LGIconButton
                    icon="drop"
                    label={usesDynamicGlass ? '关闭液态玻璃' : '开启液态玻璃'}
                    active={usesDynamicGlass}
                    onClick={() => updatePreferences({ dynamicGlass: !preferences.dynamicGlass })}
                  />
                ) : (
                  <LGButton
                    size="small"
                    leadingIcon="drop"
                    onClick={() => updatePreferences({ dynamicGlass: !preferences.dynamicGlass })}
                  >
                    {usesDynamicGlass ? '液态玻璃：开' : '液态玻璃：关'}
                  </LGButton>
                )}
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

          <LGScrollView
            refreshTitle="点击刷新示例数据"
            onRefresh={async () => {
              await new Promise((r) => setTimeout(r, 700));
              push({ title: '已刷新示例数据', tone: 'success' });
            }}
            onScrollOffsetChange={(y) => setShowBacktop(y > 180)}
          >
            <div style={{ maxWidth: 1120, margin: '0 auto' }}>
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
              {section === 'overview' && <OverviewSection />}
              {section === 'motion' && <MotionSection />}
              {section === 'forms' && <FormsSection />}
              {section === 'data' && <DataAndChartsSection />}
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

      <LGBacktop
        visible={showBacktop}
        onClick={() => scrollWrapRef.current?.querySelector('.lg-gallery-scroll')?.scrollTo({ top: 0, behavior: 'smooth' })}
      />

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
          与 Swift 版 <code>lgPopoverGlass</code> 保持一致的光学磨砂外壳、高光细边与 <code>ESC</code> 关闭行为；在关闭液态玻璃时自动切换为实底高对比表面。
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
          { id: '1', title: '14 套同步色系', description: '在「外观与定制」中切换 8 套典雅矿彩与 6 套现代撞色，悬停色点可查看每个角色的作用模块。' },
          { id: '2', title: '实时关闭液态玻璃', description: '点击顶部「液态玻璃：开/关」可对比折射玻璃与经典实底回退，全部图表与按钮自动保持 WCAG 对比度。' },
          { id: '3', title: '快捷键导航', description: '随时按下 ⌘K（Windows 为 Ctrl+K）唤起模糊命令面板快速跳转。' },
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
