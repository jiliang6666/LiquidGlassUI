import React, { useId, useMemo, useRef, useState } from 'react';
import { isActivelyScrolling } from '../core/hooks.ts';
import { LGChartMath, type LGPoint } from '../core/math.ts';
import { useLGChartStyle, useLGOverrides, useLGTheme } from '../core/theme.tsx';
import {
  LGChartDataTable,
  LGChartHeader,
  LGChartLegend,
  LGChartPlotWell,
  LGChartTooltip,
  useCachedSvgRect,
  useChartPalette,
  useLGChartSync,
} from './foundations.tsx';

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
export const LGLineChart = React.memo(function LGLineChart({
  title,
  subtitle,
  labels,
  series,
  height = 190,
  unit = '',
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: readonly LGSeries[];
  height?: number;
  unit?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId();
  const palette = useChartPalette(tint);
  const { isDark, colors } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const sync = useLGChartSync();
  const [localIdx, setLocalIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const [showTable, setShowTable] = useState(false);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 10, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { scale, renderedSeries } = useMemo(() => {
    const allVals = series.flatMap((s) => s.values);
    const sc = LGChartMath.niceScale(allVals, 4, true);
    const span = Math.max(1e-6, sc.max - sc.min);
    const xFn = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
    const yFn = (v: number) => pad.t + ph - ((v - sc.min) / span) * ph;
    const built = series.map((s, si) => {
      const c = s.color ?? palette[si % palette.length];
      const pts = s.values.map((v, i) => ({ x: xFn(i), y: yFn(v) }));
      return { series: s, color: c, pts, path: buildCurve(pts, true) };
    });
    return { scale: sc, renderedSeries: built };
  }, [series, labels.length, palette, pw, ph, pad.l, pad.t]);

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

  const activeIdx = localIdx ?? sync?.activeIndex ?? null;
  const clampedActive = activeIdx !== null && activeIdx >= 0 && activeIdx < labels.length ? activeIdx : null;
  const xAt = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  const isGlass = effectiveChartStyle === 'liquidGlass';
  const showSymbols = !isGlass && labels.length <= 16;
  const readoutIdx = clampedActive !== null ? clampedActive : labels.length - 1;
  const primary = series[0];
  const metricText =
    primary && readoutIdx >= 0 && readoutIdx < primary.values.length
      ? `${LGChartMath.formatAxisValue(primary.values[readoutIdx])} ${unit}`.trim()
      : undefined;

  const tooltipEntries =
    localIdx !== null && localIdx < labels.length
      ? renderedSeries.map((r) => ({
          id: r.series.id,
          label: r.series.name,
          color: r.color,
          value:
            r.series.values[localIdx] !== undefined
              ? `${LGChartMath.formatAxisValue(r.series.values[localIdx])} ${unit}`.trim()
              : '—',
        }))
      : [];

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={metricText}
        metricCaption={primary && readoutIdx >= 0 ? `${labels[readoutIdx]} · ${primary.name}` : undefined}
        reserveMetricSpace
        showTable={showTable}
        onToggleTable={() => setShowTable((t) => !t)}
      />
      <LGChartLegend entries={renderedSeries.map((r) => ({ id: r.series.id, label: r.series.name, color: r.color }))} />
      <LGChartPlotWell>
        {showTable ? (
          <LGChartDataTable headers={['时间', ...series.map((s) => s.name)]} rows={labels.map((l, i) => [l, ...series.map((s) => s.values[i] ?? '—')])} />
        ) : (
          <>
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
                const idx = Math.round(((vx - pad.l) / Math.max(1, pw)) * Math.max(1, labels.length - 1));
                const clamped = Math.min(labels.length - 1, Math.max(0, idx));
                if (lastIdxRef.current !== clamped) {
                  lastIdxRef.current = clamped;
                  setLocalIdx(clamped);
                  sync?.setActive(clamped, uid);
                }
              }}
              onPointerLeave={() => {
                handlePointerLeave();
                if (lastIdxRef.current !== null) {
                  lastIdxRef.current = null;
                  setLocalIdx(null);
                  sync?.setActive(null, uid);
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
              {labels.map((l, i) =>
                i % Math.max(1, Math.ceil(labels.length / 7)) === 0 ? (
                  <text key={l + i} x={xAt(i)} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">
                    {l}
                  </text>
                ) : null
              )}
              {renderedSeries.map((r, si) => (
                <g key={r.series.id}>
                  {isGlass && <path d={r.path} fill="none" stroke={r.color} strokeOpacity={isDark ? 0.28 : 0.16} strokeWidth={6} strokeLinecap="round" />}
                  <path
                    d={r.path}
                    fill="none"
                    stroke={r.color}
                    strokeWidth={2.2}
                    strokeDasharray={si === 1 ? '6 4' : si === 2 ? '2 4' : undefined}
                    strokeLinecap="round"
                  />
                  {(showSymbols || clampedActive !== null) &&
                    r.pts.map((p, pi) =>
                      showSymbols || pi === clampedActive ? (
                        <circle
                          key={pi}
                          cx={p.x}
                          cy={p.y}
                          r={pi === clampedActive ? 4.5 : 2.8}
                          fill={isDark ? '#121822' : '#FFFFFF'}
                          stroke={r.color}
                          strokeWidth={pi === clampedActive ? 2.4 : 1.6}
                        />
                      ) : null
                    )}
                </g>
              ))}
              {clampedActive !== null && (
                <line
                  x1={xAt(clampedActive)}
                  y1={pad.t}
                  x2={xAt(clampedActive)}
                  y2={pad.t + ph}
                  stroke={palette[0] ?? colors.accent}
                  strokeOpacity={isGlass ? 0.5 : 0.6}
                  strokeWidth={isGlass ? 1.5 : 1}
                  strokeDasharray={isGlass ? undefined : '3 3'}
                />
              )}
            </svg>
            <LGChartTooltip
              visible={localIdx !== null && localIdx < labels.length}
              xPercent={localIdx !== null ? (xAt(localIdx) / w) * 100 : 50}
              title={localIdx !== null ? labels[localIdx] : undefined}
              entries={tooltipEntries}
            />
          </>
        )}
      </LGChartPlotWell>
    </div>
  );
});

// 2. LGAreaChart
export const LGAreaChart = React.memo(function LGAreaChart({
  title,
  subtitle,
  labels,
  series,
  height = 190,
  stacked = false,
  unit = '',
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  series: readonly LGSeries[];
  height?: number;
  stacked?: boolean;
  unit?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const palette = useChartPalette(tint);
  const { isDark, colors } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const sync = useLGChartSync();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 10, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { scale, layers } = useMemo(() => {
    const stackedVals = series.map((s, si) =>
      s.values.map((v, i) => (stacked ? series.slice(0, si + 1).reduce((sum, cur) => sum + (cur.values[i] ?? 0), 0) : v))
    );
    const sc = LGChartMath.niceScale(stackedVals.flat(), 4, true);
    const span = Math.max(1e-6, sc.max - sc.min);
    const xFn = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
    const yFn = (v: number) => pad.t + ph - ((v - sc.min) / span) * ph;
    const baseLine = yFn(sc.min);
    const built = series.map((s, si) => {
      const c = s.color ?? palette[si % palette.length];
      const pts = stackedVals[si].map((v, i) => ({ x: xFn(i), y: yFn(v) }));
      const lineD = buildCurve(pts, true);
      const areaD = pts.length > 0 ? `${lineD} L${pts[pts.length - 1].x},${baseLine} L${pts[0].x},${baseLine} Z` : '';
      return { series: s, index: si, color: c, pts, lineD, areaD };
    });
    return { scale: sc, layers: built };
  }, [series, stacked, labels.length, palette, pw, ph, pad.l, pad.t]);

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

  const activeIdx = hoverIdx ?? sync?.activeIndex ?? null;
  const clampedActive = activeIdx !== null && activeIdx >= 0 && activeIdx < labels.length ? activeIdx : null;
  const xAt = (i: number) => pad.l + (labels.length <= 1 ? pw / 2 : (i / (labels.length - 1)) * pw);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;
  const isGlass = effectiveChartStyle === 'liquidGlass';
  const readoutIdx = clampedActive !== null ? clampedActive : labels.length - 1;

  const tooltipEntries =
    hoverIdx !== null && hoverIdx < labels.length
      ? layers.map((l) => ({
          id: l.series.id,
          label: l.series.name,
          color: l.color,
          value:
            l.series.values[hoverIdx] !== undefined
              ? `${LGChartMath.formatAxisValue(l.series.values[hoverIdx])} ${unit}`.trim()
              : '—',
        }))
      : [];

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={series[0] && readoutIdx < series[0].values.length ? `${LGChartMath.formatAxisValue(series[0].values[readoutIdx])} ${unit}`.trim() : undefined}
        metricCaption={labels[readoutIdx]}
        reserveMetricSpace
      />
      <LGChartLegend entries={layers.map((l) => ({ id: l.series.id, label: l.series.name, color: l.color }))} />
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
            const idx = Math.min(labels.length - 1, Math.max(0, Math.round(((vx - pad.l) / Math.max(1, pw)) * Math.max(1, labels.length - 1))));
            if (lastIdxRef.current !== idx) {
              lastIdxRef.current = idx;
              setHoverIdx(idx);
              sync?.setActive(idx, uid);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastIdxRef.current !== null) {
              lastIdxRef.current = null;
              setHoverIdx(null);
              sync?.setActive(null, uid);
            }
          }}
        >
          <defs>
            {layers.map((l) => (
              <linearGradient key={l.series.id} id={`area-${uid}-${l.index}`} x1="0%" y1="0%" x2="0%" y2="100%">
                <stop offset="0%" stopColor={l.color} stopOpacity={isGlass ? (isDark ? 0.48 : 0.36) : 0.28} />
                <stop offset="100%" stopColor={l.color} stopOpacity={0.02} />
              </linearGradient>
            ))}
          </defs>
          {scale.ticks.map((t) => (
            <g key={t}>
              <line x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
              <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">{LGChartMath.formatAxisValue(t)}</text>
            </g>
          ))}
          {labels.map((l, i) =>
            i % Math.max(1, Math.ceil(labels.length / 7)) === 0 ? (
              <text key={l + i} x={xAt(i)} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">
                {l}
              </text>
            ) : null
          )}
          {[...layers].reverse().map((l) => (
            <g key={l.series.id}>
              <path d={l.areaD} fill={`url(#area-${uid}-${l.index})`} />
              <path d={l.lineD} fill="none" stroke={l.color} strokeWidth={2} strokeLinecap="round" />
            </g>
          ))}
          {clampedActive !== null && (
            <g>
              <line
                x1={xAt(clampedActive)}
                y1={pad.t}
                x2={xAt(clampedActive)}
                y2={pad.t + ph}
                stroke={palette[0] ?? colors.accent}
                strokeOpacity={0.5}
                strokeWidth={1.25}
                strokeDasharray="3 3"
              />
              {layers.map((l) => {
                const pt = l.pts[clampedActive];
                if (!pt) return null;
                return (
                  <circle
                    key={l.series.id}
                    cx={pt.x}
                    cy={pt.y}
                    r={4}
                    fill={isDark ? '#121822' : '#FFFFFF'}
                    stroke={l.color}
                    strokeWidth={2.2}
                  />
                );
              })}
            </g>
          )}
        </svg>
        <LGChartTooltip
          visible={hoverIdx !== null && hoverIdx < labels.length}
          xPercent={hoverIdx !== null ? (xAt(hoverIdx) / w) * 100 : 50}
          title={hoverIdx !== null ? labels[hoverIdx] : undefined}
          entries={tooltipEntries}
        />
      </LGChartPlotWell>
    </div>
  );
});

