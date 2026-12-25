import { useState } from 'react';
import {
  LGAlert,
  LGAnchor,
  LGBreadcrumb,
  LGButton,
  LGCallout,
  LGConfirmationDialog,
  LGDock,
  LGDropdown,
  LGEmptyState,
  LGHoverCard,
  LGLoadingOverlay,
  LGMenu,
  LGPaginationBar,
  LGPopconfirm,
  LGPopover,
  LGProgress,
  LGProgressRing,
  LGPulsingGlow,
  LGResult,
  LGSimpleGrid,
  LGSkeletonGroup,
  LGSparkline,
  LGStatPill,
  LGSteps,
  LGTabs,
  LGTip,
  LGToolbar,
  LGToolbarButton,
  LGToolbarGroup,
  useLGTheme,
  useLGToast,
  type LGToastPlacement,
} from '../lib/index.ts';
import { DemoCard } from './OverviewAndMotion.tsx';

export function NavAndFeedbackSection({
  mode = 'all',
  onOpenPalette,
  onOpenDialog,
  onOpenDrawer,
  onOpenTour,
}: {
  mode?: 'nav' | 'feedback' | 'all';
  onOpenPalette: () => void;
  onOpenDialog: () => void;
  onOpenDrawer: () => void;
  onOpenTour: () => void;
}) {
  const { colors } = useLGTheme();
  const { push } = useLGToast();
  const [tab, setTab] = useState('design');
  const [step, setStep] = useState(1);
  const [page, setPage] = useState(3);
  const [pageSize, setPageSize] = useState(20);
  const [anchorID, setAnchorID] = useState('demo-toolbar-dock');
  const [activeTool, setActiveTool] = useState('select');
  const [showTip, setShowTip] = useState(true);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [skeletonLoading, setSkeletonLoading] = useState(false);
  const [overlayLoading, setOverlayLoading] = useState(false);

  const placements: Array<{ key: LGToastPlacement; label: string }> = [
    { key: 'topLeading', label: '左上' },
    { key: 'topCenter', label: '中上' },
    { key: 'topTrailing', label: '右上' },
    { key: 'bottomLeading', label: '左下' },
    { key: 'bottomCenter', label: '中下' },
    { key: 'bottomTrailing', label: '右下' },
  ];

  const showNav = mode === 'all' || mode === 'nav';
  const showFeedback = mode === 'all' || mode === 'feedback';

  const scrollToAnchor = (targetId: string) => {
    setAnchorID(targetId);
    const el = document.getElementById(targetId);
    el?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  const stepDescriptions = [
    '第 1 步：导出 16 套色系的浅/深色 CSS 变量与 JSON 令牌。',
    '第 2 步：以纯 React + TypeScript 组装交互控件与 SVG 图表。',
    '第 3 步：验收浅色、深色、液态玻璃关闭与减少动态效果模式。',
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Navigation */}
      {showNav && (
        <>
          <DemoCard
            id="demo-toolbar-dock"
            title="悬浮工具栏、程序坞与命令面板"
            tags={['<LGToolbar />', '<LGDock />', '<LGCommandPalette />']}
            description="分组悬浮玻璃工具栏与余弦平方放大程序坞，配合 ⌘K 模糊搜索命令面板快速跳转。"
            icon="dock"
            code={`<LGToolbar>
  <LGToolbarGroup>
    <LGToolbarButton icon="home" label="主页" active onClick={...} />
  </LGToolbarGroup>
</LGToolbar>
<LGDock items={[{ id: '1', title: '数据图表', icon: 'chart', badgeCount: 12 }]} />`}
          >
            <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
              <LGToolbar>
                <LGToolbarGroup>
                  <LGToolbarButton icon="home" label="主页" active={activeTool === 'home'} onClick={() => setActiveTool('home')} />
                  <LGToolbarButton icon="grid" label="组件" active={activeTool === 'select'} onClick={() => setActiveTool('select')} />
                  <LGToolbarButton icon="sparkles" label="令牌" active={activeTool === 'tokens'} onClick={() => setActiveTool('tokens')} />
                </LGToolbarGroup>
                <LGToolbarGroup>
                  <LGToolbarButton icon="command" label="命令面板 (⌘K)" showLabel onClick={onOpenPalette} />
                  <LGToolbarButton icon="window" label="对话框" showLabel onClick={onOpenDialog} />
                </LGToolbarGroup>
              </LGToolbar>

              <div style={{ overflowX: 'auto', paddingBottom: 4 }}>
                <LGDock
                  items={[
                    { id: 'd1', title: '外观与定制', icon: 'paintpalette', tint: colors.accent, isActive: true, onSelect: () => push({ title: '已选中：外观与定制', tone: 'info' }) },
                    { id: 'd2', title: '表单组件', icon: 'sliders', tint: colors.accentSecondary, onSelect: () => push({ title: '已选中：表单组件', tone: 'info' }) },
                    { id: 'd3', title: '数据图表', icon: 'chart', tint: colors.chartTertiary, badgeCount: 12, onSelect: () => push({ title: '已选中：数据图表', tone: 'info' }) },
                    { id: 'd4', title: '通知中心', icon: 'bell', tint: colors.highlight, badgeCount: 3, onSelect: () => push({ title: '有 3 条未读通知', tone: 'warning' }) },
                    { id: 'd5', title: '命令面板', icon: 'command', tint: colors.info, onSelect: onOpenPalette },
                  ]}
                />
              </div>
            </div>
          </DemoCard>

          <DemoCard
            id="demo-tabs"
            title="标签页（实时内容面板切换）"
            tags={['<LGTabs />']}
            description="点击不同标签项实时切换下方内容面板，支持角标计数、禁用项与键盘焦点指示。"
            icon="layers"
            code={`<LGTabs
  activeKey={tab}
  onChange={setTab}
  items={[
    { key: 'design', label: '设计令牌' },
    { key: 'controls', label: '交互控件', badge: 3 },
    { key: 'charts', label: '数据图表' },
  ]}
/>`}
          >
            <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <LGTabs
                activeKey={tab}
                onChange={setTab}
                items={[
                  { key: 'design', label: '设计令牌' },
                  { key: 'controls', label: '交互控件', badge: 3 },
                  { key: 'charts', label: '数据图表' },
                  { key: 'disabled', label: '即将上线', disabled: true },
                ]}
              />

              <div className="lg-subtle-fill" style={{ padding: 14, borderRadius: 12 }}>
                {tab === 'design' && (
                  <div className="lg-col" style={{ gap: 10 }}>
                    <div style={{ fontSize: 13.5, fontWeight: 650 }}>设计令牌（Design Tokens）</div>
                    <div className="lg-text-callout lg-muted">
                      16 套色系共享 19 个语义角色，所有组件直接消费 CSS 变量，切换深浅色与回退模式零闪烁。
                    </div>
                    <div className="lg-row-wrap" style={{ gap: 8 }}>
                      <LGStatPill label="主强调色" value={colors.accent} tint={colors.accent} />
                      <LGStatPill label="次强调色" value={colors.accentSecondary} tint={colors.accentSecondary} />
                      <LGStatPill label="高光色" value={colors.highlight} tint={colors.highlight} />
                    </div>
                  </div>
                )}
                {tab === 'controls' && (
                  <div className="lg-col" style={{ gap: 10 }}>
                    <div style={{ fontSize: 13.5, fontWeight: 650 }}>交互控件（3 项重点优化）</div>
                    <div className="lg-text-callout lg-muted">
                      支持 Pointer Capture 滑块、平滑展开折叠面板与三态分离键盘无障碍焦点环。
                    </div>
                    <div className="lg-row-wrap" style={{ gap: 8 }}>
                      <LGButton size="small" kind="prominent" onClick={() => push({ title: '已触发标签页内按钮', tone: 'success' })}>
                        测试交互
                      </LGButton>
                      <LGStatPill label="悬停/选中/焦点" value="三态分离" />
                    </div>
                  </div>
                )}
                {tab === 'charts' && (
                  <div className="lg-col" style={{ gap: 10 }}>
                    <div style={{ fontSize: 13.5, fontWeight: 650 }}>数据图表（12 类纯 SVG）</div>
                    <div className="lg-text-callout lg-muted">
                      缓存包围盒坐标与记忆化计算消除 120Hz 指针重渲染风暴，支持液态玻璃悬浮提示。
                    </div>
                    <LGSparkline values={[18, 25, 22, 34, 38, 44, 52]} width="100%" height={40} />
                  </div>
                )}
              </div>
            </div>
          </DemoCard>

          <DemoCard
            id="demo-menus-steps"
            title="菜单、下拉、面包屑与步骤条"
            tags={['<LGMenu />', '<LGDropdown />', '<LGBreadcrumb />', '<LGSteps />']}
            description="支持快捷键提示与危险项样式的菜单、路径面包屑，以及可点击切换的进度步骤条。"
            icon="signpost"
            code={`<LGMenu label="操作菜单" items={[...]} />
<LGBreadcrumb items={[{ id: '1', label: '首页', icon: 'home' }, { id: '2', label: '导航组件' }]} />
<LGSteps current={step} onSelect={setStep} steps={[...]} />`}
          >
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div className="lg-row-wrap" style={{ gap: 12 }}>
                <LGMenu
                  label="操作菜单"
                  items={[
                    { id: 'm1', label: '打开表单', icon: 'sliders', shortcut: '⌘1', onSelect: () => push({ title: '已触发菜单：打开表单', tone: 'info' }) },
                    { id: 'm2', label: '导出令牌', icon: 'download', onSelect: () => push({ title: '已导出 tokens.json', tone: 'success' }) },
                    { id: 'm3', label: '重置设置', icon: 'trash', destructive: true, onSelect: () => setConfirmOpen(true) },
                  ]}
                />
                <LGDropdown
                  trigger={<LGButton>独立下拉菜单</LGButton>}
                  items={[
                    { id: 'dd1', label: '打开抽屉面板', icon: 'sidebarRight', onSelect: onOpenDrawer },
                    { id: 'dd2', label: '启动分步引导', icon: 'flag', onSelect: onOpenTour },
                  ]}
                />
                <LGBreadcrumb
                  items={[
                    { id: 'b1', label: '首页', icon: 'home' },
                    { id: 'b2', label: '组件库' },
                    { id: 'b3', label: '导航组件' },
                  ]}
                  onSelect={(id) => push({ title: `跳转面包屑节点 ${id}`, tone: 'info' })}
                />
              </div>

              <LGSteps
                current={step}
                onSelect={setStep}
                steps={[
                  { id: 's1', title: '导出令牌', subtitle: 'CSS + JSON' },
                  { id: 's2', title: '搭建组件', subtitle: '纯 React + TS' },
                  { id: 's3', title: '视觉验收', subtitle: '深浅色与回退' },
                ]}
              />
              <div className="lg-text-caption lg-muted">{stepDescriptions[step] ?? stepDescriptions[0]}</div>
            </div>
          </DemoCard>

          <DemoCard
            id="demo-anchor-pagination"
            title="锚点目录与分页器"
            tags={['<LGAnchor />', '<LGPaginationBar />']}
            description="点击锚点目录平滑滚动至本页真实演示区块；分页器支持页码跳转与每页条数切换。"
            icon="list"
            code={`<LGAnchor activeID={anchorID} onSelect={scrollToAnchor} items={[...]} />
<LGPaginationBar page={page} pageCount={12} totalCount={240} pageSize={pageSize} onPageChange={setPage} />`}
          >
            <LGSimpleGrid minItemWidth={260} gap={16}>
              <LGAnchor
                activeID={anchorID}
                onSelect={scrollToAnchor}
                items={[
                  { id: 'demo-toolbar-dock', title: '1. 工具栏与程序坞' },
                  { id: 'demo-tabs', title: '2. 标签页与面板切换' },
                  { id: 'demo-menus-steps', title: '3. 菜单、面包屑与步骤条' },
                  { id: 'demo-anchor-pagination', title: '4. 锚点目录与分页器' },
                ]}
              />
              <div style={{ display: 'flex', alignItems: 'center' }}>
                <LGPaginationBar
                  page={page}
                  pageCount={12}
                  totalCount={240}
                  pageSize={pageSize}
                  onPageChange={setPage}
                  onPageSizeChange={setPageSize}
                />
              </div>
            </LGSimpleGrid>
          </DemoCard>
        </>
      )}

      {/* Feedback & Overlays */}
      {showFeedback && (
        <>
          <DemoCard
            id="demo-toast"
            title="6 方位堆栈通知中心"
            tags={['<LGToastProvider />', 'useLGToast()']}
            description="支持 6 个屏幕方位独立堆栈、连点重复聚合（×N）、鼠标悬停暂停倒计时与拖拽关闭。"
            icon="bell"
            code={`const { push } = useLGToast();
push({
  title: '保存成功',
  message: '已同步最新配置',
  placement: 'topTrailing',
  tone: 'success',
  actionTitle: '撤销',
});`}
          >
            <div className="lg-row-wrap" style={{ gap: 8 }}>
              {placements.map((p) => (
                <LGButton
                  key={p.key}
                  size="small"
                  onClick={() =>
                    push({
                      title: `${p.label}通知示例`,
                      message: '连点可查看 ×N 聚合，拖拽可滑出关闭',
                      placement: p.key,
                      tone: p.key.includes('Center') ? 'warning' : p.key.includes('top') ? 'info' : 'success',
                      actionTitle: '撤销',
                      onAction: () => push({ title: '已撤销操作', tone: 'success' }),
                    })
                  }
                >
                  弹出 · {p.label}
                </LGButton>
              ))}
            </div>
          </DemoCard>

          <DemoCard
            id="demo-overlays"
            title="浮层预览、气泡确认与模态窗口"
            tags={['<LGHoverCard />', '<LGPopover />', '<LGPopconfirm />', '<LGDialog />', '<LGDrawer />']}
            description="覆盖悬停预览卡片、轻量化浮层、高危气泡确认、居中玻璃对话框、侧边抽屉与分步引导。"
            icon="window"
            code={`<LGHoverCard trigger={<LGButton>悬停预览</LGButton>} content={<div>浮层详情</div>} />
<LGPopover trigger={<LGButton>弹出 Popover</LGButton>} content={<div>快捷参数</div>} />
<LGPopconfirm title="确定删除草稿？" trigger={<LGButton>删除</LGButton>} onConfirm={...} />`}
          >
            <div className="lg-row-wrap" style={{ gap: 10 }}>
              <LGHoverCard
                trigger={<LGButton>悬停预览卡片</LGButton>}
                content={
                  <div>
                    <div style={{ fontWeight: 650 }}>光学玻璃浮层</div>
                    <div className="lg-text-caption lg-muted" style={{ marginTop: 4 }}>
                      带安全悬停桥延迟，鼠标滑入浮层不会闪烁收起。
                    </div>
                  </div>
                }
              />
              <LGPopover
                trigger={<LGButton>点击弹出 Popover</LGButton>}
                content={<div className="lg-text-callout lg-muted">轻量化浮层容器，适用于参数微调或快捷操作。</div>}
              />
              <LGPopconfirm
                title="确定删除当前草稿吗？"
                trigger={<LGButton tint={colors.danger}>气泡确认删除</LGButton>}
                onConfirm={() => push({ title: '已删除草稿', tone: 'danger' })}
              />
              <LGButton onClick={() => setConfirmOpen(true)}>确认对话框</LGButton>
              <LGButton onClick={onOpenDialog}>玻璃对话框</LGButton>
              <LGButton onClick={onOpenDrawer}>右侧抽屉</LGButton>
              <LGButton onClick={onOpenTour}>分步引导</LGButton>
            </div>
          </DemoCard>

          <DemoCard
            id="demo-banners"
            title="一次性提示、警告与说明条"
            tags={['<LGTip />', '<LGAlert />', '<LGCallout />']}
            description="内联轻提示（可关闭恢复）、语义化状态提醒条与背景强调说明块。"
            icon="sparkles"
            trailing={
              !showTip ? (
                <LGButton size="small" onClick={() => setShowTip(true)}>
                  重新显示 LGTip
                </LGButton>
              ) : undefined
            }
            code={`<LGTip title="按 ⌘K 打开命令面板" message="支持中英文组件名与 16 套色系搜索。" onDismiss={...} />
<LGAlert title="设计令牌同步成功" tone="success" />
<LGCallout title="兼容模式提示" tone="info" />`}
          >
            <div className="lg-col" style={{ gap: 10 }}>
              {showTip && (
                <LGTip
                  title="按 ⌘K 打开命令面板"
                  message="模糊搜索所有组件、快速跳转至对应演示卡片，或一键切换任意色盘。"
                  onDismiss={() => setShowTip(false)}
                />
              )}
              <LGAlert title="设计令牌同步成功" message="所有浅色与深色模式颜色变量均已通过 WCAG 对比度检验。" tone="success" />
              <LGCallout title="兼容模式提示" message="在顶部「快速换肤」中关闭液态玻璃效果，可实时预览低版本实底渲染。" tone="info" />
            </div>
          </DemoCard>

          <DemoCard
            id="demo-progress-skeleton"
            title="进度指示、防闪骨架屏、空态与结果页"
            tags={['<LGProgress />', '<LGProgressRing />', '<LGSkeletonGroup />', '<LGEmptyState />', '<LGResult />']}
            description="线性/环形进度、脉冲连接灯、300ms 防闪延迟骨架屏、局部加载遮罩，以及标准空态/结果反馈。"
            icon="refresh"
            code={`<LGProgress progress={0.72} label="组件移植进度" />
<LGSkeletonGroup isLoading={loading}>...</LGSkeletonGroup>
<LGEmptyState title="暂无匹配结果" actionTitle="清空筛选" onAction={...} />`}
          >
            <LGSimpleGrid minItemWidth={260} gap={18}>
              <div className="lg-col" style={{ gap: 12 }}>
                <LGProgress progress={0.72} label="组件移植进度" />
                <LGProgress progress={1} status="success" label="令牌导出" />
                <div className="lg-row" style={{ gap: 16 }}>
                  <LGProgressRing progress={0.68} label="68%" />
                  <LGProgressRing progress={null} size={28} lineWidth={3} label="加载中" />
                  <div className="lg-row" style={{ gap: 6, fontSize: 12 }}>
                    <LGPulsingGlow />
                    <span className="lg-muted">实时连接</span>
                  </div>
                </div>
              </div>
              <div className="lg-col" style={{ gap: 10 }}>
                <div className="lg-row-wrap" style={{ gap: 8 }}>
                  <LGButton
                    size="small"
                    onClick={() => {
                      setSkeletonLoading(true);
                      setTimeout(() => setSkeletonLoading(false), 1800);
                    }}
                  >
                    触发防闪骨架 (1.8s)
                  </LGButton>
                  <LGButton
                    size="small"
                    onClick={() => {
                      setOverlayLoading(true);
                      setTimeout(() => setOverlayLoading(false), 1500);
                    }}
                  >
                    局部加载遮罩
                  </LGButton>
                </div>
                <LGLoadingOverlay isLoading={overlayLoading}>
                  <LGSkeletonGroup isLoading={skeletonLoading}>
                    <div className="lg-subtle-fill" style={{ padding: 12, borderRadius: 10 }}>
                      <div style={{ fontWeight: 600 }}>已加载内容块</div>
                      <div className="lg-text-caption lg-muted" style={{ marginTop: 4 }}>
                        小于 300ms 的请求不会闪烁骨架屏，避免视觉抖动。
                      </div>
                    </div>
                  </LGSkeletonGroup>
                </LGLoadingOverlay>
              </div>
            </LGSimpleGrid>
            <LGSimpleGrid minItemWidth={260} gap={14} style={{ marginTop: 14 }}>
              <LGEmptyState
                title="暂无匹配结果"
                description="尝试更换关键词或清除筛选条件。"
                actionTitle="清空筛选"
                onAction={() => push({ title: '已清空筛选', tone: 'info' })}
              />
              <LGResult tone="success" title="构建已就绪" subtitle="全部类型检查与纯函数测试均已通过。" />
            </LGSimpleGrid>
          </DemoCard>
        </>
      )}

      <LGConfirmationDialog
        isOpen={confirmOpen}
        onClose={() => setConfirmOpen(false)}
        title="确认重置示例配置？"
        message="这将还原当前演示页面的临时交互状态，不会影响仓库代码。"
        confirmLabel="确认重置"
        destructive
        onConfirm={() => push({ title: '已执行重置', tone: 'warning' })}
      />
    </div>
  );
}
