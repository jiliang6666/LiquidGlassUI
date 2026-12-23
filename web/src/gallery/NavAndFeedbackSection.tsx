import { useState } from 'react';
import {
  LGAlert,
  LGAnchor,
  LGBreadcrumb,
  LGButton,
  LGCallout,
  LGCard,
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
  LGSectionHeader,
  LGSimpleGrid,
  LGSkeletonGroup,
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
  const [anchorID, setAnchorID] = useState('a1');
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

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Navigation */}
      {showNav && (
      <>
      <LGCard padding={18}>
        <LGSectionHeader title="悬浮玻璃工具栏、程序坞与 ⌘K 命令面板" icon="dock" />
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
                { id: 'd1', title: '外观与定制', icon: 'paintpalette', tint: colors.accent, isActive: true, onSelect: () => push({ title: '打开外观设置', tone: 'info' }) },
                { id: 'd2', title: '表单组件', icon: 'sliders', tint: colors.accentSecondary },
                { id: 'd3', title: '数据图表', icon: 'chart', tint: colors.chartTertiary, badgeCount: 12 },
                { id: 'd4', title: '通知中心', icon: 'bell', tint: colors.highlight, badgeCount: 3 },
                { id: 'd5', title: '命令面板', icon: 'command', tint: colors.info, onSelect: onOpenPalette },
              ]}
            />
          </div>
        </div>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="标签页、菜单、下拉、面包屑、步骤条与分页" icon="signpost" />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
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

          <div className="lg-row-wrap" style={{ gap: 12 }}>
            <LGMenu
              label="操作菜单"
              items={[
                { id: 'm1', label: '打开表单', icon: 'sliders', shortcut: '⌘1', onSelect: () => push({ title: '已切换表单视图', tone: 'info' }) },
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
                { id: 'b3', label: '导航与反馈' },
              ]}
              onSelect={(id) => push({ title: `跳转节点 ${id}`, tone: 'info' })}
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

          <LGSimpleGrid minItemWidth={240} gap={14}>
            <LGAnchor
              activeID={anchorID}
              onSelect={setAnchorID}
              items={[
                { id: 'a1', title: '工具栏与程序坞' },
                { id: 'a2', title: '6 方位堆栈通知' },
                { id: 'a3', title: '进度与空态' },
              ]}
            />
            <LGPaginationBar
              page={page}
              pageCount={12}
              totalCount={240}
              pageSize={pageSize}
              onPageChange={setPage}
              onPageSizeChange={setPageSize}
            />
          </LGSimpleGrid>
        </div>
      </LGCard>
      </>
      )}

      {/* Feedback & Overlays */}
      {showFeedback && (
      <>
      <LGCard padding={18}>
        <LGSectionHeader title="6 方位堆栈通知中心（悬停暂停 + 重复聚合 + 拖拽关闭）" icon="bell" />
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
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="悬停预览卡、弹层确认与一次性提示" icon="sparkles" />
        <div className="lg-row-wrap" style={{ gap: 12, marginBottom: 14 }}>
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

        <div className="lg-col" style={{ gap: 10 }}>
          {showTip && (
            <LGTip
              title="按 ⌘K 打开命令面板"
              message="模糊搜索所有分类、快速跳转并执行演示动作。"
              onDismiss={() => setShowTip(false)}
            />
          )}
          <LGAlert title="设计令牌同步成功" message="所有浅色与深色模式颜色变量均已通过 WCAG 对比度检验。" tone="success" />
          <LGCallout title="兼容模式提示" message="在「外观与定制」关闭液态玻璃效果，可实时预览低版本实底渲染。" tone="info" />
        </div>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="进度条、300ms 防闪骨架组、空态与结果页" icon="refresh" />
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
            <div className="lg-row" style={{ gap: 8 }}>
              <LGButton size="small" onClick={() => {
                setSkeletonLoading(true);
                setTimeout(() => setSkeletonLoading(false), 1800);
              }}>
                触发防闪骨架 (1.8s)
              </LGButton>
              <LGButton size="small" onClick={() => {
                setOverlayLoading(true);
                setTimeout(() => setOverlayLoading(false), 1500);
              }}>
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
          <LGEmptyState title="暂无匹配结果" description="尝试更换关键词或清除筛选条件。" actionTitle="清空筛选" onAction={() => push({ title: '已清空筛选', tone: 'info' })} />
          <LGResult tone="success" title="构建已就绪" subtitle="全部类型检查与纯函数测试均已通过。" />
        </LGSimpleGrid>
      </LGCard>
      </>
      )}

      <LGConfirmationDialog
        isOpen={confirmOpen}
        onClose={() => setConfirmOpen(false)}
        title="确认重置示例配置？"
        message="这将还原当前演示页面的临时交互状态，不会影响 Swift 端仓库代码。"
        confirmLabel="确认重置"
        destructive
        onConfirm={() => push({ title: '已执行重置', tone: 'warning' })}
      />
    </div>
  );
}
