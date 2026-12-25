import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { ensureScrollActivityTracker, isActivelyScrolling } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { chartSeriesColors } from '../core/palettes.ts';
import { useLGChartStyle, useLGOverrides, useLGTheme } from '../core/theme.tsx';

export interface LGChartSyncState {
  activeIndex: number | null;
  sourceID: string | null;
  setActive: (index: number | null, sourceID: string) => void;
}

const ChartSyncContext = createContext<LGChartSyncState | null>(null);

export function LGChartSyncProvider({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<{ activeIndex: number | null; sourceID: string | null }>({
    activeIndex: null,
    sourceID: null,
  });

  const setActive = useCallback((activeIndex: number | null, sourceID: string) => {
    setState((prev) => {
      if (activeIndex === null && prev.sourceID !== sourceID) return prev;
      const nextSource = activeIndex === null ? null : sourceID;
      if (prev.activeIndex === activeIndex && prev.sourceID === nextSource) return prev;
      return { activeIndex, sourceID: nextSource };
    });
  }, []);

  const value = useMemo<LGChartSyncState>(
    () => ({
      activeIndex: state.activeIndex,
      sourceID: state.sourceID,
      setActive,
    }),
    [state.activeIndex, state.sourceID, setActive]
  );

  return <ChartSyncContext.Provider value={value}>{children}</ChartSyncContext.Provider>;
}

export function useLGChartSync() {
  return useContext(ChartSyncContext);
}

export function useChartPalette(tint?: string): string[] {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint;
  return useMemo(() => {
    const base = chartSeriesColors(colors);
    if (!resolvedTint) return base;
    const lower = resolvedTint.toLowerCase();
    return [resolvedTint, ...base.filter((c) => c.toLowerCase() !== lower)];
  }, [colors, resolvedTint]);
}

/**
 * Caches SVG DOMRect on pointer enter and invalidates on leave / resize / scroll,
 * preventing synchronous forced layouts on every 120Hz pointermove tick and
 * suppressing scroll-induced synthetic hover thrashing.
 */
export function useCachedSvgRect() {
  const svgRef = useRef<SVGSVGElement | null>(null);
  const rectRef = useRef<DOMRect | null>(null);

  useEffect(() => {
    ensureScrollActivityTracker();
    const invalidate = () => {
      rectRef.current = null;
    };
    window.addEventListener('resize', invalidate, { passive: true });
    window.addEventListener('scroll', invalidate, { capture: true, passive: true });
    return () => {
      window.removeEventListener('resize', invalidate);
      window.removeEventListener('scroll', invalidate, { capture: true });
    };
  }, []);

  const handlePointerEnter = useCallback(() => {
    if (isActivelyScrolling()) return;
    if (svgRef.current) {
      rectRef.current = svgRef.current.getBoundingClientRect();
    }
  }, []);

  const handlePointerLeave = useCallback(() => {
    rectRef.current = null;
  }, []);

  const getRect = useCallback((): DOMRect | null => {
    if (isActivelyScrolling()) return null;
    if (rectRef.current) return rectRef.current;
    if (svgRef.current) {
      rectRef.current = svgRef.current.getBoundingClientRect();
      return rectRef.current;
    }
    return null;
  }, []);

  return { svgRef, handlePointerEnter, handlePointerLeave, getRect };
}

export function LGChartHeader({
  title,
  subtitle,
  metric,
  metricCaption,
  reserveMetricSpace = false,
  showTable,
  onToggleTable,
}: {
  title?: string;
  subtitle?: string;
  metric?: string;
  metricCaption?: string;
  reserveMetricSpace?: boolean;
  showTable?: boolean;
  onToggleTable?: () => void;
}) {
  const { colors, isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  const showMetricRow = metric !== undefined || reserveMetricSpace;
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 4, marginBottom: 8 }}>
      <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 8 }}>
        <div style={{ minWidth: 0 }}>
          {title && <div style={{ fontSize: 13.5, fontWeight: 650 }}>{title}</div>}
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
        {onToggleTable && (
          <button
            type="button"
            onClick={onToggleTable}
            className="lg-focusable"
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 4,
              padding: '3px 9px',
              borderRadius: 999,
              fontSize: 11,
              fontWeight: 550,
              cursor: 'pointer',
              flexShrink: 0,
              color: showTable ? colors.accent : 'var(--lg-fg-muted)',
              background: showTable
                ? `color-mix(in srgb, ${colors.accent} ${isDark ? 24 : 14}%, transparent)`
                : effectiveChartStyle === 'liquidGlass'
                  ? `rgba(255,255,255,${isDark ? 0.08 : 0.44})`
                  : 'color-mix(in srgb, var(--lg-fg) 6%, transparent)',
              border: `0.6px solid ${showTable ? colors.accent : isDark ? 'rgba(255,255,255,0.16)' : 'rgba(255,255,255,0.68)'}`,
            }}
          >
            <LGIcon name={showTable ? 'chart' : 'table'} size={11.5} />
            <span>{showTable ? '图表' : '数据表'}</span>
          </button>
        )}
      </div>
      {showMetricRow && (
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, height: 24, minHeight: 24, overflow: 'hidden' }}>
          {metric ? (
            <>
              <span className="lg-tabular" style={{ fontSize: 17, fontWeight: 700, whiteSpace: 'nowrap' }}>{metric}</span>
              {metricCaption && (
                <span
                  className="lg-text-caption lg-muted"
                  style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}
                >
                  {metricCaption}
                </span>
              )}
            </>
          ) : (
            <span className="lg-text-caption lg-subtle" style={{ opacity: 0.7 }}>
              {metricCaption ?? '悬停查看详情'}
            </span>
          )}
        </div>
      )}
    </div>
  );
}

