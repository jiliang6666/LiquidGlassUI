import { LGChartMath } from '../core/math.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';
import { LGChartHeader, LGChartPlotWell, useChartPalette } from './foundations.tsx';

// 9. LGScatterChart
export function LGScatterChart({
  title,
  subtitle,
  points,
  height = 196,
}: {
  title?: string;
  subtitle?: string;
  points: ReadonlyArray<{ x: number; y: number; r?: number; group?: number }>;
  height?: number;
}) {
  const palette = useChartPalette();
  const { effectiveChartStyle } = useLGChartStyle();
  if (points.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const xS = LGChartMath.niceScale(points.map((p) => p.x), 4, false);
  const yS = LGChartMath.niceScale(points.map((p) => p.y), 4, false);
  const fit = LGChartMath.linearRegression(points);
  const w = 520;
  const pad = { l: 24, r: 34, t: 12, b: 22 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const xAt = (x: number) => pad.l + ((x - xS.min) / Math.max(1e-6, xS.max - xS.min)) * pw;
  const yAt = (y: number) => pad.t + ph - ((y - yS.min) / Math.max(1e-6, yS.max - yS.min)) * ph;
  const isGlass = effectiveChartStyle === 'liquidGlass';

  return (
    <div>
      <LGChartHeader
        title={title}
        subtitle={subtitle}
        metric={fit ? `R² = ${fit.rSquared.toFixed(2)}` : undefined}
        metricCaption={fit ? '线性拟合度' : undefined}
      />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {yS.ticks.map((t) => (
            <line key={t} x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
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
          {points.map((p, i) => {
            const c = palette[(p.group ?? 0) % palette.length];
            const r = p.r ?? 6;
            return (
              <circle
                key={i}
                cx={xAt(p.x)}
                cy={yAt(p.y)}
                r={r}
                fill={c}
                fillOpacity={isGlass ? 0.56 : 0.72}
                stroke={isGlass ? 'rgba(255,255,255,0.8)' : c}
                strokeWidth={1.2}
              />
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 10. LGHeatMap
export function LGHeatMap({
  title,
  subtitle,
  rowLabels,
  colLabels,
  values,
  height = 180,
}: {
  title?: string;
  subtitle?: string;
  rowLabels: readonly string[];
  colLabels: readonly string[];
  values: ReadonlyArray<ReadonlyArray<number>>;
  height?: number;
}) {
  const { colors, isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  if (values.length === 0 || rowLabels.length === 0 || colLabels.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const flat = values.flat();
  const maxV = Math.max(1e-6, ...flat);
  const w = 520;
  const padL = 42;
  const padB = 22;
  const cellW = (w - padL - 8) / Math.max(1, colLabels.length);
  const cellH = (height - padB - 8) / Math.max(1, rowLabels.length);
  const isGlass = effectiveChartStyle === 'liquidGlass';

  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {rowLabels.map((rl, ri) => (
            <g key={rl}>
              <text x={padL - 8} y={ri * cellH + cellH / 2 + 4} textAnchor="end" fontSize={10} fill="var(--lg-fg-subtle)">{rl}</text>
              {colLabels.map((cl, ci) => {
                const v = values[ri]?.[ci] ?? 0;
                const t = Math.min(1, Math.max(0, v / maxV));
                return (
                  <rect
                    key={cl + ci}
                    x={padL + ci * cellW + 2}
                    y={ri * cellH + 2}
                    width={Math.max(4, cellW - 4)}
                    height={Math.max(4, cellH - 4)}
                    rx={5}
                    fill={colors.accent}
                    fillOpacity={0.1 + t * 0.84}
                    stroke={isGlass ? (isDark ? 'rgba(255,255,255,0.16)' : 'rgba(255,255,255,0.45)') : 'none'}
                    strokeWidth={0.6}
                  />
                );
              })}
            </g>
          ))}
          {colLabels.map((cl, ci) => (
            <text key={cl} x={padL + ci * cellW + cellW / 2} y={height - 4} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">{cl}</text>
          ))}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 11. LGHistogram (with KDE overlay)
export function LGHistogram({
  title,
  subtitle,
  values,
  binCount = 8,
  height = 190,
}: {
  title?: string;
  subtitle?: string;
  values: readonly number[];
  binCount?: number;
  height?: number;
}) {
  const palette = useChartPalette();
  const { effectiveChartStyle } = useLGChartStyle();
  if (values.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const bins = LGChartMath.histogramBins(values, binCount);
  const kde = LGChartMath.kdeBins(values, 28);
  const maxC = Math.max(1, ...bins.map((b) => b.count));
  const maxD = Math.max(1e-6, ...kde.map((k) => k.density));
  const lo = bins[0]?.lower ?? 0;
  const hi = bins[bins.length - 1]?.upper ?? 1;
  const w = 520;
  const pad = { l: 12, r: 16, t: 12, b: 22 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const bw = pw / Math.max(1, bins.length);
  const kdePts = kde.map((k) => ({
    x: pad.l + ((k.x - lo) / Math.max(1e-6, hi - lo)) * pw,
    y: pad.t + ph - (k.density / maxD) * ph * 0.88,
  }));

  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} metric={`${values.length} 样本`} metricCaption="含核密度曲线 (KDE)" />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {bins.map((b, i) => {
            const h = (b.count / maxC) * ph;
            return (
              <rect
                key={i}
                x={pad.l + i * bw + 2}
                y={pad.t + ph - h}
                width={Math.max(4, bw - 4)}
                height={Math.max(2, h)}
                rx={4}
                fill={palette[0]}
                fillOpacity={effectiveChartStyle === 'liquidGlass' ? 0.56 : 0.72}
              />
            );
          })}
          <path d={LGChartMath.pathFromPoints(kdePts)} fill="none" stroke={palette[4]} strokeWidth={2.2} strokeLinecap="round" />
        </svg>
      </LGChartPlotWell>
    </div>
  );
}

// 12. LGBoxPlot
export function LGBoxPlot({
  title,
  subtitle,
  categories,
  height = 196,
}: {
  title?: string;
  subtitle?: string;
  categories: ReadonlyArray<{ label: string; values: number[] }>;
  height?: number;
}) {
  const palette = useChartPalette();
  if (categories.length === 0) {
    return (
      <div>
        <LGChartHeader title={title} subtitle={subtitle} />
        <LGChartPlotWell><div className="lg-text-caption lg-subtle" style={{ padding: 24, textAlign: 'center' }}>暂无数据</div></LGChartPlotWell>
      </div>
    );
  }
  const stats = categories.map((c) => ({ label: c.label, st: LGChartMath.boxPlotStats(c.values) })).filter((x) => x.st !== null);
  const all = stats.flatMap((x) => [x.st!.min, x.st!.max]);
  const scale = LGChartMath.niceScale(all, 4, false);
  const w = 520;
  const pad = { l: 16, r: 40, t: 12, b: 24 };
  const pw = w - pad.l - pad.r;
  const ph = height - pad.t - pad.b;
  const slot = pw / Math.max(1, stats.length);
  const boxW = Math.min(34, slot * 0.45);
  const yAt = (v: number) => pad.t + ph - ((v - scale.min) / Math.max(1e-6, scale.max - scale.min)) * ph;

  return (
    <div>
      <LGChartHeader title={title} subtitle={subtitle} />
      <LGChartPlotWell>
        <svg viewBox={`0 0 ${w} ${height}`} style={{ width: '100%', height, display: 'block' }}>
          {scale.ticks.map((t) => (
            <g key={t}>
              <line x1={pad.l} y1={yAt(t)} x2={pad.l + pw} y2={yAt(t)} stroke="color-mix(in srgb, var(--lg-fg) 8%, transparent)" strokeDasharray="3 4" />
              <text x={pad.l + pw + 6} y={yAt(t) + 3.5} fontSize={10} fill="var(--lg-fg-subtle)" className="lg-tabular">{LGChartMath.formatAxisValue(t)}</text>
            </g>
          ))}
          {stats.map(({ label, st }, i) => {
            const s = st!;
            const cx = pad.l + i * slot + slot / 2;
            const c = palette[i % palette.length];
            return (
              <g key={label}>
                <line x1={cx} y1={yAt(s.lowerWhisker)} x2={cx} y2={yAt(s.upperWhisker)} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW * 0.3} y1={yAt(s.upperWhisker)} x2={cx + boxW * 0.3} y2={yAt(s.upperWhisker)} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW * 0.3} y1={yAt(s.lowerWhisker)} x2={cx + boxW * 0.3} y2={yAt(s.lowerWhisker)} stroke={c} strokeWidth={1.6} />
                <rect x={cx - boxW / 2} y={yAt(s.q3)} width={boxW} height={Math.max(3, yAt(s.q1) - yAt(s.q3))} rx={5} fill={c} fillOpacity={0.34} stroke={c} strokeWidth={1.6} />
                <line x1={cx - boxW / 2} y1={yAt(s.median)} x2={cx + boxW / 2} y2={yAt(s.median)} stroke={c} strokeWidth={2.5} />
                {s.outliers.map((o, oi) => <circle key={oi} cx={cx} cy={yAt(o)} r={3} fill={c} fillOpacity={0.85} />)}
                <text x={cx} y={height - 6} textAnchor="middle" fontSize={10} fill="var(--lg-fg-subtle)">{label}</text>
              </g>
            );
          })}
        </svg>
      </LGChartPlotWell>
    </div>
  );
}
