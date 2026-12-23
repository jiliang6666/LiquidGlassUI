import React, { createContext, useContext, useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { chartSeriesColors } from '../core/palettes.ts';
import { useLGChartStyle, useLGTheme } from '../core/theme.tsx';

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
  return (
    <ChartSyncContext.Provider
      value={{
        activeIndex: state.activeIndex,
        sourceID: state.sourceID,
        setActive: (activeIndex, sourceID) => {
          setState((prev) => {
            if (activeIndex === null && prev.sourceID !== sourceID) return prev;
            return { activeIndex, sourceID: activeIndex === null ? null : sourceID };
          });
        },
      }}
    >
      {children}
    </ChartSyncContext.Provider>
  );
}

export function useLGChartSync() {
  return useContext(ChartSyncContext);
}

export function useChartPalette(): string[] {
  const { colors } = useLGTheme();
  return chartSeriesColors(colors);
}

export function LGChartHeader({
  title,
  subtitle,
  metric,
  metricCaption,
  showTable,
  onToggleTable,
}: {
  title?: string;
  subtitle?: string;
  metric?: string;
  metricCaption?: string;
  showTable?: boolean;
  onToggleTable?: () => void;
}) {
  const { colors, isDark } = useLGTheme();
  const { effectiveChartStyle } = useLGChartStyle();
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
      {metric && (
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, height: 24 }}>
          <span className="lg-tabular" style={{ fontSize: 17, fontWeight: 700 }}>{metric}</span>
          {metricCaption && <span className="lg-text-caption lg-muted">{metricCaption}</span>}
        </div>
      )}
    </div>
  );
}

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
  if (effectiveChartStyle === 'minimal') return <div>{children}</div>;
  if (effectiveChartStyle === 'solid') {
    return (
      <div
        style={{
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