export interface LGChartTooltipEntry {
  id: string;
  label: string;
  value: string;
  color?: string;
}

export const LGChartTooltip = React.memo(function LGChartTooltip({
  visible,
  xPercent,
  yPercent = 6,
  title,
  entries,
}: {
  visible: boolean;
  xPercent: number;
  yPercent?: number;
  title?: string;
  entries: readonly LGChartTooltipEntry[];
}) {
  const { config } = useLGTheme();
  if (!visible || entries.length === 0) return null;
  const clampedX = Math.max(4, Math.min(96, xPercent));
  const clampedY = Math.max(4, Math.min(72, yPercent));
  const alignTransform =
    clampedX > 62 ? 'translateX(calc(-100% - 10px))' : clampedX < 30 ? 'translateX(10px)' : 'translateX(-50%)';

  return (
    <div
      className="lg-popover-glass"
      role="status"
      aria-live="polite"
      style={{
        position: 'absolute',
        left: `${clampedX}%`,
        top: `${clampedY}%`,
        transform: alignTransform,
        zIndex: 20,
        pointerEvents: 'none',
        minWidth: 118,
        maxWidth: 210,
        padding: '7px 10px',
        borderRadius: 10,
        fontSize: 11.5,
        lineHeight: 1.35,
        transition: config.motion === 'instant' ? 'none' : 'left 90ms ease-out, top 90ms ease-out',
      }}
    >
      {title && (
        <div
          style={{
            fontWeight: 650,
            fontSize: 11,
            color: 'var(--lg-fg)',
            marginBottom: 4,
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {title}
        </div>
      )}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
        {entries.map((entry) => (
          <div
            key={entry.id}
            style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10 }}
          >
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5, color: 'var(--lg-fg-muted)', minWidth: 0 }}>
              {entry.color && (
                <span
                  style={{
                    width: 7,
                    height: 7,
                    borderRadius: 999,
                    background: entry.color,
                    flexShrink: 0,
                  }}
                />
              )}
              <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{entry.label}</span>
            </span>
            <span className="lg-tabular" style={{ fontWeight: 700, color: 'var(--lg-fg)', flexShrink: 0 }}>
              {entry.value}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
});

export function LGChartLegend({
  entries,
}: {
  entries: ReadonlyArray<{ id: string; label: string; color: string }>;
}) {
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: '4px 12px', marginBottom: 6 }}>
      {entries.map((e) => (
        <span key={e.id} className="lg-row" style={{ gap: 5, fontSize: 11.5, color: 'var(--lg-fg-muted)' }}>
          <span style={{ width: 9, height: 9, borderRadius: 3, background: e.color, display: 'inline-block' }} />
          <span>{e.label}</span>
        </span>
      ))}
    </div>
  );
}

export function LGChartPlotWell({ children, padding = 10 }: { children: React.ReactNode; padding?: number }) {
  const { isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
  if (effectiveChartStyle === 'minimal') return <div style={{ position: 'relative' }}>{children}</div>;
  if (effectiveChartStyle === 'solid') {
    return (
      <div
        style={{
          position: 'relative',
          padding,
          borderRadius: 10,
          background: `rgba(var(--lg-window-base-rgb), ${isDark ? 0.52 : 0.62})`,
          border: '0.6px solid color-mix(in srgb, var(--lg-border) 55%, transparent)',
        }}
      >
        {children}
      </div>
    );
  }
  return (
    <div
      style={{
        position: 'relative',
        padding,
        borderRadius: 12,
        background: `linear-gradient(to bottom, rgba(255,255,255,${isDark ? 0.04 : 0.24}), transparent)`,
      }}
    >
      {children}
    </div>
  );
}

export function LGChartDataTable({
  headers,
  rows,
}: {
  headers: readonly string[];
  rows: ReadonlyArray<ReadonlyArray<string | number>>;
}) {
  return (
    <div style={{ overflowX: 'auto', maxHeight: 190, overflowY: 'auto' }}>
      <table className="lg-grid-table" style={{ fontSize: 12 }}>
        <thead>
          <tr style={{ borderBottom: '0.6px solid color-mix(in srgb, var(--lg-border) 75%, transparent)' }}>
            {headers.map((h) => (
              <th key={h} style={{ textAlign: 'left', padding: '5px 8px', color: 'var(--lg-fg-muted)', fontWeight: 600 }}>{h}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, ri) => (
            <tr key={ri} className="lg-grid-row">
              {row.map((cell, ci) => (
                <td key={ci} className="lg-tabular" style={{ padding: '4px 8px' }}>{cell}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
