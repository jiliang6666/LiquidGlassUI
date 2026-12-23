import { useMemo } from 'react';
import {
  LGActionCard,
  LGActivityRings,
  LGAreaChart,
  LGAvatarGroup,
  LGBadge,
  LGBarChart,
  LGBoxPlot,
  LGCard,
  LGCarousel,
  LGChartSyncProvider,
  LGCollapse,
  LGComposedChart,
  LGCountdown,
  LGDataGrid,
  LGDescriptions,
  LGDisclosureCard,
  LGDonutChart,
  LGEntityRowCard,
  LGGauge,
  LGHeatMap,
  LGHistogram,
  LGKeyValueRow,
  LGLineChart,
  LGMetricTile,
  LGPosterCardContent,
  LGRangeBarChart,
  LGScatterChart,
  LGSectionHeader,
  LGSegmentedControl,
  LGSimpleGrid,
  LGSparkline,
  LGStatisticCard,
  LGStatPill,
  LGStatusChip,
  LGTaskProgressCard,
  LGTimeline,
  LGWaterfallChart,
  useLGTheme,
  useLGToast,
  type LGChartStyle,
  type LGGridColumn,
} from '../lib/index.ts';

interface DemoRow {
  id: string;
  name: string;
  module: string;
  latency: number;
  coverage: number;
  status: 'ok' | 'warn' | 'sync';
  note: string;
}

const GRID_ROWS: DemoRow[] = [
  { id: 'r1', name: 'LGPigmentBackground', module: 'Surfaces', latency: 0.4, coverage: 96, status: 'ok', note: '三光斑 GPU 合成动画，滚动自动暂停。' },
  { id: 'r2', name: 'LGGlassSlider', module: 'Controls', latency: 0.2, coverage: 94, status: 'ok', note: 'Pointer capture 拖拽跟手，气泡数字等宽对齐。' },
  { id: 'r3', name: 'LGSlideToConfirm', module: 'Patterns', latency: 0.3, coverage: 92, status: 'ok', note: '轨道固定承接手势，兼容玻璃开启/关闭两种模式。' },
  { id: 'r4', name: 'LGDataGrid', module: 'Data', latency: 1.1, coverage: 89, status: 'sync', note: '支持 Shift 区间多选、三态排序与全局坐标列宽拖拽。' },
  { id: 'r5', name: 'LGLineChart', module: 'Charts', latency: 0.9, coverage: 91, status: 'ok', note: 'Fritsch-Carlson 单调三次样条，避免尖峰过冲。' },
  { id: 'r6', name: 'LGToastCenter', module: 'Patterns', latency: 0.3, coverage: 93, status: 'warn', note: '6 方位堆栈、重复聚合、悬停暂停与滑动关闭。' },
  { id: 'r7', name: 'LGDock', module: 'Navigation', latency: 0.5, coverage: 90, status: 'ok', note: '余弦平方放大曲线与基线抬升反馈。' },
  { id: 'r8', name: 'LGCommandPalette', module: 'Patterns', latency: 0.6, coverage: 95, status: 'ok', note: '模糊搜索打分排序与键盘上下回车导航。' },
];

const MONTHS = ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月'];

