import { useId, useState } from 'react';
import { LGChartMath } from '../core/math.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';
import { LGChartHeader, LGChartLegend, LGChartPlotWell, useChartPalette } from './foundations.tsx';

// 5. LGBarChart
export function LGBarChart({
  title,
  subtitle,
  labels,
  series,
  height = 200,
  unit = '',
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: ReadonlyArray<{ id: string; name: string; values: number[]; color?: string }>;
  height?: number;
  unit?: string;
}) {
  const uid = useId().replace(/:/g, '');
  const palette = useChartPalette();
  const { isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const scale = LGChartMath.niceScale(series.flatMap((s) => s.values), 4, true);
  const w = 520;
  const pad = { l: 12, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const slot = pw / Math.max(1, labels.length);
  const barW = Math.min(24, (slot * 0.68) / Math.max(1, series.length));
  const isGlass = effectiveChartStyle === 'liquidGlass';
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  return (
    <div>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={hoverIdx !== null && series[0] ? `${LGChartMath.formatAxisValue(series[0].values[hoverIdx])} ${unit}`.trim() : undefined}
        metricCaption={hoverIdx !== null ? labels[hoverIdx] : undefined}
      />
      <LGChartLegend entries={series.map((s, i) => ({ id: s.id, label: s.name, color: s.color ?? palette[i % palette.length] }))} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }} onPointerLeave={() => setHoverIdx(null)}>
          <defs>
            {series.map((s, si) => {
              const c = s.color ?? palette[si % palette.length];
              return (
                <linearGradient key={s.id} id={`bar-${uid}-${si}`} x1="0%" y1="0%" x2="0%" y2="100%">
                  <stop offset="0%" stopColor={c} stopOpacity={isGlass ? 0.9 : 0.85} />
                  <stop offset="100%" stopColor={c} stopOpacity={isGlass ? 0.42 : 0.85} />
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
          {labels.map((label, li) => {
            const totalW = barW * series.length + (series.length - 1) * 4;
            const startX = pad.l + li * slot + (slot - totalW) / 2;
            return (
              <g key={label + li} onPointerEnter={() => setHoverIdx(li)}>
                {series.map((s, si) => {
                  const v = s.values[li] ?? 0;
                  const y0 = yAt(Math.max(scale.min, Math.min(scale.max, 0)));
                  const yVal = yAt(v);
                  const top = Math.min(y0, yVal);
                  const bh = Math.max(2, Math.abs(yVal - y0));
                  const x = startX + si * (barW + 4);
                  return (
                    <rect
                      key={s.id}
                      x={x}
                      y={top}
                      width={barW}
                      height={bh}
                      rx={5}
                      fill={`url(#bar-${uid}-${si})`}
                      stroke={isGlass ? (isDark ? 'rgba(255,255,255,0.28)' : 'rgba(255,255,255,0.72)') : 'none'}
                      strokeWidth={hoverIdx === li ? 1.4 : 0.7}
                      opacity={hoverIdx === null || hoverIdx === li ? 1 : 0.55}
                    />
                  );
                })}
                <text x={pad.l + li * slot + slot / 2} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">{label}</text>
              </g>
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 6. LGDonutChart
export function LGDonutChart({
  title,
  subtitle,
  slices,
  size = 176,
  innerRatio = 0.62,
}: {
  title?: string;
  subtitle?: string;
  slices: ReadonlyArray<{ id: string; label: string; value: number; color?: string }>;
  size?: number;
  innerRatio?: number;
}) {
  const palette = useChartPalette();
  const { effectiveChartStyle } = useLGChartStyle();
  const { isDark } = useLGTheme();
  const [activeID, setActiveID] = useState<string | null>(null);
  const total = Math.max(1e-6, slices.reduce((s, it) => s + Math.max(0, it.value), 0));
  const outerR = size * 0.44;
  const innerR = outerR * innerRatio;
  const cx = size / 2;
  const cy = size / 2;
  let angle = -Math.PI / 2;
  const isGlass = effectiveChartStyle === 'liquidGlass';
  const focused = slices.find((s) => s.id === activeID);

  const nonZeroSlices = slices.filter((s) => s.value > 0);
  const isSingleFull = nonZeroSlices.length === 1;
  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <div style={{ display: 'flex', alignItems: 'center', gap: 18, flexWrap: 'wrap' }}>
        <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
          {isSingleFull ? (
            (() => {
              const s = nonZeroSlices[0];
              const idx = slices.findIndex((x) => x.id === s.id);
              const c = s.color ?? palette[Math.max(0, idx) % palette.length];
              const midR = (outerR + innerR) / 2;
              return (
                <circle
                  cx={cx}
                  cy={cy}
                  r={midR}
                  fill="none"
                  stroke={c}
                  strokeWidth={outerR - innerR}
                  strokeOpacity={isGlass ? 0.85 : 0.92}
                  style={{ cursor: 'pointer' }}
                  onPointerEnter={() => setActiveID(s.id)}
                  onPointerLeave={() => setActiveID(null)}
                />
              );
            })()
          ) : slices.map((s, i) => {
            const frac = Math.max(0, s.value) / total;
            const span = frac * Math.PI * 2;
            const a0 = angle + 0.025;
            const a1 = angle + span - 0.025;
            angle += span;
            if (a1 <= a0) return null;
            const rOut = activeID === s.id ? outerR + 4 : outerR;
            const x0 = cx + rOut * Math.cos(a0);
            const y0 = cy + rOut * Math.sin(a0);
            const x1 = cx + rOut * Math.cos(a1);
            const y1 = cy + rOut * Math.sin(a1);
            const x2 = cx + innerR * Math.cos(a1);
            const y2 = cy + innerR * Math.sin(a1);
            const x3 = cx + innerR * Math.cos(a0);
            const y3 = cy + innerR * Math.sin(a0);
            const large = a1 - a0 > Math.PI ? 1 : 0;
            const d = `M${x0},${y0} A${rOut},${rOut} 0 ${large} 1 ${x1},${y1} L${x2},${y2} A${innerR},${innerR} 0 ${large} 0 ${x3},${y3} Z`;
            const c = s.color ?? palette[i % palette.length];
            return (
              <path
                key={s.id}
                d={d}
                fill={c}
                fillOpacity={activeID === null || activeID === s.id ? (isGlass ? 0.82 : 0.92) : 0.36}
                stroke={isGlass ? (isDark ? 'rgba(255,255,255,0.28)' : 'rgba(255,255,255,0.78)') : 'var(--lg-window-base)'}
                strokeWidth={isGlass ? 0.8 : 1.4}
                style={{ cursor: 'pointer', transition: 'all 180ms var(--lg-spring-ease)' }}
                onPointerEnter={() => setActiveID(s.id)}
                onPointerLeave={() => setActiveID(null)}
              />
            );
          })}
          <text x={cx} y={cy - 2} textAnchor="middle" fill="var(--lg-fg)" fontSize={20} fontWeight={700} className="lg-tabular">
            {focused ? `${Math.round((focused.value / total) * 100)}%` : LGChartMath.formatAxisValue(total)}
          </text>
          <text x={cx} y={cy + 16} textAnchor="middle" fill="var(--lg-fg-muted)" fontSize={11}>
            {focused ? focused.label : '总计'}
          </text>
        </svg>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
          {slices.map((s, i) => (
            <div
              key={s.id}
              onPointerEnter={() => setActiveID(s.id)}
              onPointerLeave={() => setActiveID(null)}
              className="lg-row"
              style={{ gap: 8, fontSize: 12, cursor: 'pointer' }}
            >
              <span style={{ width: 9, height: 9, borderRadius: 3, background: s.color ?? palette[i % palette.length] }} />
              <span style={{ minWidth: 68 }}>{s.label}</span>
              <span className="lg-tabular lg-muted">{Math.round((s.value / total) * 100)}%</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

// 7. LGRangeBarChart
export function LGRangeBarChart({
  title,
  subtitle,
  items,
  height = 176,
}: {
  title?: string;
  subtitle?: string;
  items: ReadonlyArray<{ id: string; label: string; low: number; high: number }>;
  height?: number;
}) {
  const palette = useChartPalette();
  const { effectiveChartStyle } = useLGChartStyle();
  if (items.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const lo = Math.min(...items.map((i) => i.low));
  const hi = Math.max(...items.map((i) => i.high));
  const scale = LGChartMath.niceScale([lo, hi], 4, false);
  const w = 520;
  const padL = 56;
  const padR = 24;
  const pw = w - padL - padR;
  const rowH = (height - 24) / Math.max(1, items.length);
  const xAt = (v: number) => padL + ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * pw;
  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {items.map((it, idx) => {
            const cy = 12 + idx * rowH + rowH / 2;
            const x1 = xAt(it.low);
            const x2 = xAt(it.high);
            return (
              <g key={it.id}>
                <text x={padL - 8} y={cy + 3.5} textAnchor="end" fontSize={11} fill="var(--lg-fg-muted)">{it.label}</text>
                <rect x={x1} y={cy - 7} width={Math.max(4, x2 - x1)} height={14} rx={7} fill={palette[idx % palette.length]} fillOpacity={effectiveChartStyle === 'liquidGlass' ? 0.72 : 0.88} />
                <text x={x2 + 6} y={cy + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">{it.low}–{it.high}</text>
              </g>
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 8. LGWaterfallChart
export function LGWaterfallChart({
  title,
  subtitle,
  items,
  height = 200,
}: {
  title?: string;
  subtitle?: string;
  items: ReadonlyArray<{ label: string; value: number; isTotal?: boolean }>;
  height?: number;
}) {
  const { colors } = useLGTheme();
  const steps = LGChartMath.waterfallSteps(items, true, '净计');
  const scale = LGChartMath.niceScale(steps.flatMap((s) => [s.start, s.end]), 4, true);
  const w = 520;
  const pad = { l: 12, r: 40, t: 16, b: 26 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const slot = pw / Math.max(1, steps.length);
  const bw = Math.min(34, slot * 0.6);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {steps.map((s, i) => {
            const top = yAt(Math.max(s.start, s.end));
            const bot = yAt(Math.min(s.start, s.end));
            const x = pad.l + i * slot + (slot - bw) / 2;
            const c = s.isTotal ? colors.accent : s.isPositive ? colors.success : colors.danger;
            return (
              <g key={s.label + i}>
                <rect x={x} y={top} width={bw} height={Math.max(2, bot - top)} rx={5} fill={c} fillOpacity={0.8} />
                <text x={x + bw / 2} y={top - 4} textAnchor="middle" fontSize={9.5} fill={c} className="lg-tabular">
                  {s.isTotal ? LGChartMath.formatAxisValue(s.end) : LGChartMath.formatSignedValue(s.value)}
                </text>
                <text x={x + bw / 2} y={height - 7} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">{s.label}</text>
              </g>
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}
