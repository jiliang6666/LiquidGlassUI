import React, { useMemo, useRef, useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { LGDataGridLogic, type LGSortState } from '../core/math.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGSearchField } from '../controls/Inputs.tsx';
import { LGSegmentedControl } from '../controls/Toggles.tsx';
import { LGPaginationBar } from '../navigation/Navigation.tsx';

export interface LGGridColumn<Row extends { id: string }> {
  id: string;
  title: string;
  width?: number;
  minWidth?: number;
  maxWidth?: number;
  align?: 'left' | 'center' | 'right';
  sortable?: boolean;
  resizable?: boolean;
  sortValue?: (row: Row) => string | number;
  render: (row: Row) => React.ReactNode;
}

export function LGDataGrid<Row extends { id: string }>({
  rows,
  columns,
  selectionMode = 'multiple',
  selectedIDs,
  onSelectionChange,
  sort: controlledSort,
  onSortChange,
  striped = true,
  searchable = true,
  pageSize = 6,
  renderDetail,
  className = '',
  style,
}: {
  rows: readonly Row[];
  columns: ReadonlyArray<LGGridColumn<Row>>;
  selectionMode?: 'none' | 'single' | 'multiple';
  selectedIDs?: ReadonlySet<string> | readonly string[];
  onSelectionChange?: (selection: Set<string>) => void;
  sort?: LGSortState;
  onSortChange?: (sort: LGSortState) => void;
  striped?: boolean;
  searchable?: boolean;
  pageSize?: number;
  renderDetail?: (row: Row) => React.ReactNode;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark, usesDynamicGlass, config } = useLGTheme();
  const [uncontrolledSort, setUncontrolledSort] = useState<LGSortState>({ columnID: null, direction: 'none' });
  const [uncontrolledSelection, setUncontrolledSelection] = useState<Set<string>>(new Set());
  const [anchor, setAnchor] = useState<string | null>(null);
  const [expandedID, setExpandedID] = useState<string | null>(null);
  const [density, setDensity] = useState<'compact' | 'regular' | 'comfortable'>('regular');
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const [colWidths, setColWidths] = useState<Record<string, number>>(() =>
    Object.fromEntries(columns.map((c) => [c.id, c.width ?? 140]))
  );
  const resizeRef = useRef<{ id: string; startX: number; origin: number; min: number; max: number } | null>(null);

  const isSortControlled = controlledSort !== undefined;
  const sort = isSortControlled ? controlledSort : uncontrolledSort;

  const isSelectionControlled = selectedIDs !== undefined;
  const selection = useMemo<Set<string>>(() => {
    if (!isSelectionControlled) return uncontrolledSelection;
    return selectedIDs instanceof Set ? new Set(selectedIDs) : new Set(selectedIDs);
  }, [isSelectionControlled, selectedIDs, uncontrolledSelection]);

  const updateSort = (colID: string) => {
    const next = LGDataGridLogic.nextSort(sort, colID);
    if (!isSortControlled) setUncontrolledSort(next);
    onSortChange?.(next);
  };

  const updateSelection = (next: Set<string>) => {
    if (!isSelectionControlled) setUncontrolledSelection(next);
    onSelectionChange?.(next);
  };

  const rowPadY = density === 'compact' ? 6 : density === 'comfortable' ? 13 : 9;
  const instant = config.motion === 'instant';

  const processed = useMemo(() => {
    const q = query.trim().toLowerCase();
    const list = q
      ? rows.filter((r) => {
          for (const v of Object.values(r as Record<string, unknown>)) {
            if (typeof v === 'string' && v.toLowerCase().includes(q)) return true;
            if ((typeof v === 'number' || typeof v === 'boolean' || typeof v === 'bigint') && String(v).toLowerCase().includes(q)) return true;
          }
          return false;
        })
      : [...rows];
    if (sort.columnID && sort.direction !== 'none') {
      const col = columns.find((c) => c.id === sort.columnID);
      if (col?.sortValue) {
        const dir = sort.direction === 'ascending' ? 1 : -1;
        list.sort((a, b) => {
          const av = col.sortValue!(a);
          const bv = col.sortValue!(b);
          if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
          return String(av).localeCompare(String(bv), 'zh-Hans') * dir;
        });
      }
    }
    return list;
  }, [rows, query, sort, columns]);

  const pageCount = Math.max(1, Math.ceil(processed.length / pageSize));
  const safePage = Math.min(page, pageCount);
  const pageRows = processed.slice((safePage - 1) * pageSize, safePage * pageSize);
  const orderedIDs = pageRows.map((r) => r.id);

  return (
    <div className={className} style={{ display: 'flex', flexDirection: 'column', gap: 10, width: '100%', ...style }}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 10 }}>
        {searchable && (
          <LGSearchField
            value={query}
            onChange={(v) => {
              setQuery(v);
              setPage(1);
            }}
            placeholder="筛选表格记录…"
            compact
            style={{ width: 220 }}
          />
        )}
        <div className="lg-row" style={{ gap: 10 }}>
          {selection.size > 0 && (
            <span className="lg-text-caption lg-tabular" style={{ color: colors.accent, fontWeight: 600 }}>
              已选 {selection.size} 项
            </span>
          )}
          <LGSegmentedControl
            size="small"
            value={density}
            onChange={setDensity}
            options={[
              { value: 'compact', label: '紧凑' },
              { value: 'regular', label: '标准' },
              { value: 'comfortable', label: '宽松' },
            ]}
          />
        </div>
      </div>

      <div
        style={{
          overflowX: 'auto',
          borderRadius: 14,
          border: usesDynamicGlass
            ? `0.65px solid ${isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.64)'}`
            : '0.6px solid color-mix(in srgb, var(--lg-border) 72%, transparent)',
          background: usesDynamicGlass
            ? (isDark
                ? 'linear-gradient(to bottom, rgba(var(--lg-window-base-rgb), 0.42), rgba(var(--lg-window-base-rgb), 0.28))'
                : 'linear-gradient(to bottom, rgba(255, 255, 255, 0.46), rgba(var(--lg-window-base-rgb), 0.28))')
            : 'rgba(var(--lg-window-base-rgb), 0.84)',
          boxShadow: usesDynamicGlass
            ? `inset 0 0.75px 0 ${isDark ? 'rgba(255, 255, 255, 0.18)' : 'rgba(255, 255, 255, 0.80)'}`
            : undefined,
        }}
      >
        <table className="lg-grid-table" style={{ tableLayout: 'fixed', minWidth: columns.reduce((s, c) => s + (colWidths[c.id] ?? 140), renderDetail ? 36 : 0) }}>
          <thead>
            <tr
              style={{
                background: usesDynamicGlass
                  ? (isDark ? 'rgba(255, 255, 255, 0.06)' : 'rgba(255, 255, 255, 0.30)')
                  : 'color-mix(in srgb, var(--lg-selection-fill) 36%, var(--lg-window-base))',
                borderBottom: usesDynamicGlass
                  ? `0.5px solid ${isDark ? 'rgba(255, 255, 255, 0.10)' : 'color-mix(in srgb, var(--lg-fg) 8%, transparent)'}`
                  : '0.7px solid color-mix(in srgb, var(--lg-border) 80%, transparent)',
              }}
            >
              {renderDetail && <th style={{ width: 36 }} />}
              {columns.map((col) => {
                const isSorted = sort.columnID === col.id && sort.direction !== 'none';
                const sortIcon = isSorted ? (sort.direction === 'ascending' ? 'chevronUp' : 'chevronDown') : 'chevronUpDown';
                return (
                  <th
                    key={col.id}
                    aria-sort={isSorted ? sort.direction : undefined}
                    style={{
                      position: 'relative',
                      width: colWidths[col.id] ?? col.width ?? 140,
                      padding: '6px 8px',
                      textAlign: col.align ?? 'left',
                      fontSize: 11.5,
                      fontWeight: 650,
                      color: isSorted ? colors.accent : 'var(--lg-fg-muted)',
                      userSelect: 'none',
                    }}
                  >
                    {col.sortable ? (
                      <button
                        type="button"
                        className="lg-grid-sort-btn lg-focusable"
                        onClick={() => updateSort(col.id)}
                      >
                        <span>{col.title}</span>
                        <LGIcon name={sortIcon} size={11} />
                      </button>
                    ) : (
                      <span style={{ display: 'inline-flex', alignItems: 'center', padding: '3px 6px' }}>{col.title}</span>
                    )}
                    {col.resizable && (
                      <div
                        title="拖动调整列宽（双击重置）"
                        onDoubleClick={() => setColWidths((w) => ({ ...w, [col.id]: col.width ?? 140 }))}
                        onPointerDown={(e) => {
                          e.stopPropagation();
                          e.currentTarget.setPointerCapture(e.pointerId);
                          resizeRef.current = {
                            id: col.id,
                            startX: e.clientX,
                            origin: colWidths[col.id] ?? col.width ?? 140,
                            min: col.minWidth ?? 70,
                            max: col.maxWidth ?? 420,
                          };
                        }}
                        onPointerMove={(e) => {
                          const r = resizeRef.current;
                          if (!r || r.id !== col.id) return;
                          const next = Math.min(r.max, Math.max(r.min, r.origin + (e.clientX - r.startX)));
                          setColWidths((w) => ({ ...w, [col.id]: next }));
                        }}
                        onPointerUp={(e) => {
                          resizeRef.current = null;
                          try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
                        }}
                        onPointerCancel={(e) => {
                          resizeRef.current = null;
                          try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
                        }}
                        style={{
                          position: 'absolute',
                          right: 0,
                          top: 4,
                          bottom: 4,
                          width: 9,
                          cursor: 'col-resize',
                          touchAction: 'none',
                          display: 'flex',
                          justifyContent: 'center',
                        }}
                      >
                        <span style={{ width: 1, height: '100%', background: 'color-mix(in srgb, var(--lg-border) 70%, transparent)' }} />
                      </div>
                    )}
                  </th>
                );
              })}
            </tr>
          </thead>
          <tbody>
            {pageRows.length === 0 ? (
              <tr>
                <td
                  colSpan={columns.length + (renderDetail ? 1 : 0)}
                  className="lg-text-caption lg-muted"
                  style={{ padding: '24px 12px', textAlign: 'center' }}
                >
                  暂无匹配记录
                </td>
              </tr>
            ) : (
              pageRows.map((row, idx) => {
                const selected = selection.has(row.id);
                const exp = expandedID === row.id;
                return (
                  <React.Fragment key={row.id}>
                    <tr
                      className="lg-grid-row"
                      data-selected={selected ? 'true' : 'false'}
                      data-striped={striped && idx % 2 === 1 ? 'true' : 'false'}
                      onClick={(e) => {
                        const res = LGDataGridLogic.applySelection(selection, anchor, row.id, orderedIDs, {
                          mode: selectionMode,
                          shift: e.shiftKey,
                          toggle: e.metaKey || e.ctrlKey,
                        });
                        updateSelection(res.selection);
                        setAnchor(res.anchor);
                      }}
                      style={{ cursor: selectionMode === 'none' ? 'default' : 'pointer' }}
                    >
                      {renderDetail && (
                        <td style={{ padding: `${rowPadY}px 6px`, textAlign: 'center' }}>
                          <button
                            type="button"
                            className="lg-grid-expand-btn lg-focusable"
                            aria-label="展开详情"
                            aria-expanded={exp}
                            onClick={(e) => {
                              e.stopPropagation();
                              setExpandedID(exp ? null : row.id);
                            }}
                            style={{
                              color: exp ? colors.accent : 'var(--lg-fg-muted)',
                            }}
                          >
                            <LGIcon
                              name="chevronRight"
                              size={13}
                              style={{
                                transform: exp ? 'rotate(90deg)' : 'rotate(0deg)',
                                transition: instant ? 'none' : 'transform 200ms var(--lg-motion-ease)',
                              }}
                            />
                          </button>
                        </td>
                      )}
                      {columns.map((col) => (
                        <td
                          key={col.id}
                          style={{
                            padding: `${rowPadY}px 12px`,
                            textAlign: col.align ?? 'left',
                            overflow: 'hidden',
                            textOverflow: 'ellipsis',
                            whiteSpace: 'nowrap',
                          }}
                        >
                          {col.render(row)}
                        </td>
                      ))}
                    </tr>
                    {renderDetail && exp && (
                      <tr style={{ background: 'color-mix(in srgb, var(--lg-selection-fill) 18%, transparent)' }}>
                        <td colSpan={columns.length + 1} style={{ padding: '12px 16px' }}>
                          {renderDetail(row)}
                        </td>
                      </tr>
                    )}
                  </React.Fragment>
                );
              })
            )}
          </tbody>
        </table>
      </div>

      <LGPaginationBar
        page={safePage}
        pageCount={pageCount}
        totalCount={processed.length}
        pageSize={pageSize}
        onPageChange={setPage}
      />
    </div>
  );
}
