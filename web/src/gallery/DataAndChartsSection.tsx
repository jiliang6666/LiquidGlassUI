import { useEffect, useMemo, useState } from 'react';
import {
  LGActionCard,
  LGActivityRings,
  LGAreaChart,
  LGAvatarGroup,
  LGBadge,
  LGBarChart,
  LGBoxPlot,
  LGButton,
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
  LGRollingNumber,
  LGScatterChart,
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
import { DemoCard } from './OverviewAndMotion.tsx';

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

type ChartCategory = 'all' | 'trend' | 'comparison' | 'distribution';

interface MetricPreset {
  revenue: number;
  revenueTrend: string;
  revenueSpark: number[];
  components: number;
  compTrend: string;
  latency: number;
  latencyTrend: string;
  errorRate: number;
  errorTrend: string;
  fps: number;
  gauge: number;
  rings: [number, number, number];
  taskDone: number;
  taskTotal: number;
  taskFile: string;
}

const METRIC_PRESETS: readonly MetricPreset[] = [
  {
    revenue: 128460,
    revenueTrend: '+14.8%',
    revenueSpark: [64, 72, 68, 86, 94, 102, 118, 128],
    components: 96,
    compTrend: '0.0%',
    latency: 8.4,
    latencyTrend: '-11.2%',
    errorRate: 0.14,
    errorTrend: '持平',
    fps: 60,
    gauge: 84,
    rings: [1.25, 0.92, 0.78],
    taskDone: 18,
    taskTotal: 24,
    taskFile: 'liquid-glass.css',
  },
  {
    revenue: 164920,
    revenueTrend: '+28.4%',
    revenueSpark: [82, 90, 104, 116, 128, 142, 155, 165],
    components: 108,
    compTrend: '+12.5%',
    latency: 6.2,
    latencyTrend: '-26.1%',
    errorRate: 0.08,
    errorTrend: '-0.06%',
    fps: 120,
    gauge: 96,
    rings: [1.42, 1.08, 0.94],
    taskDone: 22,
    taskTotal: 24,
    taskFile: 'TrendCharts.tsx',
  },
  {
    revenue: 94280,
    revenueTrend: '-5.6%',
    revenueSpark: [112, 108, 105, 101, 98, 97, 95, 94],
    components: 96,
    compTrend: '—',
    latency: 12.1,
    latencyTrend: '+3.4%',
    errorRate: 0.22,
    errorTrend: '+0.08%',
    fps: 60,
    gauge: 62,
    rings: [0.88, 0.66, 0.54],
    taskDone: 9,
    taskTotal: 24,
    taskFile: 'palettes.ts',
  },
];

function ChartTagCard({
  id,
  tag,
  children,
}: {
  id: string;
  tag: string;
  children: React.ReactNode;
}) {
  const { colors, isDark } = useLGTheme();
  return (
    <LGCard id={id} padding={14} style={{ scrollMarginTop: 18, position: 'relative' }}>
      <div style={{ display: 'flex', justifyContent: 'flex-end', marginBottom: 4 }}>
        <span
          style={{
            fontSize: 10.5,
            fontFamily: 'var(--lg-font-mono)',
            fontWeight: 550,
            padding: '1px 7px',
            borderRadius: 999,
            color: colors.accent,
            background: `color-mix(in srgb, ${colors.accent} ${isDark ? 18 : 10}%, transparent)`,
          }}
        >
          {tag}
        </span>
      </div>
      {children}
    </LGCard>
  );
}

export function DataAndChartsSection({ focusAnchor }: { focusAnchor?: string | null } = {}) {
  const { colors, chartStyle, effectiveChartStyle, setChartStyle, usesDynamicGlass } = useLGTheme();
  const { push } = useLGToast();
  const [presetIdx, setPresetIdx] = useState(0);
  const [chartCategory, setChartCategory] = useState<ChartCategory>(() =>
    focusAnchor?.startsWith('demo-chart-') ? 'all' : 'trend'
  );
  const [selectedRowCount, setSelectedRowCount] = useState(0);

  useEffect(() => {
    if (focusAnchor?.startsWith('demo-chart-')) {
      setChartCategory('all');
    }
  }, [focusAnchor]);
  const countdownTarget = useMemo(() => Date.now() + 8 * 3600_000 + 24 * 60_000, []);
  const m = METRIC_PRESETS[presetIdx];

  const randomizeMetrics = () => {
    setPresetIdx((i) => (i + 1) % METRIC_PRESETS.length);
  };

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
    { id: 'c2', title: '16 套矿彩、撞色与淡雅色系', desc: '全部通过 WCAG AA 浅/深色对比度校验。', bg: colors.accentSecondary },
    { id: 'c3', title: '纵向滚动零阻塞', desc: 'LGCarousel 仅在水平拖拽超过 6px 时锁定手势，页面滚屏顺畅自然。', bg: colors.chartTertiary },
  ];

  const showTrend = chartCategory === 'all' || chartCategory === 'trend';
  const showComp = chartCategory === 'all' || chartCategory === 'comparison';
  const showDist = chartCategory === 'all' || chartCategory === 'distribution';

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      {/* Metrics, Rolling Numbers, Gauge, Activity Rings */}
      <DemoCard
        id="demo-metrics"
        title="滚动指标、仪表盘与活动圆环"
        tags={['<LGStatisticCard />', '<LGRollingNumber />', '<LGGauge />', '<LGActivityRings />']}
        description="支持平滑三次缓动滚动画数、上升/持平/下降三态趋势徽章、多圈活动环叠加阴影与内嵌趋势线。"
        icon="gauge"
        trailing={
          <LGButton size="small" kind="prominent" leadingIcon="refresh" onClick={randomizeMetrics}>
            随机刷新指标与进度
          </LGButton>
        }
        code={`<LGStatisticCard
  title="月度流水"
  prefix="¥"
  numericValue={128460}
  trend="+14.8%"
  trendLabel="较上月"
  sparkline={[64, 72, 86, 102, 128]}
/>
<LGGauge value={84} label="设计一致性" />
<LGActivityRings items={[{ id: 'a1', label: '对比度', progress: 1.25, color: colors.accent }]} />`}
      >
        <LGSimpleGrid minItemWidth={175} gap={12}>
          <LGStatisticCard
            title="月度活跃流水"
            prefix="¥"
            numericValue={m.revenue}
            trend={m.revenueTrend}
            trendLabel="较上月"
            icon="sparkles"
            sparkline={m.revenueSpark}
          />
          <LGStatisticCard
            title="活跃组件数"
            numericValue={m.components}
            unit="个"
            trend={m.compTrend}
            trendLabel="较上周期"
            icon="cube"
          />
          <LGStatisticCard
            title="渲染平均耗时"
            numericValue={m.latency}
            decimals={1}
            unit="ms"
            trend={m.latencyTrend}
            trendLabel="P95 基线"
            icon="zap"
          />
          <LGMetricTile
            title="合成帧率"
            value={`${m.fps} fps`}
            delta={`错误率 ${m.errorRate.toFixed(2)}% (${m.errorTrend})`}
            icon="gauge"
            positive={m.errorRate <= 0.18}
          />
        </LGSimpleGrid>

        <div className="lg-row-wrap" style={{ gap: 28, marginTop: 20, alignItems: 'center' }}>
          <LGGauge value={m.gauge} label="设计一致性" />
          <LGActivityRings
            items={[
              { id: 'a1', label: '对比度 (超额圈)', progress: m.rings[0], color: colors.accent },
              { id: 'a2', label: '控件覆盖', progress: m.rings[1], color: colors.accentSecondary },
              { id: 'a3', label: '动效流畅度', progress: m.rings[2], color: colors.highlight },
            ]}
          />
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div className="lg-subtle-fill" style={{ padding: '8px 12px', borderRadius: 10 }}>
              <div className="lg-text-caption lg-muted">独立滚动数字 (LGRollingNumber / LGCountUp)</div>
              <div className="lg-text-title" style={{ marginTop: 2, color: colors.accent }}>
                <LGRollingNumber value={m.revenue} prefix="¥" decimals={0} />
              </div>
            </div>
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
        </div>
      </DemoCard>

      {/* 12 Interactive SVG Charts */}
      <DemoCard
        id="demo-charts"
        title="12 类液态玻璃数据图表"
        tags={['<LGChartSyncProvider />', '12 SVG Charts']}
        description={
          !usesDynamicGlass && chartStyle === 'liquidGlass'
            ? '液态玻璃已关闭，图表已自动降级为「经典实底」；悬停支持零抖动悬浮提示卡与跨图联动。'
            : '悬停任意图表查看多系列液态玻璃提示卡，折线/面积/复合图支持跨图光标联动与数据表切换。'
        }
        icon="chart"
        trailing={
          <div className="lg-row-wrap" style={{ gap: 8 }}>
            <LGSegmentedControl<ChartCategory>
              size="small"
              value={chartCategory}
              onChange={setChartCategory}
              options={[
                { value: 'trend', label: '趋势序列' },
                { value: 'comparison', label: '对比构成' },
                { value: 'distribution', label: '分布统计' },
                { value: 'all', label: '全部 12 类' },
              ]}
            />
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
          </div>
        }
        code={`<LGChartSyncProvider>
  <LGLineChart title="访问趋势" labels={['1月','2月','3月']} series={[{ id: 's1', name: '访问量', values: [24, 31, 44] }]} />
  <LGBarChart title="季度对比" labels={['Q1','Q2']} series={[{ id: 'b1', name: '新增', values: [32, 46] }]} />
</LGChartSyncProvider>`}
      >
        <div className="lg-text-caption lg-subtle" style={{ marginBottom: 12 }}>
          当前生效样式：{effectiveChartStyle === 'liquidGlass' ? '液态玻璃' : effectiveChartStyle === 'solid' ? '经典实底' : '极简无框'} · 默认展示「趋势序列」保持首屏清爽，可按场景切换或查看「全部 12 类」
        </div>
        <LGChartSyncProvider>
          <LGSimpleGrid minItemWidth={360} gap={16}>
            {showTrend && (
              <>
                <ChartTagCard id="demo-chart-line" tag="<LGLineChart />">
                  <LGLineChart
                    title="1. 折线图"
                    subtitle="跨图光标联动 · 悬停多系列浮层 · 可切数据表"
                    labels={MONTHS}
                    unit="k"
                    series={[
                      { id: 's1', name: '访问量', values: [24, 31, 29, 44, 52, 48, 63, 72] },
                      { id: 's2', name: '活跃度', values: [15, 19, 22, 28, 33, 31, 42, 49] },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-area" tag="<LGAreaChart />">
                  <LGAreaChart
                    title="2. 面积图"
                    subtitle="堆叠渐变填充 · 跨图联动"
                    labels={MONTHS}
                    stacked
                    unit="k"
                    series={[
                      { id: 'a1', name: '桌面端', values: [18, 22, 24, 28, 31, 34, 39, 44] },
                      { id: 'a2', name: '移动端', values: [12, 16, 15, 19, 24, 27, 30, 36] },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-composed" tag="<LGComposedChart />">
                  <LGComposedChart
                    title="3. 复合图"
                    subtitle="柱状总量 + 趋势折线双轴叠加"
                    labels={MONTHS.slice(0, 6)}
                    barValues={[120, 160, 148, 210, 240, 280]}
                    lineValues={[18, 24, 22, 31, 36, 42]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-sparkline" tag="<LGSparkline />">
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                    <div>
                      <div style={{ fontSize: 13.5, fontWeight: 650 }}>4. 迷你趋势线</div>
                      <div className="lg-text-caption lg-muted">支持 100% 响应式宽度、末端光晕点与常量平直数据居中</div>
                    </div>
                    <div className="lg-subtle-fill" style={{ padding: 12, borderRadius: 12, display: 'flex', flexDirection: 'column', gap: 12 }}>
                      <div>
                        <div className="lg-text-caption lg-muted" style={{ marginBottom: 4 }}>上升趋势（width=&quot;100%&quot;）</div>
                        <LGSparkline values={[8, 14, 12, 20, 19, 28, 25, 36, 39, 46]} width="100%" height={44} />
                      </div>
                      <div>
                        <div className="lg-text-caption lg-muted" style={{ marginBottom: 4 }}>平稳基线（常量数据垂直居中）</div>
                        <LGSparkline values={[42, 42, 42, 42, 42, 42]} width="100%" height={32} color={colors.accentSecondary} />
                      </div>
                    </div>
                  </div>
                </ChartTagCard>
              </>
            )}

            {showComp && (
              <>
                <ChartTagCard id="demo-chart-bar" tag="<LGBarChart />">
                  <LGBarChart
                    title="5. 柱状图"
                    subtitle="稳态表头零跳动 · 悬停全系列提示"
                    labels={['Q1', 'Q2', 'Q3', 'Q4']}
                    unit="万"
                    series={[
                      { id: 'b1', name: '新增', values: [32, 46, 54, 68] },
                      { id: 'b2', name: '留存', values: [26, 38, 45, 59] },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-donut" tag="<LGDonutChart />">
                  <LGDonutChart
                    title="6. 环形占比图"
                    subtitle="悬停扇区或图例实时高亮"
                    slices={[
                      { id: 'd1', label: 'Controls', value: 38 },
                      { id: 'd2', label: 'Charts', value: 24 },
                      { id: 'd3', label: 'Data', value: 20 },
                      { id: 'd4', label: 'Patterns', value: 18 },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-waterfall" tag="<LGWaterfallChart />">
                  <LGWaterfallChart
                    title="7. 瀑布图"
                    subtitle="增量/减量累计追踪与悬停明细"
                    items={[
                      { label: '期初', value: 100, isTotal: true },
                      { label: '新购', value: 42 },
                      { label: '扩容', value: 24 },
                      { label: '流失', value: -18 },
                      { label: '运维', value: -12 },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-range" tag="<LGRangeBarChart />">
                  <LGRangeBarChart
                    title="8. 区间条形图"
                    subtitle="响应耗时 P10–P90（ms）"
                    unit="ms"
                    items={[
                      { id: 'p1', label: '渲染', low: 2, high: 14 },
                      { id: 'p2', label: '主题', low: 0.5, high: 4 },
                      { id: 'p3', label: '动画', low: 4, high: 16 },
                      { id: 'p4', label: '图表', low: 6, high: 19 },
                    ]}
                  />
                </ChartTagCard>
              </>
            )}

            {showDist && (
              <>
                <ChartTagCard id="demo-chart-scatter" tag="<LGScatterChart />">
                  <LGScatterChart
                    title="9. 散点图"
                    subtitle="含线性回归拟合线、R² 与最近点吸附提示"
                    points={[
                      { x: 1, y: 12, r: 5, group: 0 }, { x: 2, y: 18, r: 7, group: 0 },
                      { x: 3, y: 24, r: 6, group: 1 }, { x: 4, y: 31, r: 8, group: 1 },
                      { x: 5, y: 39, r: 5, group: 2 }, { x: 6, y: 48, r: 9, group: 0 },
                      { x: 7, y: 55, r: 6, group: 2 }, { x: 8, y: 61, r: 7, group: 1 },
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-heatmap" tag="<LGHeatMap />">
                  <LGHeatMap
                    title="10. 热力矩阵图"
                    subtitle="周内活跃度分布 · 悬停读取格子精确值"
                    rowLabels={['周一', '周三', '周五', '周日']}
                    colLabels={['00', '04', '08', '12', '16', '20']}
                    values={[
                      [2, 1, 5, 9, 8, 6],
                      [1, 1, 6, 8, 10, 7],
                      [3, 2, 7, 9, 9, 8],
                      [4, 2, 3, 6, 7, 5],
                    ]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-histogram" tag="<LGHistogram />">
                  <LGHistogram
                    title="11. 直方图 + KDE"
                    subtitle="样本频率分布与核密度曲线"
                    values={[12, 15, 16, 18, 19, 21, 22, 22, 24, 25, 25, 26, 28, 30, 32, 35, 38, 42, 46, 51]}
                  />
                </ChartTagCard>
                <ChartTagCard id="demo-chart-boxplot" tag="<LGBoxPlot />">
                  <LGBoxPlot
                    title="12. 箱线图"
                    subtitle="四分位距、须线与异常值悬停检视"
                    categories={[
                      { label: 'SwiftUI', values: [4, 6, 7, 8, 8, 9, 10, 12, 18] },
                      { label: 'React', values: [5, 7, 9, 10, 11, 12, 13, 15, 24] },
                      { label: 'Fallback', values: [2, 3, 4, 4, 5, 6, 7, 8, 10] },
                    ]}
                  />
                </ChartTagCard>
              </>
            )}
          </LGSimpleGrid>
        </LGChartSyncProvider>
      </DemoCard>

      {/* High-density DataGrid */}
      <DemoCard
        id="demo-datagrid"
        title="高密度数据网格"
        tags={['<LGDataGrid />']}
        description="支持实时检索、三态列排序、Shift 区间多选、列宽拖拽（双击重置）、行展开详情以及受控回调。"
        icon="table"
        trailing={
          selectedRowCount > 0 ? (
            <LGStatPill label="回调已选" value={`${selectedRowCount} 行`} />
          ) : undefined
        }
        code={`<LGDataGrid
  rows={rows}
  columns={columns}
  onSelectionChange={(ids) => setSelectedCount(ids.size)}
  renderDetail={(row) => <div>{row.note}</div>}
/>`}
      >
        <LGDataGrid
          rows={GRID_ROWS}
          columns={columns}
          onSelectionChange={(ids) => setSelectedRowCount(ids.size)}
          renderDetail={(row) => (
            <div className="lg-row-wrap" style={{ justifyContent: 'space-between', gap: 12 }}>
              <span className="lg-text-callout lg-muted">{row.note}</span>
              <LGKeyValueRow label="模块" value={row.module} copyable />
            </div>
          )}
        />
      </DemoCard>

      {/* Carousel */}
      <DemoCard
        id="demo-carousel"
        title="手势轮播视图"
        tags={['<LGCarousel />']}
        description="支持左右拖拽切换与指示点导航，使用轴锁识别确保纵向浏览页面不被手势拦截。"
        icon="layers"
        code={`<LGCarousel items={slides} height={140} renderItem={(item) => <div>{item.title}</div>} />`}
      >
        <LGCarousel
          items={carouselItems}
          height={136}
          renderItem={(it) => (
            <div
              style={{
                height: '100%',
                padding: '18px 52px',
                display: 'flex',
                flexDirection: 'column',
                justifyContent: 'center',
                background: `linear-gradient(135deg, ${it.bg}, color-mix(in srgb, ${it.bg} 55%, #101318))`,
                color: '#FFF',
              }}
            >
              <div style={{ fontSize: 16, fontWeight: 700 }}>{it.title}</div>
              <div style={{ fontSize: 12.5, opacity: 0.88, marginTop: 5 }}>{it.desc}</div>
            </div>
          )}
        />
      </DemoCard>

      {/* Descriptions, Timeline, Collapse, Disclosure, EntityRowCard */}
      <DemoCard
        id="demo-info-collapse"
        title="描述列表、时间轴与平滑折叠容器"
        tags={['<LGDescriptions />', '<LGTimeline />', '<LGCollapse />', '<LGDisclosureCard />', '<LGEntityRowCard />']}
        description="结构化键值信息、时间节点以及基于 CSS grid-template-rows 的丝滑展开/收起面板。"
        icon="list"
        code={`<LGCollapse items={[{ id: '1', title: '展开说明', content: '平滑过渡，支持受控 open / onOpenChange' }]} />
<LGDisclosureCard title="可折叠玻璃卡片" defaultOpen>...</LGDisclosureCard>`}
      >
        <LGSimpleGrid minItemWidth={300} gap={14} style={{ marginBottom: 14 }}>
          <LGCard padding={16}>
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
            <LGKeyValueRow label="配色总数" value="16 套" />
          </LGCard>
          <LGCard padding={16}>
            <LGTimeline
              items={[
                { id: 't1', time: '00:05', title: '导出 CSS 与 JSON 令牌', detail: '16 套浅/深色 19 个语义角色' },
                { id: 't2', time: '00:12', title: '完成核心组件与 12 类 SVG 图表', detail: '零额外 UI/CSS/图标库依赖' },
                { id: 't3', time: '00:18', title: '接入完整 Gallery 演练界面', detail: '支持实时关闭液态玻璃对比' },
              ]}
            />
          </LGCard>
        </LGSimpleGrid>

        <LGSimpleGrid minItemWidth={300} gap={14}>
          <LGCollapse
            items={[
              { id: 'f1', title: '为什么不引入 Tailwind 或第三方图表库？', content: '直接复用原生 CSS Variables 与 pure SVG，体积更小且能精准呈现光晕、高光边与对比度回退。' },
              { id: 'f2', title: '如何关闭液态玻璃兼容低性能设备？', content: '点击顶部「快速换肤」或在「外观与定制」关闭「液态玻璃效果」，全部表面和图表会立即降级为实底高对比方案。' },
            ]}
          />
          <div className="lg-col" style={{ gap: 10 }}>
            <LGDisclosureCard title="可折叠玻璃卡片" subtitle="平滑 0fr -> 1fr 过渡动画" defaultOpen>
              <div className="lg-text-callout lg-muted">用于收纳低频设置或附加详情，保持主界面通透克制。</div>
            </LGDisclosureCard>
            <LGEntityRowCard title="LiquidGlassUI Web" subtitle="零依赖 React 设计系统" icon="sparkles" badge="v0.1.1" />
          </div>
        </LGSimpleGrid>
      </DemoCard>

      {/* ActionCard, TaskProgressCard & PosterCardContent */}
      <DemoCard
        id="demo-business-cards"
        title="业务操作卡、实时任务进度与海报骨架"
        tags={['<LGActionCard />', '<LGTaskProgressCard />', '<LGPosterCardContent />']}
        description="开箱即用的业务卡片原语；任务进度卡内置高辨识度滚动百分比、运行流光与旋转同步指示。"
        icon="layers"
        trailing={
          <LGButton size="small" leadingIcon="refresh" onClick={randomizeMetrics}>
            切换任务进度
          </LGButton>
        }
        code={`<LGTaskProgressCard
  title="资源构建"
  isActive
  statusText="运行中"
  current={18}
  total={24}
  activeItemName="liquid-glass.css"
  detail="正在校验浅/深色 WCAG AA 对比度"
/>`}
      >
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
              icon="lock"
              tint={colors.warning}
              onClick={() => push({ title: '发现可用更新 v1.0.0', tone: 'warning' })}
            />
          </div>
          <LGTaskProgressCard
            title="资源构建"
            isActive={m.taskDone < m.taskTotal}
            statusText={m.taskDone < m.taskTotal ? '运行中' : '已完成'}
            current={m.taskDone}
            total={m.taskTotal}
            activeItemName={m.taskFile}
            detail="正在校验浅/深色 WCAG AA 对比度"
            footer={
              <>
                <LGStatPill label="成功" value={String(Math.max(0, m.taskDone - 2))} tint={colors.success} />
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
      </DemoCard>
    </div>
  );
}