export function DataAndChartsSection() {
  const { colors, chartStyle, effectiveChartStyle, setChartStyle, usesDynamicGlass } = useLGTheme();
  const { push } = useLGToast();
  const countdownTarget = useMemo(() => Date.now() + 8 * 3600_000 + 24 * 60_000, []);
  const columns: LGGridColumn<DemoRow>[] = [
    { id: 'name', title: '组件名称', width: 200, sortable: true, resizable: true, sortValue: (r) => r.name, render: (r) => <span style={{ fontWeight: 600 }}>{r.name}</span> },
    { id: 'module', title: '所属模块', width: 120, sortable: true, resizable: true, sortValue: (r) => r.module, render: (r) => <span className="lg-muted">{r.module}</span> },
    { id: 'latency', title: '帧耗时 (ms)', width: 110, align: 'right', sortable: true, resizable: true, sortValue: (r) => r.latency, render: (r) => <span className="lg-tabular">{r.latency.toFixed(1)}</span> },
    { id: 'coverage', title: '覆盖率', width: 96, align: 'right', sortable: true, sortValue: (r) => r.coverage, render: (r) => <span className="lg-tabular">{r.coverage}%</span> },
    {
      id: 'status',
      title: '状态',
      width: 110,
      render: (r) =>
        r.status === 'ok' ? (
          <LGStatusChip label="就绪" tone="success" />
        ) : r.status === 'sync' ? (
          <LGStatusChip label="演进中" tone="info" />
        ) : (
          <LGStatusChip label="待手测" tone="warning" />
        ),
    },
  ];

  const carouselItems = [
    { id: 'c1', title: '双轨液态玻璃架构', desc: '光学内容卡与动态悬浮胶囊解耦，杜绝双层模糊叠加。', bg: colors.pigmentPrimary },
    { id: 'c2', title: '14 套矿彩与现代撞色', desc: '全部通过 WCAG AA 浅/深色对比度校验。', bg: colors.accentSecondary },
    { id: 'c3', title: '无界连续背景', desc: '支持实时关闭液态玻璃，自动降级为经典实底回退。', bg: colors.chartTertiary },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Metrics, Gauge, Activity Rings */}
      <LGCard padding={18}>
        <LGSectionHeader title="滚动指标、仪表盘、活动圆环与头像堆叠" icon="gauge" />
        <LGSimpleGrid minItemWidth={180} gap={12}>
          <LGStatisticCard title="活跃组件" value="96" unit="个" trend="+14%" icon="cube" />
          <LGStatisticCard title="内置色系" value="14" unit="套" trend="+6%" icon="paintpalette" />
          <LGMetricTile title="渲染帧率" value="60 fps" delta="稳态合成" icon="zap" positive />
          <LGMetricTile title="包体积" value="0 UI 依赖" delta="纯 React + CSS" icon="layers" positive />
        </LGSimpleGrid>
        <div className="lg-row-wrap" style={{ gap: 28, marginTop: 18, alignItems: 'center' }}>
          <LGGauge value={78} label="设计一致性" />
          <LGActivityRings
            items={[
              { id: 'a1', label: '对比度', progress: 1.0, color: colors.accent },
              { id: 'a2', label: '控件覆盖', progress: 0.92, color: colors.accentSecondary },
              { id: 'a3', label: '动效流畅度', progress: 0.84, color: colors.highlight },
            ]}
          />
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <LGAvatarGroup
              members={[
                { id: '1', name: '林玉', tint: colors.accent },
                { id: '2', name: '苏白', tint: colors.accentSecondary },
                { id: '3', name: '陈木', tint: colors.chartTertiary },
                { id: '4', name: '周砚', tint: colors.chartQuaternary },
                { id: '5', name: '陆清', tint: colors.highlight },
                { id: '6', name: '顾北', tint: colors.info },
              ]}
            />
            <div className="lg-row" style={{ gap: 8 }}>
              <LGStatPill label="未读" value="12" tint={colors.danger} />
              <LGBadge count={128} maxCount={99} />
              <LGBadge count={8} tint={colors.success} soft />
            </div>
            <LGCountdown targetTimestampMs={countdownTarget} />
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
            <span className="lg-text-caption lg-muted">迷你趋势线 (Sparkline)</span>
            <LGSparkline values={[18, 22, 19, 28, 26, 35, 33, 44, 42, 51]} />
          </div>
        </div>
      </LGCard>

      {/* 12 Interactive SVG Charts */}
      <LGCard padding={18}>
        <LGSectionHeader
          title="12 类液态玻璃数据图表"
          subtitle={!usesDynamicGlass && chartStyle === 'liquidGlass' ? '液态玻璃已关闭，图表已自动降级为「经典实底」' : '悬停折线图支持跨图光标联动与无障碍数据表切换'}
          icon="chart"
          trailing={
            <LGSegmentedControl<LGChartStyle>
              size="small"
              value={chartStyle}
              onChange={setChartStyle}
              options={[
                { value: 'liquidGlass', label: '玻璃' },
                { value: 'solid', label: '实底' },
                { value: 'minimal', label: '极简' },
              ]}
            />
          }
        />
        <div className="lg-text-caption lg-subtle" style={{ marginBottom: 10 }}>
          当前生效样式：{effectiveChartStyle === 'liquidGlass' ? '液态玻璃' : effectiveChartStyle === 'solid' ? '经典实底' : '极简无框'}
        </div>
        <LGChartSyncProvider>
          <LGSimpleGrid minItemWidth={360} gap={16}>
            <LGCard padding={14}>
              <LGLineChart
                title="1. 折线图 (LineChart)"
                subtitle="悬停切换数据点 · 可切数据表"
                labels={MONTHS}
                unit="k"
                series={[
                  { id: 's1', name: '访问量', values: [24, 31, 29, 44, 52, 48, 63, 72] },
                  { id: 's2', name: '活跃度', values: [15, 19, 22, 28, 33, 31, 42, 49] },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGAreaChart
                title="2. 面积图 (AreaChart)"
                subtitle="堆叠渐变填充"
                labels={MONTHS}
                stacked
                unit="k"
                series={[
                  { id: 'a1', name: '桌面端', values: [18, 22, 24, 28, 31, 34, 39, 44] },
                  { id: 'a2', name: '移动端', values: [12, 16, 15, 19, 24, 27, 30, 36] },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGBarChart
                title="3. 柱状图 (BarChart)"
                subtitle="分组对比与玻璃高光边"
                labels={['Q1', 'Q2', 'Q3', 'Q4']}
                unit="万"
                series={[
                  { id: 'b1', name: '新增', values: [32, 46, 54, 68] },
                  { id: 'b2', name: '留存', values: [26, 38, 45, 59] },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGDonutChart
                title="4. 环形占比图 (DonutChart)"
                subtitle="悬停扇区或图例实时高亮"
                slices={[
                  { id: 'd1', label: 'Controls', value: 38 },
                  { id: 'd2', label: 'Charts', value: 24 },
                  { id: 'd3', label: 'Data', value: 20 },
                  { id: 'd4', label: 'Patterns', value: 18 },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGComposedChart
                title="5. 复合图 (ComposedChart)"
                subtitle="柱状总量 + 趋势折线"
                labels={MONTHS.slice(0, 6)}
                barValues={[120, 160, 148, 210, 240, 280]}
                lineValues={[18, 24, 22, 31, 36, 42]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGWaterfallChart
                title="6. 瀑布图 (WaterfallChart)"
                subtitle="增量/减量累计追踪"
                items={[
                  { label: '期初', value: 100, isTotal: true },
                  { label: '新购', value: 42 },
                  { label: '扩容', value: 24 },
                  { label: '流失', value: -18 },
                  { label: '运维', value: -12 },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGRangeBarChart
                title="7. 区间条形图 (RangeBarChart)"
                subtitle="响应耗时 P10–P90"
                items={[
                  { id: 'p1', label: '渲染', low: 2, high: 14 },
                  { id: 'p2', label: '主题', low: 0.5, high: 4 },
                  { id: 'p3', label: '动画', low: 4, high: 16 },
                  { id: 'p4', label: '图表', low: 6, high: 19 },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGScatterChart
                title="8. 散点图 (ScatterChart)"
                subtitle="含线性回归拟合线与 R²"
                points={[
                  { x: 1, y: 12, r: 5, group: 0 }, { x: 2, y: 18, r: 7, group: 0 },
                  { x: 3, y: 24, r: 6, group: 1 }, { x: 4, y: 31, r: 8, group: 1 },
                  { x: 5, y: 39, r: 5, group: 2 }, { x: 6, y: 48, r: 9, group: 0 },
                  { x: 7, y: 55, r: 6, group: 2 }, { x: 8, y: 61, r: 7, group: 1 },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGHeatMap
                title="9. 热力矩阵图 (HeatMap)"
                subtitle="周内活跃度分布"
                rowLabels={['周一', '周三', '周五', '周日']}
                colLabels={['00', '04', '08', '12', '16', '20']}
                values={[
                  [2, 1, 5, 9, 8, 6],
                  [1, 1, 6, 8, 10, 7],
                  [3, 2, 7, 9, 9, 8],
                  [4, 2, 3, 6, 7, 5],
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGHistogram
                title="10. 直方图 + KDE (Histogram)"
                subtitle="样本频率分布与核密度曲线"
                values={[12, 15, 16, 18, 19, 21, 22, 22, 24, 25, 25, 26, 28, 30, 32, 35, 38, 42, 46, 51]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGBoxPlot
                title="11. 箱线图 (BoxPlot)"
                subtitle="四分位距、须线与异常值"
                categories={[
                  { label: 'SwiftUI', values: [4, 6, 7, 8, 8, 9, 10, 12, 18] },
                  { label: 'React', values: [5, 7, 9, 10, 11, 12, 13, 15, 24] },
                  { label: 'Fallback', values: [2, 3, 4, 4, 5, 6, 7, 8, 10] },
                ]}
              />
            </LGCard>
            <LGCard padding={14}>
              <LGSectionHeader title="12. 迷你趋势与轮播 (Sparkline / Carousel)" subtitle="支持拖拽切换与自动高亮" />
              <div style={{ marginBottom: 12 }}>
                <LGSparkline values={[8, 14, 12, 20, 19, 28, 25, 36, 39, 46]} width={260} height={54} />
              </div>
              <LGCarousel
                items={carouselItems}
                height={112}
                renderItem={(it) => (
                  <div
                    style={{
                      height: '100%',
                      padding: '16px 46px',
                      display: 'flex',
                      flexDirection: 'column',
                      justifyContent: 'center',
                      background: `linear-gradient(135deg, ${it.bg}, color-mix(in srgb, ${it.bg} 55%, #101318))`,
                      color: '#FFF',
                    }}
                  >
                    <div style={{ fontSize: 15, fontWeight: 700 }}>{it.title}</div>
                    <div style={{ fontSize: 12, opacity: 0.86, marginTop: 4 }}>{it.desc}</div>
                  </div>
                )}
              />
            </LGCard>
          </LGSimpleGrid>
        </LGChartSyncProvider>
      </LGCard>

      {/* High-density DataGrid */}
      <LGCard padding={18}>
        <LGSectionHeader title="高密度数据网格 (DataGrid)" subtitle="支持筛选、三态排序、Shift 区间多选、列宽拖拽（全局坐标）与行展开详情" icon="table" />
        <LGDataGrid
          rows={GRID_ROWS}
          columns={columns}
          renderDetail={(row) => (
            <div className="lg-row-wrap" style={{ justifyContent: 'space-between', gap: 12 }}>
              <span className="lg-text-callout lg-muted">{row.note}</span>
              <LGKeyValueRow label="模块" value={row.module} copyable />
            </div>
          )}
        />
      </LGCard>

      {/* Descriptions, Timeline, Collapse, Disclosure, EntityRowCard */}
      <LGSimpleGrid minItemWidth={300} gap={14}>
        <LGCard padding={18}>
          <LGSectionHeader title="描述列表与键值复制" icon="list" />
          <LGDescriptions
            items={[
              { label: '架构', value: 'React 19 + TS 5' },
              { label: '构建工具', value: 'Vite 6' },
              { label: '样式方案', value: '原生 CSS Variables' },
              { label: '令牌同步', value: 'lg-export-tokens' },
            ]}
          />
          <div className="lg-soft-divider" style={{ margin: '12px 0' }} />
          <LGKeyValueRow label="默认色盘" value="yunshan" copyable />
          <LGKeyValueRow label="配色总数" value="14 套" />
        </LGCard>
        <LGCard padding={18}>
          <LGSectionHeader title="时间轴与折叠面板" icon="clock" />
          <LGTimeline
            items={[
              { id: 't1', time: '00:05', title: '导出 CSS 与 JSON 令牌', detail: '14 套浅/深色 19 个语义角色' },
              { id: 't2', time: '00:12', title: '完成核心组件与 12 类 SVG 图表', detail: '零额外 UI/CSS/图标库依赖' },
              { id: 't3', time: '00:18', title: '接入完整 Gallery 演练界面', detail: '支持实时关闭液态玻璃对比' },
            ]}
          />
        </LGCard>
      </LGSimpleGrid>

      <LGSimpleGrid minItemWidth={300} gap={14}>
        <LGCollapse
          items={[
            { id: 'f1', title: '为什么不引入 Tailwind 或第三方图表库？', content: '直接复用 Swift 端导出的原生 CSS Variables 与 pure SVG，体积更小且能实现 1:1 的光晕、高光边与对比度回退。' },
            { id: 'f2', title: '如何关闭液态玻璃兼容低版本设备？', content: '在「外观与定制」打开「液态玻璃效果」开关，所有 backdrop-filter 与图表高光会立即降级为实底高对比方案。' },
          ]}
        />
        <div className="lg-col" style={{ gap: 10 }}>
          <LGDisclosureCard title="可折叠玻璃卡片" subtitle="点击展开查看组件说明" defaultOpen>
            <div className="lg-text-callout lg-muted">用于收纳低频设置或附加详情，保持主界面通透克制。</div>
          </LGDisclosureCard>
          <LGEntityRowCard title="LiquidGlassUI Web" subtitle="零依赖 React 设计系统" icon="sparkles" badge="v0.1.0" />
        </div>
      </LGSimpleGrid>

      {/* ActionCard, TaskProgressCard & PosterCardContent */}
      <LGCard padding={18}>
        <LGSectionHeader title="通用操作卡、任务进度卡与 2:3 海报骨架" subtitle="与 Swift 版对齐的业务组合卡片原语，自动跟随色系与液态玻璃开关" icon="layers" />
        <LGSimpleGrid minItemWidth={260} gap={14}>
          <div className="lg-col" style={{ gap: 10 }}>
            <LGActionCard
              title="色彩令牌同步器"
              subtitle="v1.2.0"
              tagText="工具"
              statusText="已就绪"
              statusTone="success"
              icon="paintpalette"
              onClick={() => push({ title: '已打开「色彩令牌同步器」详情', tone: 'info' })}
            />
            <LGActionCard
              title="无障碍对比度审计"
              subtitle="v0.9.4"
              tagText="校验"
              statusText="待更新"
              statusTone="warning"
              icon="shield"
              tint={colors.warning}
              onClick={() => push({ title: '发现可用更新 v1.0.0', tone: 'warning' })}
            />
          </div>
          <LGTaskProgressCard
            title="资源构建"
            isActive
            statusText="运行中"
            current={18}
            total={24}
            activeItemName="liquid-glass.css"
            detail="正在校验浅/深色 WCAG AA 对比度"
            footer={
              <>
                <LGStatPill label="成功" value="16" tint={colors.success} />
                <LGStatPill label="警告" value="2" tint={colors.warning} />
                <LGStatPill label="失败" value="0" tint={colors.danger} />
              </>
            }
          />
          <div className="lg-row" style={{ gap: 12, alignItems: 'flex-start' }}>
            <LGPosterCardContent
              width={116}
              title="云山积雪主题集"
              subtitle="2026"
              metadataTrailing={<LGStatusChip label="默认" tone="info" />}
              artwork={
                <div
                  style={{
                    width: '100%',
                    height: '100%',
                    background: `radial-gradient(circle at 28% 22%, ${colors.pigmentPrimary}, ${colors.accent} 58%, ${colors.pigmentSecondary})`,
                  }}
                />
              }
              posterOverlay={
                <span
                  style={{
                    position: 'absolute',
                    top: 6,
                    right: 6,
                    fontSize: 10,
                    fontWeight: 700,
                    padding: '1px 6px',
                    borderRadius: 999,
                    background: 'rgba(12, 16, 24, 0.58)',
                    color: '#FFF',
                  }}
                >
                  2:3
                </span>
              }
            />
            <LGPosterCardContent
              width={116}
              stylePreset="compact"
              title="珊瑚海盐撞色"
              subtitle="14 色系"
              artwork={
                <div
                  style={{
                    width: '100%',
                    height: '100%',
                    background: `linear-gradient(135deg, ${colors.highlight}, ${colors.accentSecondary} 55%, ${colors.chartTertiary})`,
                  }}
                />
              }
            />
          </div>
        </LGSimpleGrid>
      </LGCard>
    </div>
  );
}
