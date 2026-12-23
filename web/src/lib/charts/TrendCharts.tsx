import { useId, useState } from 'react';
import { LGChartMath, type LGPoint } from '../core/math.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';
import { LGChartDataTable, LGChartHeader, LGChartLegend, LGChartPlotWell, useChartPalette, useLGChartSync } from './foundations.tsx';

export interface LGSeries {
  id: string;
  name: string;
  values: number[];
  color?: string;
}

function buildCurve(points: LGPoint[], smooth: boolean): string {
  if (points.length === 0) return '';
  return LGChartMath.pathFromPoints(smooth ? LGChartMath.monotoneCubicPoints(points, 10) : points);
}

// 1. LGLineChart
export function LGLineChart({
  title,
  subtitle,
  labels,
  series,
  height = 190,
  unit = '',
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: readonly LGSeries[];
  height?: number;
  unit?: string;
}) {
  const uid = useId();
  const palette = useChartPalette();
  const { isDark, colors } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const sync = useLGChartSync();
  const [localIdx, setLocalIdx] = useState<number | null>(null);
  const [showTable, setShowTable] = useState(false);

  const activeIdx = localIdx ?? sync?.activeIndex ?? null;
  const allVals = series.flatMap((s) => s.values);
  const scale = LGChartMath.niceScale(allVals, 4, true);
  const w = 520;
  const pad = { l: 10, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const xAt = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  const isGlass = effectiveChartStyle === 'liquidGlass';
  const showSymbols = !isGlass && labels.length <= 16;
  const readoutIdx = labels.length > 0 ? (activeIdx !== null && activeIdx < labels.length ? activeIdx : labels.length - 1) : -1;
  const primary = series[0];
  const metricText = primary && readoutIdx >= 0 && readoutIdx < primary.values.length
    ? `${LGChartMath.formatAxisValue(primary.values[readoutIdx])} ${unit}`.trim()
    : undefined;

  return (
    <div>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={metricText}
        metricCaption={primary && readoutIdx >= 0 ? `${labels[readoutIdx]} · ${primary.name}` : undefined}
        showTable={showTable}
        onToggleTable={() => setShowTable((t) => !t)}
      />
      <LGChartLegend entries={series.map((s, i) => ({ id: s.id, label: s.name, color: s.color ?? palette[i % palette.length] }))} />
      <LGChartPlotWell>
        {showTable ? (
          <LGChartDataTable headers={['时间', ...series.map((s) => s.name)]} rows={labels.map((l, i) => [l, ...series.map((s) => s.values[i] ?? '—')])} />
        ) : (
          <svg
            viewBox={`0 0 ${w} ${height}`}
            style={{ width: '100%', height, display: 'block', overflow: 'visible' }}
            onPointerMove={(e) => {
              const rect = e.currentTarget.getBoundingClientRect();
              const vx = ((e.clientX - rect.left) / Math.max(1, rect.width)) * w;
              const idx = Math.round(((vx - pad.l) / Math.max(1, pw)) * Math.max(1, labels.length - 1));
              const clamped = Math.min(labels.length - 1, Math.max(0, idx));
              setLocalIdx(clamped);
              sync?.setActive(clamped, uid);
            }}
            onPointerLeave={() => {
              setLocalIdx(null);
              sync?.setActive(null, uid);
            }}
          >
            {scale.ticks.map((t) => (
              <g key={t}>
                <line x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
                <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">
                  {LGChartMath.formatAxisValue(t)}
                </text>
              </g>
            ))}
            {labels.map((l, i) =>
              i % Math.max(1, Math.ceil(labels.length / 7)) === 0 ? (
                <text key={l + i} x={xAt(i)} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">
                  {l}
                </text>
              ) : null
            )}
            {series.map((s, si) => {
              const c = s.color ?? palette[si % palette.length];
              const pts = s.values.map((v, i) => ({ x: xAt(i), y: yAt(v) }));
              const d = buildCurve(pts, true);
              return (
                <g key={s.id}>
                  {isGlass && <path d={d} fill="none" stroke={c} strokeOpacity={isDark ? 0.28 : 0.16} strokeWidth={6} strokeLinecap="round" />}
                  <path d={d} fill="none" stroke={c} strokeWidth={2.2} strokeDasharray={si === 1 ? '6 4' : si === 2 ? '2 4' : undefined} strokeLinecap="round" />
                  {(showSymbols || activeIdx !== null) &&
                    pts.map((p, pi) =>
                      showSymbols || pi === activeIdx ? (
                        <circle
                          key={pi}
                          cx={p.x}
                          cy={p.y}
                          r={pi === activeIdx ? 4.5 : 2.8}
                          fill={isDark ? '#121822' : '#FFFFFF'}
                          stroke={c}
                          strokeWidth={pi === activeIdx ? 2.4 : 1.6}
                        />
                      ) : null
                    )}
                </g>
              );
            })}
            {activeIdx !== null && activeIdx < labels.length && (
              <line x1={xAt(activeIdx)} y1={pad.t} x2={xAt(activeIdx)} y2={pad.t + ph} stroke={colors.accent} strokeOpacity={isGlass ? 0.5 : 0.6} strokeWidth={isGlass ? 1.5 : 1} strokeDasharray={isGlass ? undefined : '3 3'} />
            )}
          </svg>
        )}
      </LGChartPlotWell>
    </div>
  );
}

// 2. LGAreaChart
export function LGAreaChart({
  title,
  subtitle,
  labels,
  series,
  height = 190,
  stacked = false,
  unit = '',
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: readonly LGSeries[];
  height?: number;
  stacked?: boolean;
  unit?: string;
}) {
  const uid = useId().replace(/:/g, '');
  const palette = useChartPalette();
  const { isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);

  const stackedVals = series.map((s, si) =>
    s.values.map((v, i) => (stacked ? series.slice(0, si + 1).reduce((sum, cur) => sum + (cur.values[i] ?? 0), 0) : v))
  );
  const scale = LGChartMath.niceScale(stackedVals.flat(), 4, true);
  const w = 520;
  const pad = { l: 10, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const xAt = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;
  const baseLine = yAt(scale.min);
  const isGlass = effectiveChartStyle === 'liquidGlass';
  if (labels.length === 0 || series.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const readoutIdx = hoverIdx !== null && hoverIdx < labels.length ? hoverIdx : labels.length - 1;

  return (
    <div>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={series[0] ? `${LGChartMath.formatAxisValue(series[0].values[readoutIdx])} ${unit}`.trim() : undefined}
        metricCaption={labels[readoutIdx]}
      />
      <LGChartLegend entries={series.map((s, i) => ({ id: s.id, label: s.name, color: s.color ?? palette[i % palette.length] }))} />
      <LGChartPlotWell>
        <svg
          viewBox={`0 0 ${w} ${height}`}
          style={{ width: '100%', height, display: 'block' }}
          onPointerMove={(e) => {
            const rect = e.currentTarget.getBoundingClientRect();
            const vx = ((e.clientX - rect.left) / Math.max(1, rect.width)) * w;
            setHoverIdx(Math.min(labels.length - 1, Math.max(0, Math.round(((vx - pad.l) / Math.max(1, pw)) * Math.max(1, labels.length - 1)))));
          }}
          onPointerLeave={() => setHoverIdx(null)}
        >
          <defs>
            {series.map((s, si) => {
              const c = s.color ?? palette[si % palette.length];
              return (
                <linearGradient key={s.id} id={`area-${uid}-${si}`} x1="0%" y1="0%" x2="0%" y2="100%">
                  <stop offset="0%" stopColor={c} stopOpacity={isGlass ? (isDark ? 0.48 : 0.36) : 0.28} />
                  <stop offset="100%" stopColor={c} stopOpacity={0.02} />
                </linearGradient>
              );
            })}
          </defs>
          {scale.ticks.map((t) => (
            <g key={t}>
              <line x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
              <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">{LGChartMath.formatAxisValue(t)}</text>
            </g>
          ))}
          {[...series].reverse().map((s, revIdx) => {
            const si = series.length - 1 - revIdx;
            const c = s.color ?? palette[si % palette.length];
            const pts = stackedVals[si].map((v, i) => ({ x: xAt(i), y: yAt(v) }));
            const lineD = buildCurve(pts, true);
            const areaD = `${lineD} L${pts[pts.length - 1].x},${baseLine} L${pts[0].x},${baseLine} Z`;
            return (
              <g key={s.id}>
                <path d={areaD} fill={`url(#area-${uid}-${si})`} />
                <path d={lineD} fill="none" stroke={c} strokeWidth={2} />
              </g>
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 3. LGSparkline
export function LGSparkline({
  values,
  color,
  height = 46,
  width = 160,
}: {
  values: readonly number[];
  color?: string;
  height?: number;
  width?: number;
}) {
  const uid = useId().replace(/:/g, '');
  const { colors } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const c = color ?? colors.accent;
  if (values.length === 0) return <svg width={width} height={height} viewBox={`0 0 ${width} ${height}`} />;
  const lo = Math.min(...values);
  const hi = Math.max(...values);
  const pts = values.map((v, i) => ({
    x: (i / Math.max(1, values.length - 1)) * (width - 8) + 4,
    y: height - 6 - ((v - lo) / Math.max(1e-6, hi - lo)) * (height - 12),
  }));
  const d = buildCurve(pts, true);
  const area = `${d} L${pts[pts.length - 1]?.x ?? width},${height} L${pts[0]?.x ?? 0},${height} Z`;
  return (
    <svg width={width} height={height} viewBox={`0 0 ${width} ${height}`} style={{ display: 'block', overflow: 'visible' }}>
      <defs>
        <linearGradient id={`spk-${uid}`} x1="0%" y1="0%" x2="0%" y2="100%">
          <stop offset="0%" stopColor={c} stopOpacity={effectiveChartStyle === 'liquidGlass' ? 0.34 : 0.18} />
          <stop offset="100%" stopColor={c} stopOpacity={0} />
        </linearGradient>
      </defs>
      <path d={area} fill={`url(#spk-${uid})`} />
      <path d={d} fill="none" stroke={c} strokeWidth={2} strokeLinecap="round" />
      {pts.length > 0 && <circle cx={pts[pts.length - 1].x} cy={pts[pts.length - 1].y} r={3} fill={c} />}
    </svg>
  );
}

// 4. LGComposedChart (bars + trend line)
export function LGComposedChart({
  title,
  subtitle,
  labels,
  barValues,
  lineValues,
  barLabel = '流量',
  lineLabel = '转化率',
  height = 200,
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  barValues: readonly number[];
  lineValues: readonly number[];
  barLabel?: string;
  lineLabel?: string;
  height?: number;
}) {
  const palette = useChartPalette();
  const { effectiveChartStyle } = useLGChartStyle();
  const bScale = LGChartMath.niceScale(barValues, 4, true);
  const lScale = LGChartMath.niceScale(lineValues, 4, true);
  const w = 520;
  const pad = { l: 12, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const slot = pw / Math.max(1, labels.length);
  const bw = Math.min(28, slot * 0.56);
  const linePts = lineValues.map((v, i) => ({
    x: pad.l + i * slot + slot / 2,
    y: pad.t + ph - ((v - lScale.min) / Math.max(1e-6, lScale.max - lScale.min)) * ph,
  }));
  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartLegend entries={[{ id: 'b', label: barLabel, color: palette[0] }, { id: 'l', label: lineLabel, color: palette[4] }]} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {barValues.map((v, i) => {
            const x = pad.l + i * slot + (slot - bw) / 2;
            const h = ((v - bScale.min) / Math.max(1e-6, bScale.max - bScale.min)) * ph;
            return (
              <g key={i}>
                <rect x={x} y={pad.t + ph - h} width={bw} height={Math.max(2, h)} rx={4} fill={palette[0]} fillOpacity={effectiveChartStyle === 'liquidGlass' ? 0.62 : 0.78} />
                <text x={pad.l + i * slot + slot / 2} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">{labels[i]}</text>
              </g>
            );
          })}
          <path d={buildCurve(linePts, true)} fill="none" stroke={palette[4]} strokeWidth={2.4} strokeLinecap="round" />
          {linePts.map((p, i) => <circle key={i} cx={p.x} cy={p.y} r={3.2} fill={palette[4]} />)}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}
