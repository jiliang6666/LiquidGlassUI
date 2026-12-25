import React, { useId, useMemo, useRef, useState } from 'react';
import { isActivelyScrolling } from '../core/hooks.ts';
import { LGChartMath } from '../core/math.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';
import {
  LGChartHeader,
  LGChartLegend,
  LGChartPlotWell,
  LGChartTooltip,
  useCachedSvgRect,
  useChartPalette,
} from './foundations.tsx';

// 5. LGBarChart
export const LGBarChart = React.memo(function LGBarChart({
  title,
  subtitle,
  labels,
  series,
  height = 200,
  unit = '',
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: ReadonlyArray<{ id: string; name: string; values: number[]; color?: string }>;
  height?: number;
  unit?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const palette = useChartPalette(tint);
  const { isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 12, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { scale, slot, barW, primaryTotal } = useMemo(() => {
    const sc = LGChartMath.niceScale(series.flatMap((s) => s.values), 4, true);
    const sl = pw / Math.max(1, labels.length);
    const bw = Math.min(24, (sl * 0.68) / Math.max(1, series.length));
    const sum0 = (series[0]?.values ?? []).reduce((a, b) => a + (Number.isFinite(b) ? b : 0), 0);
    return { scale: sc, slot: sl, barW: bw, primaryTotal: sum0 };
  }, [series, labels.length, pw]);

  if (labels.length === 0 || series.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const isGlass = effectiveChartStyle === 'liquidGlass';
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  // Steady baseline metric prevents 28px vertical layout shift on hover
  const activePrimary =
    hoverIdx !== null && series[0]
      ? series[0].values[hoverIdx] ?? 0
      : primaryTotal;
  const headerMetric = `${LGChartMath.formatAxisValue(activePrimary)} ${unit}`.trim();
  const headerCaption =
    hoverIdx !== null
      ? `${labels[hoverIdx]} · ${series[0]?.name ?? ''}`.replace(/ · $/, '')
      : `${series[0]?.name ?? '主系列'} 合计`;

  const tooltipEntries =
    hoverIdx !== null && hoverIdx < labels.length
      ? series.map((s, si) => ({
          id: s.id,
          label: s.name,
          color: s.color ?? palette[si % palette.length],
          value: `${LGChartMath.formatAxisValue(s.values[hoverIdx] ?? 0)} ${unit}`.trim(),
        }))
      : [];

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={headerMetric}
        metricCaption={headerCaption}
        reserveMetricSpace
      />
      <LGChartLegend entries={series.map((s, i) => ({ id: s.id, label: s.name, color: s.color ?? palette[i % palette.length] }))} />
      <LGChartPlotWell>
        <svg
          ref={svgRef}
          viewBox={`0 0 ${w} ${height}`}
          style={{ width: '100%', height, display: 'block' }}
          onPointerEnter={handlePointerEnter}
          onPointerMove={(e) => {
            if (isActivelyScrolling()) return;
            const rect = getRect();
            if (!rect) return;
            const vx = ((e.clientX - rect.left) / Math.max(1, rect.width)) * w;
            const idx = Math.min(labels.length - 1, Math.max(0, Math.floor((vx - pad.l) / Math.max(1, slot))));
            if (lastIdxRef.current !== idx) {
              lastIdxRef.current = idx;
              setHoverIdx(idx);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastIdxRef.current !== null) {
              lastIdxRef.current = null;
              setHoverIdx(null);
            }
          }}
        >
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
            const isHovered = hoverIdx === li;
            return (
              <g key={label + li}>
                {isHovered && (
                  <rect
                    x={pad.l + li * slot + 3}
                    y={pad.t}
                    width={Math.max(4, slot - 6)}
                    height={ph}
                    rx={8}
                    fill="color-mix(in srgb, var(--lg-fg) 5%, transparent)"
                  />
                )}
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
                      strokeWidth={isHovered ? 1.4 : 0.7}
                      opacity={hoverIdx === null || isHovered ? 1 : 0.52}
                    />
                  );
                })}
                <text
                  x={pad.l + li * slot + slot / 2}
                  y={height - 6}
                  textAnchor="middle"
                  fontSize={10}
                  fill={isHovered ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}
                >
                  {label}
                </text>
              </g>
            );
          })}
        </svg>
        <LGChartTooltip
          visible={hoverIdx !== null && hoverIdx < labels.length}
          xPercent={hoverIdx !== null ? ((pad.l + hoverIdx * slot + slot / 2) / w) * 100 : 50}
          title={hoverIdx !== null ? labels[hoverIdx] : undefined}
          entries={tooltipEntries}
        />
      </LGChartPlotWell>
    </div>
  );
});