// 3. LGSparkline
export const LGSparkline = React.memo(function LGSparkline({
  values,
  color,
  tint,
  height = 46,
  width = 160,
  highlightsLast = true,
  className,
  style,
}: {
  values: readonly number[];
  color?: string;
  tint?: string;
  height?: number;
  width?: number | '100%';
  highlightsLast?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const { effectiveChartStyle } = useLGChartStyle();
  const c = color ?? tint ?? overrides.tint ?? colors.accent;
  const isFluid = width === '100%';
  const vbWidth = isFluid ? Math.max(180, Math.round(height * 4.2)) : width;

  const { pts, d, area } = useMemo(() => {
    if (values.length === 0) return { pts: [] as LGPoint[], d: '', area: '' };
    const lo = Math.min(...values);
    const hi = Math.max(...values);
    const isFlat = Math.abs(hi - lo) < 1e-9;
    const padX = isFluid ? 4 : 5;
    const innerW = Math.max(1, vbWidth - padX * 2);
    const computed = values.map((v, i) => ({
      x: values.length === 1 ? vbWidth / 2 : (i / (values.length - 1)) * innerW + padX,
      y: isFlat ? height / 2 : height - 6 - ((v - lo) / (hi - lo)) * Math.max(1, height - 12),
    }));
    const curveD = computed.length === 1 ? `M${padX},${computed[0].y} L${vbWidth - padX},${computed[0].y}` : buildCurve(computed, true);
    const lastPt = computed[computed.length - 1];
    const firstPt = computed[0];
    const areaD = `${curveD} L${lastPt.x},${height} L${firstPt.x},${height} Z`;
    return { pts: computed, d: curveD, area: areaD };
  }, [values, vbWidth, height, isFluid]);

  if (values.length === 0) {
    return (
      <svg
        width={isFluid ? '100%' : width}
        height={height}
        viewBox={`0 0 ${vbWidth} ${height}`}
        className={className}
        style={{ display: 'block', ...style }}
      />
    );
  }

  const lastPt = pts[pts.length - 1];

  if (isFluid) {
    return (
      <div
        className={className}
        style={{ position: 'relative', width: '100%', height, ...style }}
      >
        <svg
          width="100%"
          height={height}
          viewBox={`0 0 ${vbWidth} ${height}`}
          preserveAspectRatio="none"
          style={{ width: '100%', height: '100%', display: 'block', overflow: 'visible' }}
        >
          <defs>
            <linearGradient id={`spk-${uid}`} x1="0%" y1="0%" x2="0%" y2="100%">
              <stop offset="0%" stopColor={c} stopOpacity={effectiveChartStyle === 'liquidGlass' ? 0.34 : 0.18} />
              <stop offset="100%" stopColor={c} stopOpacity={0} />
            </linearGradient>
          </defs>
          <path d={area} fill={`url(#spk-${uid})`} />
          <path d={d} fill="none" stroke={c} strokeWidth={2} strokeLinecap="round" vectorEffect="non-scaling-stroke" />
        </svg>
        {highlightsLast && lastPt && (
          <span
            aria-hidden="true"
            style={{
              position: 'absolute',
              left: `${(lastPt.x / vbWidth) * 100}%`,
              top: `${(lastPt.y / height) * 100}%`,
              width: 7,
              height: 7,
              borderRadius: '50%',
              background: c,
              transform: 'translate(-50%, -50%)',
              boxShadow: `0 0 0 3px color-mix(in srgb, ${c} 26%, transparent), 0 0 10px ${c}`,
              pointerEvents: 'none',
            }}
          />
        )}
      </div>
    );
  }

  return (
    <svg
      width={width}
      height={height}
      viewBox={`0 0 ${vbWidth} ${height}`}
      className={className}
      style={{ display: 'block', overflow: 'visible', ...style }}
    >
      <defs>
        <linearGradient id={`spk-${uid}`} x1="0%" y1="0%" x2="0%" y2="100%">
          <stop offset="0%" stopColor={c} stopOpacity={effectiveChartStyle === 'liquidGlass' ? 0.34 : 0.18} />
          <stop offset="100%" stopColor={c} stopOpacity={0} />
        </linearGradient>
      </defs>
      <path d={area} fill={`url(#spk-${uid})`} />
      <path d={d} fill="none" stroke={c} strokeWidth={2} strokeLinecap="round" />
      {highlightsLast && lastPt && (
        <g>
          <circle cx={lastPt.x} cy={lastPt.y} r={6.5} fill={c} fillOpacity={0.24} />
          <circle cx={lastPt.x} cy={lastPt.y} r={3.2} fill={c} stroke="#FFFFFF" strokeOpacity={0.7} strokeWidth={1} />
        </g>
      )}
    </svg>
  );
});

// 4. LGComposedChart (bars + trend line)
export const LGComposedChart = React.memo(function LGComposedChart({
  title,
  subtitle,
  labels,
  barValues,
  lineValues,
  barLabel = '流量',
  lineLabel = '转化率',
  height = 200,
  tint,
  className,
  style,
}: {
  title?: string;
  subtitle?: string;
  labels: readonly string[];
  barValues: readonly number[];
  lineValues: readonly number[];
  barLabel?: string;
  lineLabel?: string;
  height?: number;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId();
  const palette = useChartPalette(tint);
  const { isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const sync = useLGChartSync();
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);
  const lastIdxRef = useRef<number | null>(null);
  const { svgRef, handlePointerEnter, handlePointerLeave, getRect } = useCachedSvgRect();

  const w = 520;
  const pad = { l: 12, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;

  const { bScale, slot, bw, linePts, linePath } = useMemo(() => {
    const bSc = LGChartMath.niceScale(barValues, 4, true);
    const lSc = LGChartMath.niceScale(lineValues, 4, true);
    const sl = pw / Math.max(1, labels.length);
    const barWidth = Math.min(28, sl * 0.56);
    const pts = lineValues.map((v, i) => ({
      x: pad.l + i * sl + sl / 2,
      y: pad.t + ph - ((v - lSc.min) / Math.max(1e-6, lSc.max - lSc.min)) * ph,
    }));
    return {
      bScale: bSc,
      slot: sl,
      bw: barWidth,
      linePts: pts,
      linePath: buildCurve(pts, true),
    };
  }, [barValues, lineValues, labels.length, pw, ph, pad.l, pad.t]);

  if (labels.length === 0) {
    return (
      <div className={className} style={style}>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell>
          <div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div>
        </LGChartPlotWell>
      </div>
    );
  }

  const activeIdx = hoverIdx ?? sync?.activeIndex ?? null;
  const clampedActive = activeIdx !== null && activeIdx >= 0 && activeIdx < labels.length ? activeIdx : null;
  const readoutIdx = clampedActive ?? labels.length - 1;
  const lineColor = palette[4] ?? palette[1] ?? palette[0];

  return (
    <div className={className} style={style}>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={barValues[readoutIdx] !== undefined ? LGChartMath.formatAxisValue(barValues[readoutIdx]) : undefined}
        metricCaption={
          labels[readoutIdx]
            ? `${labels[readoutIdx]} · ${barLabel}${lineValues[readoutIdx] !== undefined ? ` / ${lineLabel} ${LGChartMath.formatAxisValue(lineValues[readoutIdx])}` : ''}`
            : undefined
        }
        reserveMetricSpace
      />
      <LGChartLegend entries={[{ id: 'b', label: barLabel, color: palette[0] }, { id: 'l', label: lineLabel, color: lineColor }]} />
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
              sync?.setActive(idx, uid);
            }
          }}
          onPointerLeave={() => {
            handlePointerLeave();
            if (lastIdxRef.current !== null) {
              lastIdxRef.current = null;
              setHoverIdx(null);
              sync?.setActive(null, uid);
            }
          }}
        >
          {bScale.ticks.map((t) => {
            const y = pad.t + ph - ((t - bScale.min) / Math.max(1e-6, bScale.max - bScale.min)) * ph;
            return (
              <g key={t}>
                <line x1={pad.l} y1={y} x2={pad.l + pw} y2={y} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
                <text x={pad.l + pw + 6} y={y + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">
                  {LGChartMath.formatAxisValue(t)}
                </text>
              </g>
            );
          })}
          {barValues.map((v, i) => {
            const x = pad.l + i * slot + (slot - bw) / 2;
            const h = ((v - bScale.min) / Math.max(1e-6, bScale.max - bScale.min)) * ph;
            const isActive = clampedActive === i;
            return (
              <g key={i}>
                {isActive && (
                  <rect
                    x={pad.l + i * slot + 2}
                    y={pad.t}
                    width={Math.max(4, slot - 4)}
                    height={ph}
                    rx={8}
                    fill="color-mix(in srgb, var(--lg-fg) 6%, transparent)"
                  />
                )}
                <rect
                  x={x}
                  y={pad.t + ph - h}
                  width={bw}
                  height={Math.max(2, h)}
                  rx={4}
                  fill={palette[0]}
                  fillOpacity={clampedActive === null || isActive ? (effectiveChartStyle === 'liquidGlass' ? 0.68 : 0.82) : 0.38}
                />
                <text x={pad.l + i * slot + slot / 2} y={height - 6} textAnchor="middle" fontSize={10} fill={isActive ? 'var(--lg-fg)' : 'var(--lg-fg-subtle)'}>
                  {labels[i]}
                </text>
              </g>
            );
          })}
          <path d={linePath} fill="none" stroke={lineColor} strokeWidth={2.4} strokeLinecap="round" />
          {linePts.map((p, i) => (
            <circle
              key={i}
              cx={p.x}
              cy={p.y}
              r={clampedActive === i ? 4.8 : 3.2}
              fill={clampedActive === i ? (isDark ? '#121822' : '#FFFFFF') : lineColor}
              stroke={lineColor}
              strokeWidth={clampedActive === i ? 2.4 : 0}
            />
          ))}
        </svg>
        <LGChartTooltip
          visible={hoverIdx !== null && hoverIdx < labels.length}
          xPercent={hoverIdx !== null ? ((pad.l + hoverIdx * slot + slot / 2) / w) * 100 : 50}
          title={hoverIdx !== null ? labels[hoverIdx] : undefined}
          entries={
            hoverIdx !== null
              ? [
                  { id: 'bar', label: barLabel, color: palette[0], value: LGChartMath.formatAxisValue(barValues[hoverIdx] ?? 0) },
                  { id: 'line', label: lineLabel, color: lineColor, value: LGChartMath.formatAxisValue(lineValues[hoverIdx] ?? 0) },
                ]
              : []
          }
        />
      </LGChartPlotWell>
    </div>
  );
});
