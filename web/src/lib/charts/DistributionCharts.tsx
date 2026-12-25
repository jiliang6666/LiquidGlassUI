import React, { useMemo, useRef, useState } from 'react';
import { isActivelyScrolling } from '../core/hooks.ts';
import { LGChartMath } from '../core/math.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';
import {
  LGChartHeader,
  LGChartPlotWell,
  LGChartTooltip,
  useCachedSvgRect,
  useChartPalette,
} from './foundations.tsx';

// 9. LGScatterChart
export const LGScatterChart = React.memo(function LGScatterChart({
  title,
  subtitle,
  points,
  height = 196,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  points: ReadonlyArray<{ x: number; y: number; r?: number; group?: number }>;
  height?: number;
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
  const pad = { l: 24, r: 34, t: 12, b: 22 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { xS, yS, fit, projected } = useMemo(() => {
    if (points.length === 0) {
      return {
        xS: LGChartMath.niceScale([0, 1], 4, false),
        yS: LGChartMath.niceScale([0, 1], 4, false),
        fit: null,
        projected: [] as Array<{ cx: number; cy: number; r: number; color: string; raw: (typeof points)[number] }>,
      };
    }
    const xs = LGChartMath.niceScale(points.map((p) => p.x), 4, false);
    const ys = LGChartMath.niceScale(points.map((p) => p.y), 4, false);
    const reg = LGChartMath.linearRegression(points);
    const xFn = (x: number) => pad.l + ((x - xs.min) / Math.max(1e-6, xs.max - xs.min)) * pw;
    const yFn = (y: number) => pad.t + ph - ((y - ys.min) / Math.max(1e-6, ys.max - ys.min)) * ph;
    const proj = points.map((p) => ({
      cx: xFn(p.x),
      cy: yFn(p.y),
      r: p.r ?? 6,
      color: palette[(p.group ?? 0) % palette.length],
      raw: p,
    }));
    return { xS: xs, yS: ys, fit: reg, projected: proj };
  }, [points, palette, pw, ph, pad.l, pad.t]);

  if (points.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const xAt = (x: number) => pad.l + ((x - xS.min) / Math.max(1e-6, xS.max - xS.min)) * pw;
  const yAt = (y: number) => pad.t + ph - ((y - yS.min) / Math.max(1e-6, yS.max - yS.min)) * ph;
  const isGlass = effectiveChartStyle === 'liquidGlass';
  const hovered = hoverIdx !== null ? projected[hoverIdx] : null;

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={fit ? `R² = ${fit.rSquared.toFixed(2)}` : undefined}
        metricCaption={fit ? '线性拟合度' : undefined}
        reserveMetricSpace={Boolean(fit)}
      />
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
            const vy = ((e.clientY - rect.top) / Math.max(1, rect.height)) * height;
            let bestIdx: number | null = null;
            let bestDist = 32;
            for (let i = 0; i < projected.length; i++) {
              const dist = Math.hypot(projected[i].cx - vx, projected[i].cy - vy);
              if (dist < bestDist) {
                bestDist = dist;
                bestIdx = i;
              }
            }
            if (lastIdxRef.current !== bestIdx) {
              lastIdxRef.current = bestIdx;
              setHoverIdx(bestIdx);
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
          {yS.ticks.map((t) => (
            <g key={t}>
              <line x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
              <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">
                {LGChartMath.formatAxisValue(t)}
              </text>
            </g>
          ))}
          {fit && (
            <line
              x1={xAt(xS.min)}
              y1={yAt(fit.slope * xS.min + fit.intercept)}
              x2={xAt(xS.max)}
              y2={yAt(fit.slope * xS.max + fit.intercept)}
              stroke={palette[0]}
              strokeOpacity={0.5}
              strokeDasharray="5 4"
            />
          )}
          {projected.map((p, i) => {
            const isHovered = hoverIdx === i;
            return (
              <g key={i}>
                {isHovered && <circle cx={p.cx} cy={p.cy} r={p.r + 5} fill={p.color} fillOpacity={0.2} />}
                <circle
                  cx={p.cx}
                  cy={p.cy}
                  r={isHovered ? p.r + 1.5 : p.r}
                  fill={p.color}
                  fillOpacity={hoverIdx === null || isHovered ? (isGlass ? 0.68 : 0.82) : 0.36}
                  stroke={isGlass ? 'rgba(255,255,255,0.85)' : p.color}
                  strokeWidth={isHovered ? 2 : 1.2}
                />
              </g>
            );
          })}
        </svg>
        <LGChartTooltip
          visible={hovered !== null}
          xPercent={hovered ? (hovered.cx / w) * 100 : 50}
          yPercent={hovered ? Math.max(4, (hovered.cy / height) * 100 - 18) : 8}
          title={hovered ? `样本点 #${(hoverIdx ?? 0) + 1}` : undefined}
          entries={
            hovered
              ? [
                  { id: 'x', label: 'X 坐标', color: hovered.color, value: LGChartMath.formatAxisValue(hovered.raw.x) },
                  { id: 'y', label: 'Y 坐标', color: hovered.color, value: LGChartMath.formatAxisValue(hovered.raw.y) },
                  ...(hovered.raw.group !== undefined ? [{ id: 'g', label: '分组', value: `组 ${hovered.raw.group + 1}` }] : []),
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});

// 10. LGHeatMap
export const LGHeatMap = React.memo(function LGHeatMap({
  title,
  subtitle,
  rowLabels,
  colLabels,
  values,
  height = 180,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  rowLabels: readonly string[];
  colLabels: readonly string[];
  values: ReadonlyArray<ReadonlyArray<number>>;
  height?: number;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark } = useLGTheme();
  const palette = useChartPalette(tint);
  const { effectiveChartStyle } = useLGChartStyle();
  const [hoverCell, setHoverCell] = useState<{ r: number; c: number } | null>(null);
  const lastCellRef = useRef<{ r: number; c: number } | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const maxV = useMemo(() => Math.max(1e-6, ...values.flat()), [values]);

  if (values.length === 0 || rowLabels.length === 0 || colLabels.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const w = 520;
  const padL = 42;
  const padB = 22;
  const cellW = (w - padL - 8) / Math.max(1, colLabels.length);
  const cellH = (height - padB - 8) / Math.max(1, rowLabels.length);
  const isGlass = effectiveChartStyle === 'liquidGlass';
  const cellColor = palette[0] ?? colors.accent;

  const activeValue = hoverCell ? (values[hoverCell.r]?.[hoverCell.c] ?? 0) : null;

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
            const vy = ((e.clientY - rect.top) / Math.max(1, rect.height)) * height;
            const ci = Math.floor((vx - padL) / Math.max(1, cellW));
            const ri = Math.floor(vy / Math.max(1, cellH));
            const next =
              ri >= 0 && ri < rowLabels.length && ci >= 0 && ci < colLabels.length
                ? { r: ri, c: ci }
                : null;
            if (lastCellRef.current?.r !== next?.r || lastCellRef.current?.c !== next?.c) {
              lastCellRef.current = next;
              setHoverCell(next);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastCellRef.current !== null) {
              lastCellRef.current = null;
              setHoverCell(null);
            }
          }}
        >
          {rowLabels.map((rl, ri) => (
            <g key={rl}>
              <text
                x={padL - 8}
                y={ri * cellH + cellH / 2 + 4}
                textAnchor="end"
                fontSize={10}
                fill={hoverCell?.r === ri ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}
              >
                {rl}
              </text>
              {colLabels.map((cl, ci) => {
                const v = values[ri]?.[ci] ?? 0;
                const t = Math.min(1, Math.max(0, v / maxV));
                const isAct = hoverCell?.r === ri && hoverCell?.c === ci;
                return (
                  <rect
                    key={cl + ci}
                    x={padL + ci * cellW + 2}
                    y={ri * cellH + 2}
                    width={Math.max(4, cellW - 4)}
                    height={Math.max(4, cellH - 4)}
                    rx={5}
                    fill={cellColor}
                    fillOpacity={0.1 + t * 0.84}
                    stroke={
                      isAct
                        ? isDark
                          ? 'rgba(255,255,255,0.88)'
                          : 'rgba(18,24,34,0.65)'
                        : isGlass
                          ? isDark
                            ? 'rgba(255,255,255,0.16)'
                            : 'rgba(255,255,255,0.45)'
                          : 'none'
                    }
                    strokeWidth={isAct ? 1.8 : 0.6}
                  />
                );
              })}
            </g>
          ))}
          {colLabels.map((cl, ci) => (
            <text
              key={cl}
              x={padL + ci * cellW + cellW / 2}
              y={height - 4}
              textAnchor="middle"
              fontSize={10}
              fill={hoverCell?.c === ci ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}
            >
              {cl}
            </text>
          ))}
        </svg>
        <LGChartTooltip
          visible={hoverCell !== null}
          xPercent={hoverCell ? ((padL + hoverCell.c * cellW + cellW / 2) / w) * 100 : 50}
          yPercent={hoverCell ? Math.max(4, ((hoverCell.r * cellH) / height) * 100) : 8}
          title={hoverCell ? `${rowLabels[hoverCell.r]} · ${colLabels[hoverCell.c]}` : undefined}
          entries={
            hoverCell && activeValue !== null
              ? [
                  { id: 'val', label: '热度值', color: cellColor, value: LGChartMath.formatAxisValue(activeValue) },
                  { id: 'pct', label: '相对峰值', value: `${Math.round((activeValue / maxV) * 100)}%` },
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});

// 11. LGHistogram (with KDE overlay)
export const LGHistogram = React.memo(function LGHistogram({
  title,
  subtitle,
  values,
  binCount = 8,
  height = 190,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  values: readonly number[];
  binCount?: number;
  height?: number;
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
  const pad = { l: 12, r: 16, t: 12, b: 22 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { bins, maxC, bw, kdePath } = useMemo(() => {
    if (values.length === 0) return { bins: [] as ReturnType<typeof LGChartMath.histogramBins>, maxC: 1, bw: 1, kdePath: '' };
    const b = LGChartMath.histogramBins(values, binCount);
    const k = LGChartMath.kdeBins(values, 28);
    const mc = Math.max(1, ...b.map((item) => item.count));
    const md = Math.max(1e-6, ...k.map((item) => item.density));
    const lo = b[0]?.lower ?? 0;
    const hi = b[b.length - 1]?.upper ?? 1;
    const barW = pw / Math.max(1, b.length);
    const pts = k.map((item) => ({
      x: pad.l + ((item.x - lo) / Math.max(1e-6, hi - lo)) * pw,
      y: pad.t + ph - (item.density / md) * ph * 0.88,
    }));
    return { bins: b, maxC: mc, bw: barW, kdePath: LGChartMath.pathFromPoints(pts) };
  }, [values, binCount, pw, ph, pad.l, pad.t]);

  if (values.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const kdeColor = palette[4] ?? palette[1] ?? palette[0];
  const hovered = hoverIdx !== null ? bins[hoverIdx] : null;

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={hovered ? `${hovered.count} 样本` : `${values.length} 样本`}
        metricCaption={hovered ? `区间 ${LGChartMath.formatAxisValue(hovered.lower)}–${LGChartMath.formatAxisValue(hovered.upper)}` : '含核密度曲线 (KDE)'}
        reserveMetricSpace
      />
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
            const idx = Math.min(bins.length - 1, Math.max(0, Math.floor((vx - pad.l) / Math.max(1, bw))));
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
          {bins.map((b, i) => {
            const h = (b.count / maxC) * ph;
            const isHovered = hoverIdx === i;
            return (
              <rect
                key={i}
                x={pad.l + i * bw + 2}
                y={pad.t + ph - h}
                width={Math.max(4, bw - 4)}
                height={Math.max(2, h)}
                rx={4}
                fill={palette[0]}
                fillOpacity={hoverIdx === null || isHovered ? (effectiveChartStyle === 'liquidGlass' ? (isHovered ? 0.85 : 0.56) : 0.78) : 0.34}
              />
            );
          })}
          <path d={kdePath} fill="none" stroke={kdeColor} strokeWidth={2.2} strokeLinecap="round" />
        </svg>
        <LGChartTooltip
          visible={hovered !== null}
          xPercent={hoverIdx !== null ? ((pad.l + hoverIdx * bw + bw / 2) / w) * 100 : 50}
          title={hovered ? `${LGChartMath.formatAxisValue(hovered.lower)} – ${LGChartMath.formatAxisValue(hovered.upper)}` : undefined}
          entries={
            hovered
              ? [
                  { id: 'cnt', label: '频数', color: palette[0], value: `${hovered.count}` },
                  { id: 'pct', label: '占比', color: kdeColor, value: `${Math.round((hovered.count / Math.max(1, values.length)) * 100)}%` },
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});

// 12. LGBoxPlot
export const LGBoxPlot = React.memo(function LGBoxPlot({
  title,
  subtitle,
  categories,
  height = 196,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  categories: ReadonlyArray<{ label: string; values: number[] }>;
  height?: number;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const palette = useChartPalette(tint);
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 16, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { stats, scale, slot, boxW } = useMemo(() => {
    const computed = categories
      .map((c) => ({ label: c.label, st: LGChartMath.boxPlotStats(c.values) }))
      .filter((x): x is { label: string; st: NonNullable<ReturnType<typeof LGChartMath.boxPlotStats>> } => x.st !== null);
    const all = computed.flatMap((x) => [x.st.min, x.st.max]);
    const sc = LGChartMath.niceScale(all.length > 0 ? all : [0, 1], 4, false);
    const sl = pw / Math.max(1, computed.length);
    return { stats: computed, scale: sc, slot: sl, boxW: Math.min(34, sl * 0.45) };
  }, [categories, pw]);

  if (categories.length === 0 || stats.length === 0) {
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
  const hovered = hoverIdx !== null ? stats[hoverIdx] : null;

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
            const idx = Math.min(stats.length - 1, Math.max(0, Math.floor((vx - pad.l) / Math.max(1, slot))));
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
              <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">{LGChartMath.formatAxisValue(t)}</text>
            </g>
          ))}
          {stats.map(({ label, st }, i) => {
            const cx = pad.l + i * slot + slot / 2;
            const c = palette[i % palette.length];
            const isHovered = hoverIdx === i;
            return (
              <g key={label} opacity={hoverIdx === null || isHovered ? 1 : 0.48}>
                {isHovered && (
                  <rect
                    x={pad.l + i * slot + 4}
                    y={pad.t}
                    width={Math.max(8, slot - 8)}
                    height={ph}
                    rx={8}
                    fill="color-mix(in srgb, var(--lg-fg) 5%, transparent)"
                  />
                )}
                <line x1={cx} y1={yAt(st.lowerWhisker)} x2={cx} y2={yAt(st.upperWhisker)} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW * 0.3} y1={yAt(st.upperWhisker)} x2={cx + boxW * 0.3} y2={yAt(st.upperWhisker)} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW * 0.3} y1={yAt(st.lowerWhisker)} x2={cx + boxW * 0.3} y2={yAt(st.lowerWhisker)} stroke={c} strokeWidth={1.6} />
                <rect x={cx - boxW / 2} y={yAt(st.q3)} width={boxW} height={Math.max(3, yAt(st.q1) - yAt(st.q3))} rx={5} fill={c} fillOpacity={isHovered ? 0.5 : 0.34} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW / 2} y1={yAt(st.median)} x2={cx + boxW / 2} y2={yAt(st.median)} stroke={c} strokeWidth={2.5} />
                {st.outliers.map((o, oi) => <circle key={oi} cx={cx} cy={yAt(o)} r={3} fill={c} fillOpacity={0.85} />)}
                <text x={cx} y={height - 6} textAnchor="middle" fontSize={10} fill={isHovered ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}>
                  {label}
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
                  { id: 'q3', label: 'Q3 / 上须', color: palette[(hoverIdx ?? 0) % palette.length], value: `${LGChartMath.formatAxisValue(hovered.st.q3)} / ${LGChartMath.formatAxisValue(hovered.st.upperWhisker)}` },
                  { id: 'med', label: '中位数', color: palette[(hoverIdx ?? 0) % palette.length], value: LGChartMath.formatAxisValue(hovered.st.median) },
                  { id: 'q1', label: 'Q1 / 下须', color: palette[(hoverIdx ?? 0) % palette.length], value: `${LGChartMath.formatAxisValue(hovered.st.q1)} / ${LGChartMath.formatAxisValue(hovered.st.lowerWhisker)}` },
                  ...(hovered.st.outliers.length > 0 ? [{ id: 'out', label: '异常点', value: `${hovered.st.outliers.length} 个` }] : []),
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});