// 6. LGDonutChart
export const LGDonutChart = React.memo(function LGDonutChart({
  title,
  subtitle,
  slices,
  size = 176,
  innerRatio = 0.62,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  slices: ReadonlyArray<{ id: string; label: string; value: number; color?: string }>;
  size?: number;
  innerRatio?: number;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const palette = useChartPalette(tint);
  const { effectiveChartStyle } = useLGChartStyle();
  const { isDark } = useLGTheme();
  const [activeID, setActiveID] = useState<string | null>(null);

  const outerR = size * 0.44;
  const innerR = outerR * innerRatio;
  const cx = size / 2;
  const cy = size / 2;
  const isGlass = effectiveChartStyle === 'liquidGlass';

  const { total, nonZeroSlices, arcs } = useMemo(() => {
    const sum = Math.max(1e-6, slices.reduce((s, it) => s + Math.max(0, it.value), 0));
    const nz = slices.filter((s) => s.value > 0);
    let angle = -Math.PI / 2;
    const built = slices.map((s, i) => {
      const frac = Math.max(0, s.value) / sum;
      const span = frac * Math.PI * 2;
      const a0 = angle + 0.025;
      const a1 = angle + span - 0.025;
      angle += span;
      const color = s.color ?? palette[i % palette.length];
      return { slice: s, color, a0, a1, valid: a1 > a0 };
    });
    return { total: sum, nonZeroSlices: nz, arcs: built };
  }, [slices, palette]);

  const focused = slices.find((s) => s.id === activeID);
  const isSingleFull = nonZeroSlices.length === 1;
  const setHover = (id: string | null) => {
    if (id !== null && isActivelyScrolling()) return;
    setActiveID((prev) => (prev === id ? prev : id));
  };

  return (
    <div className={className} style={style}>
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
                  onPointerEnter={() => setHover(s.id)}
                  onPointerLeave={() => setHover(null)}
                />
              );
            })()
          ) : (
            arcs.map(({ slice: s, color: c, a0, a1, valid }) => {
              if (!valid) return null;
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
              return (
                <path
                  key={s.id}
                  d={d}
                  fill={c}
                  fillOpacity={activeID === null || activeID === s.id ? (isGlass ? 0.82 : 0.92) : 0.36}
                  stroke={isGlass ? (isDark ? 'rgba(255,255,255,0.28)' : 'rgba(255,255,255,0.78)') : 'var(--lg-window-base)'}
                  strokeWidth={isGlass ? 0.8 : 1.4}
                  style={{ cursor: 'pointer', transition: 'opacity 180ms ease, fill-opacity 180ms ease' }}
                  onPointerEnter={() => setHover(s.id)}
                  onPointerLeave={() => setHover(null)}
                />
              );
            })
          )}
          <text x={cx} y={cy - 2} textAnchor="middle" fill="var(--lg-fg)" fontSize={20} fontWeight={700} className="lg-tabular">
            {focused ? `${Math.round((focused.value / total) * 100)}%` : LGChartMath.formatAxisValue(total)}
          </text>
          <text x={cx} y={cy + 16} textAnchor="middle" fill="var(--lg-fg-muted)" fontSize={11}>
            {focused ? focused.label : '总计'}
          </text>
        </svg>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
          {slices.map((s, i) => {
            const isAct = activeID === s.id;
            return (
              <div
                key={s.id}
                onPointerEnter={() => setHover(s.id)}
                onPointerLeave={() => setHover(null)}
                className="lg-row"
                style={{
                  gap: 8,
                  fontSize: 12,
                  cursor: 'pointer',
                  padding: '2px 6px',
                  borderRadius: 6,
                  background: isAct ? 'color-mix(in srgb, var(--lg-fg) 6%, transparent)' : 'transparent',
                }}
              >
                <span style={{ width: 9, height: 9, borderRadius: 3, background: s.color ?? palette[i % palette.length] }} />
                <span style={{ minWidth: 68, fontWeight: isAct ? 650 : 450 }}>{s.label}</span>
                <span className="lg-tabular lg-muted">{Math.round((s.value / total) * 100)}%</span>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
});

// 7. LGRangeBarChart
export const LGRangeBarChart = React.memo(function LGRangeBarChart({
  title,
  subtitle,
  items,
  height = 176,
  unit = '',
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  items: ReadonlyArray<{ id: string; label: string; low: number; high: number }>;
  height?: number;
  unit?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const palette = useChartPalette(tint);
  const { effectiveChartStyle } = useLGChartStyle();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const padL = 56;
  const padR = 46;
  const pw = w - padL - padR;

  const scale = useMemo(() => {
    if (items.length === 0) return LGChartMath.niceScale([0, 1], 4, false);
    const lo = Math.min(...items.map((i) => i.low));
    const hi = Math.max(...items.map((i) => i.high));
    return LGChartMath.niceScale([lo, hi], 4, false);
  }, [items]);

  if (items.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const rowH = (height - 24) / Math.max(1, items.length);
  const xAt = (v: number) => padL + ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * pw;
  const hovered = hoverIdx !== null ? items[hoverIdx] : null;

  return (
    <div className={className} style={style}>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg
          ref={svgRef}
          viewBox={`0 0 ${w} ${height}`}
          style={{ width: '100%', height, display: 'block' }}
          onPointerEnter={handlePointerEnter}
          onPointerMove={(e) => {
            if (isActivelyScrolling()) return;
            const rect = getRect();
            if (!rect) return;
            const vy = ((e.clientY - rect.top) / Math.max(1, rect.height)) * height;
            const idx = Math.min(items.length - 1, Math.max(0, Math.floor((vy - 12) / Math.max(1, rowH))));
            if (lastIdxRef.current !== idx) {
              lastIdxRef.current = idx;
              setHoverIdx(idx);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastIdxRef.current !== null) {
              lastIdxRef.current = null;
              setHoverIdx(null);
            }
          }}
        >
          {scale.ticks.map((t) => (
            <line
              key={t}
              x1={xAt(t)}
              y1={10}
              x2={xAt(t)}
              y2={height - 10}
              stroke="color-mix(in srgb, var(--lg-fg) 7%, transparent)"
              strokeDasharray="3 4"
            />
          ))}
          {items.map((it, idx) => {
            const cy = 12 + idx * rowH + rowH / 2;
            const x1 = xAt(it.low);
            const x2 = xAt(it.high);
            const isHovered = hoverIdx === idx;
            const color = palette[idx % palette.length];
            return (
              <g key={it.id} opacity={hoverIdx === null || isHovered ? 1 : 0.55}>
                {isHovered && (
                  <rect
                    x={padL - 4}
                    y={12 + idx * rowH + 2}
                    width={pw + padR}
                    height={Math.max(18, rowH - 4)}
                    rx={7}
                    fill="color-mix(in srgb, var(--lg-fg) 5%, transparent)"
                  />
                )}
                <text x={padL - 8} y={cy + 3.5} textAnchor="end" fontSize={11} fill={isHovered ? 'var(--lg-fg)' : 'var(--lg-fg-muted)'}>
                  {it.label}
                </text>
                <rect
                  x={x1}
                  y={cy - 7}
                  width={Math.max(4, x2 - x1)}
                  height={14}
                  rx={7}
                  fill={color}
                  fillOpacity={effectiveChartStyle === 'liquidGlass' ? (isHovered ? 0.92 : 0.72) : 0.88}
                />
                <text x={x2 + 6} y={cy + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">
                  {it.low}–{it.high}
                </text>
              </g>
            );
          })}
        </svg>
        <LGChartTooltip
          visible={hovered !== null}
          xPercent={hovered ? (((xAt(hovered.low) + xAt(hovered.high)) / 2) / w) * 100 : 50}
          yPercent={hoverIdx !== null ? Math.max(4, ((12 + hoverIdx * rowH) / height) * 100) : 8}
          title={hovered?.label}
          entries={
            hovered
              ? [
                  { id: 'lo', label: '下限', color: palette[(hoverIdx ?? 0) % palette.length], value: `${hovered.low}${unit ? ` ${unit}` : ''}` },
                  { id: 'hi', label: '上限', color: palette[(hoverIdx ?? 0) % palette.length], value: `${hovered.high}${unit ? ` ${unit}` : ''}` },
                  { id: 'span', label: '跨度', value: `${LGChartMath.formatAxisValue(hovered.high - hovered.low)}${unit ? ` ${unit}` : ''}` },
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});

// 8. LGWaterfallChart
export const LGWaterfallChart = React.memo(function LGWaterfallChart({
  title,
  subtitle,
  items,
  height = 200,
  unit = '',
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  items: ReadonlyArray<{ label: string; value: number; isTotal?: boolean }>;
  height?: number;
  unit?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const palette = useChartPalette(tint);
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 12, r: 40, t: 16, b: 26 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { steps, scale, slot, bw } = useMemo(() => {
    const st = LGChartMath.waterfallSteps(items, true, '净计');
    const sc = LGChartMath.niceScale(st.flatMap((s) => [s.start, s.end]), 4, true);
    const sl = pw / Math.max(1, st.length);
    const barW = Math.min(34, sl * 0.6);
    return { steps: st, scale: sc, slot: sl, bw: barW };
  }, [items, pw]);

  if (steps.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;
  const totalAccent = palette[0] ?? colors.accent;
  const hovered = hoverIdx !== null ? steps[hoverIdx] : null;

  return (
    <div className={className} style={style}>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg
          ref={svgRef}
          viewBox={`0 0 ${w} ${height}`}
          style={{ width: '100%', height, display: 'block' }}
          onPointerEnter={handlePointerEnter}
          onPointerMove={(e) => {
            if (isActivelyScrolling()) return;
            const rect = getRect();
            if (!rect) return;
            const vx = ((e.clientX - rect.left) / Math.max(1, rect.width)) * w;
            const idx = Math.min(steps.length - 1, Math.max(0, Math.floor((vx - pad.l) / Math.max(1, slot))));
            if (lastIdxRef.current !== idx) {
              lastIdxRef.current = idx;
              setHoverIdx(idx);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastIdxRef.current !== null) {
              lastIdxRef.current = null;
              setHoverIdx(null);
            }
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
          {steps.map((s, i) => {
            const top = yAt(Math.max(s.start, s.end));
            const bot = yAt(Math.min(s.start, s.end));
            const x = pad.l + i * slot + (slot - bw) / 2;
            const c = s.isTotal ? totalAccent : s.isPositive ? colors.success : colors.danger;
            const isHovered = hoverIdx === i;
            const next = steps[i + 1];
            return (
              <g key={s.label + i} opacity={hoverIdx === null || isHovered ? 1 : 0.52}>
                {next && (
                  <line
                    x1={x + bw}
                    y1={yAt(s.end)}
                    x2={pad.l + (i + 1) * slot + (slot - bw) / 2}
                    y2={yAt(s.end)}
                    stroke="color-mix(in srgb, var(--lg-fg) 20%, transparent)"
                    strokeDasharray="2 3"
                  />
                )}
                <rect x={x} y={top} width={bw} height={Math.max(2, bot - top)} rx={5} fill={c} fillOpacity={isHovered ? 0.94 : 0.8} />
                <text x={x + bw / 2} y={top - 4} textAnchor="middle" fontSize={9.5} fill={c} className="lg-tabular">
                  {s.isTotal ? LGChartMath.formatAxisValue(s.end) : LGChartMath.formatSignedValue(s.value)}
                </text>
                <text x={x + bw / 2} y={height - 7} textAnchor="middle" fontSize={10} fill={isHovered ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}>
                  {s.label}
                </text>
              </g>
            );
          })}
        </svg>
        <LGChartTooltip
          visible={hovered !== null}
          xPercent={hoverIdx !== null ? ((pad.l + hoverIdx * slot + slot / 2) / w) * 100 : 50}
          title={hovered?.label}
          entries={
            hovered
              ? [
                  {
                    id: 'delta',
                    label: hovered.isTotal ? '总计' : '变动',
                    color: hovered.isTotal ? totalAccent : hovered.isPositive ? colors.success : colors.danger,
                    value: `${hovered.isTotal ? LGChartMath.formatAxisValue(hovered.end) : LGChartMath.formatSignedValue(hovered.value)}${unit ? ` ${unit}` : ''}`,
                  },
                  {
                    id: 'cum',
                    label: '累计值',
                    value: `${LGChartMath.formatAxisValue(hovered.end)}${unit ? ` ${unit}` : ''}`,
                  },
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});
