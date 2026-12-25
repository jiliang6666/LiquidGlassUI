import React, { useRef, useState } from 'react';
import { useClickOutsideAndEscape, usePresence } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { LGCalendarMath } from '../core/math.ts';
import {
  LGControlMetrics,
  resolveControlHeight,
  resolveCornerRadius,
  scaledRadius,
  type LGControlSize,
} from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGPanelGlass } from '../surfaces/Surfaces.tsx';
import { LGButton, LGIconButton } from './Buttons.tsx';
import { LGSearchField } from './Inputs.tsx';
import { LGStepper } from './Toggles.tsx';

const WEEKDAYS = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

export function LGCalendar({
  value,
  rangeStart,
  rangeEnd,
  onSelectDate,
  year,
  month0,
  onMonthChange,
  tint,
  className = '',
  style,
}: {
  value?: Date;
  rangeStart?: Date | null;
  rangeEnd?: Date | null;
  onSelectDate: (d: Date) => void;
  year?: number;
  month0?: number;
  onMonthChange?: (y: number, m0: number) => void;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const initial = value ?? rangeStart ?? new Date();
  const [innerY, setInnerY] = useState(initial.getFullYear());
  const [innerM, setInnerM] = useState(initial.getMonth());
  const curY = year ?? innerY;
  const curM = month0 ?? innerM;

  const setYM = (y: number, m: number) => {
    const d = new Date(y, m, 1);
    if (onMonthChange) onMonthChange(d.getFullYear(), d.getMonth());
    else {
      setInnerY(d.getFullYear());
      setInnerM(d.getMonth());
    }
  };

  const cells = LGCalendarMath.monthGrid(curY, curM);
  return (
    <div
      className={className}
      style={{
        width: 244,
        userSelect: 'none',
        ...({ '--lg-cal-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
        <LGIconButton icon="chevronLeft" label="上个月" tooltip="" size={26} onClick={() => setYM(curY, curM - 1)} />
        <span className="lg-tabular" style={{ fontSize: 13.5, fontWeight: 650 }}>
          {curY} / {String(curM + 1).padStart(2, '0')}
        </span>
        <LGIconButton icon="chevronRight" label="下个月" tooltip="" size={26} onClick={() => setYM(curY, curM + 1)} />
      </div>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 2, marginBottom: 4 }}>
        {WEEKDAYS.map((w) => (
          <span key={w} className="lg-text-caption lg-subtle" style={{ textAlign: 'center', padding: '2px 0' }}>
            {w}
          </span>
        ))}
      </div>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 2 }}>
        {cells.map((cell, idx) => {
          if (!cell) return <span key={idx} style={{ height: 30 }} />;
          const isSingle = value && LGCalendarMath.sameDay(cell, value);
          const isStart = rangeStart && LGCalendarMath.sameDay(cell, rangeStart);
          const isEnd = rangeEnd && LGCalendarMath.sameDay(cell, rangeEnd);
          const inRange = Boolean(
            rangeStart &&
            rangeEnd &&
            cell.getTime() > Math.min(rangeStart.getTime(), rangeEnd.getTime()) &&
            cell.getTime() < Math.max(rangeStart.getTime(), rangeEnd.getTime())
          );
          const selected = Boolean(isSingle || isStart || isEnd);
          return (
            <button
              key={idx}
              type="button"
              onClick={() => onSelectDate(cell)}
              className="lg-calendar-day lg-focusable lg-tabular"
              data-selected={selected ? 'true' : 'false'}
              data-in-range={inRange ? 'true' : 'false'}
              style={{
                borderRadius: selected ? 999 : inRange ? 6 : 8,
                fontWeight: selected ? 650 : 450,
              }}
            >
              {cell.getDate()}
            </button>
          );
        })}
      </div>
    </div>
  );
}

export function LGDatePicker({
  value,
  onChange,
  showTime = true,
  size,
  tint,
  className = '',
  style,
}: {
  value: Date;
  onChange: (next: Date) => void;
  showTime?: boolean;
  size?: LGControlSize;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const metrics = LGControlMetrics[resolvedSize];
  const h = resolveControlHeight(undefined, overrides, metrics.height);
  const r = resolveCornerRadius(undefined, overrides, 8, config);
  const resolvedTint = tint ?? overrides.tint;
  const [open, setOpen] = useState(false);
  const presence = usePresence(open, 140);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  const label = showTime
    ? `${LGCalendarMath.formatDate(value)} ${String(value.getHours()).padStart(2, '0')}:${String(value.getMinutes()).padStart(2, '0')}`
    : LGCalendarMath.formatDate(value);

  return (
    <div ref={wrapRef} className={className} style={{ position: 'relative', display: 'inline-block', ...style }}>
      <button
        type="button"
        aria-haspopup="dialog"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus lg-tabular"
        data-focused={open ? 'true' : 'false'}
        style={{ height: h, minWidth: 168, borderRadius: r, cursor: 'pointer', justifyContent: 'space-between', fontSize: metrics.fontSize * config.fontScale }}
      >
        <span className="lg-row" style={{ gap: 6 }}>
          <LGIcon name="calendar" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
          <span>{label}</span>
        </span>
      </button>
      {presence.mounted && (
        <div
          className="lg-popover-glass lg-popover-animated"
          data-state={presence.state}
          style={{ position: 'absolute', top: 'calc(100% + 8px)', left: 0, zIndex: 80, borderRadius: 16, padding: 14, maxWidth: 'calc(100vw - 32px)', overflowX: 'auto' }}
        >
          <LGCalendar
            value={value}
            tint={resolvedTint}
            onSelectDate={(d) => {
              const next = new Date(d);
              next.setHours(value.getHours(), value.getMinutes());
              onChange(next);
            }}
          />
          {showTime && (
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, marginTop: 12, paddingTop: 10, borderTop: '0.5px solid color-mix(in srgb, var(--lg-fg) 10%, transparent)' }}>
              <LGStepper
                value={value.getHours()}
                min={0}
                max={23}
                unit="h"
                height={28}
                tint={resolvedTint}
                onChange={(hr) => {
                  const next = new Date(value);
                  next.setHours(hr);
                  onChange(next);
                }}
              />
              <span style={{ fontWeight: 600 }}>:</span>
              <LGStepper
                value={value.getMinutes()}
                min={0}
                max={59}
                unit="m"
                height={28}
                tint={resolvedTint}
                onChange={(m) => {
                  const next = new Date(value);
                  next.setMinutes(m);
                  onChange(next);
                }}
              />
            </div>
          )}
          <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 10 }}>
            <LGButton size="small" kind="prominent" tint={resolvedTint} onClick={() => setOpen(false)}>确定</LGButton>
          </div>
        </div>
      )}
    </div>
  );
}

export interface LGDateRangeValue {
  start: Date;
  end: Date;
}

export function LGDateRangePicker({
  value,
  onChange,
  size,
  tint,
  className = '',
  style,
}: {
  value: LGDateRangeValue;
  onChange: (next: LGDateRangeValue) => void;
  size?: LGControlSize;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const metrics = LGControlMetrics[resolvedSize];
  const h = resolveControlHeight(undefined, overrides, metrics.height);
  const r = resolveCornerRadius(undefined, overrides, 8, config);
  const resolvedTint = tint ?? overrides.tint;
  const [open, setOpen] = useState(false);
  const presence = usePresence(open, 140);
  const [pickingEnd, setPickingEnd] = useState(false);
  const [baseY, setBaseY] = useState(value.start.getFullYear());
  const [baseM, setBaseM] = useState(value.start.getMonth());
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  const nextMonthDate = new Date(baseY, baseM + 1, 1);

  const pickDate = (d: Date) => {
    if (!pickingEnd) {
      onChange({ start: d, end: d });
      setPickingEnd(true);
    } else {
      const [s, e] = LGCalendarMath.normalizeRange(value.start, d);
      onChange({ start: s, end: e });
      setPickingEnd(false);
    }
  };

  const applyPreset = (days: number) => {
    const end = new Date();
    const start = new Date();
    start.setDate(end.getDate() - (days - 1));
    onChange({ start, end });
    setBaseY(start.getFullYear());
    setBaseM(start.getMonth());
    setPickingEnd(false);
  };

  return (
    <div ref={wrapRef} className={className} style={{ position: 'relative', display: 'inline-block', ...style }}>
      <button
        type="button"
        aria-haspopup="dialog"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus lg-tabular"
        data-focused={open ? 'true' : 'false'}
        style={{ height: h, minWidth: 224, borderRadius: r, cursor: 'pointer', fontSize: metrics.fontSize * config.fontScale }}
      >
        <LGIcon name="calendar" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
        <span>{LGCalendarMath.formatDate(value.start)}</span>
        <span className="lg-subtle">→</span>
        <span>{LGCalendarMath.formatDate(value.end)}</span>
      </button>
      {presence.mounted && (
        <div
          className="lg-popover-glass lg-popover-animated"
          data-state={presence.state}
          style={{ position: 'absolute', top: 'calc(100% + 8px)', left: 0, zIndex: 80, borderRadius: 18, padding: 14, maxWidth: 'calc(100vw - 32px)', overflowX: 'auto' }}
        >
          <div className="lg-row-wrap" style={{ marginBottom: 12, gap: 6 }}>
            <LGButton size="small" onClick={() => applyPreset(7)}>近 7 天</LGButton>
            <LGButton size="small" onClick={() => applyPreset(30)}>近 30 天</LGButton>
            <LGButton size="small" onClick={() => applyPreset(90)}>近 90 天</LGButton>
          </div>
          <div style={{ display: 'flex', gap: 18, flexWrap: 'wrap' }}>
            <LGCalendar
              year={baseY}
              month0={baseM}
              tint={resolvedTint}
              onMonthChange={(y, m) => { setBaseY(y); setBaseM(m); }}
              rangeStart={value.start}
              rangeEnd={value.end}
              onSelectDate={pickDate}
            />
            <LGCalendar
              year={nextMonthDate.getFullYear()}
              month0={nextMonthDate.getMonth()}
              tint={resolvedTint}
              onMonthChange={(y, m) => {
                const prev = new Date(y, m - 1, 1);
                setBaseY(prev.getFullYear());
                setBaseM(prev.getMonth());
              }}
              rangeStart={value.start}
              rangeEnd={value.end}
              onSelectDate={pickDate}
            />
          </div>
          <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 12 }}>
            <LGButton size="small" kind="prominent" tint={resolvedTint} onClick={() => setOpen(false)}>应用区间</LGButton>
          </div>
        </div>
      )}
    </div>
  );
}

export function LGTimePicker({
  hour,
  minute,
  onChange,
}: {
  hour: number;
  minute: number;
  onChange: (h: number, m: number) => void;
}) {
  return (
    <div style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }}>
      <LGStepper value={hour} min={0} max={23} unit="时" onChange={(h) => onChange(h, minute)} />
      <span style={{ fontWeight: 700 }}>:</span>
      <LGStepper value={minute} min={0} max={59} unit="分" onChange={(m) => onChange(hour, m)} />
    </div>
  );
}

export function LGTimeInput({
  hour,
  minute,
  onChange,
}: {
  hour: number;
  minute: number;
  onChange: (h: number, m: number) => void;
}) {
  return (
    <div className="lg-input-shell lg-input-focus lg-tabular" style={{ display: 'inline-flex', width: 138, height: 32, justifyContent: 'center', gap: 4 }}>
      <LGIcon name="clock" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
      <input
        type="number"
        min={0}
        max={23}
        className="lg-input-el"
        style={{ width: 28, textAlign: 'center', flex: 'none' }}
        value={String(hour).padStart(2, '0')}
        onChange={(e) => {
          const n = parseInt(e.target.value, 10);
          if (Number.isFinite(n)) onChange((n + 24) % 24, minute);
        }}
      />
      <span>:</span>
      <input
        type="number"
        min={0}
        max={59}
        className="lg-input-el"
        style={{ width: 28, textAlign: 'center', flex: 'none' }}
        value={String(minute).padStart(2, '0')}
        onChange={(e) => {
          const n = parseInt(e.target.value, 10);
          if (Number.isFinite(n)) onChange(hour, (n + 60) % 60);
        }}
      />
    </div>
  );
}

// MARK: - LGTransfer

export interface LGTransferItem {
  id: string;
  title: string;
  subtitle?: string;
}

export function LGTransfer({
  items,
  targetIDs,
  onChange,
  sourceTitle = '待选',
  targetTitle = '已选',
}: {
  items: readonly LGTransferItem[];
  targetIDs: string[];
  onChange: (nextTargetIDs: string[]) => void;
  sourceTitle?: string;
  targetTitle?: string;
}) {
  const [srcQuery, setSrcQuery] = useState('');
  const [dstQuery, setDstQuery] = useState('');
  const [srcSel, setSrcSel] = useState<string[]>([]);
  const [dstSel, setDstSel] = useState<string[]>([]);

  const srcItems = items.filter((it) => !targetIDs.includes(it.id) && it.title.toLowerCase().includes(srcQuery.trim().toLowerCase()));
  const dstItems = items.filter((it) => targetIDs.includes(it.id) && it.title.toLowerCase().includes(dstQuery.trim().toLowerCase()));

  const pane = (
    title: string,
    list: LGTransferItem[],
    query: string,
    setQuery: (q: string) => void,
    selected: string[],
    setSelected: (ids: string[]) => void
  ) => (
    <LGPanelGlass radius={12} padding={10} style={{ flex: '1 1 160px', minWidth: 0, width: '100%' }}>
      <div className="lg-row" style={{ marginBottom: 8, justifyContent: 'space-between' }}>
        <span style={{ fontSize: 12.5, fontWeight: 600 }}>{title}</span>
        <span className="lg-text-caption lg-subtle lg-tabular">{list.length}</span>
      </div>
      <LGSearchField value={query} onChange={setQuery} placeholder="筛选…" compact style={{ marginBottom: 8 }} />
      <div style={{ display: 'flex', flexDirection: 'column', gap: 2, maxHeight: 150, minHeight: 96, overflowY: 'auto' }}>
        {list.map((it) => {
          const on = selected.includes(it.id);
          return (
            <button
              key={it.id}
              type="button"
              className="lg-sidebar-item lg-focusable"
              data-selected={on ? 'true' : 'false'}
              onClick={() => setSelected(on ? selected.filter((id) => id !== it.id) : [...selected, it.id])}
            >
              <span style={{ flex: 1 }}>{it.title}</span>
            </button>
          );
        })}
      </div>
    </LGPanelGlass>
  );

  return (
    <div className="lg-transfer">
      {pane(sourceTitle, srcItems, srcQuery, setSrcQuery, srcSel, setSrcSel)}
      <div className="lg-transfer-actions">
        <LGIconButton
          icon="chevronRight"
          label="移至已选"
          size={30}
          disabled={srcSel.length === 0}
          onClick={() => {
            onChange([...targetIDs, ...srcSel]);
            setSrcSel([]);
          }}
        />
        <LGIconButton
          icon="chevronLeft"
          label="移回待选"
          size={30}
          disabled={dstSel.length === 0}
          onClick={() => {
            onChange(targetIDs.filter((id) => !dstSel.includes(id)));
            setDstSel([]);
          }}
        />
      </div>
      {pane(targetTitle, dstItems, dstQuery, setDstQuery, dstSel, setDstSel)}
    </div>
  );
}

// MARK: - LGUploadDropzone

export interface LGUploadFileItem {
  id: string;
  name: string;
  sizeText: string;
}

export function LGUploadDropzone({
  files,
  onAddFiles,
  onRemoveFile,
  hint = '拖拽文件至此处，或点击选择',
}: {
  files: readonly LGUploadFileItem[];
  onAddFiles: (newFiles: LGUploadFileItem[]) => void;
  onRemoveFile: (id: string) => void;
  hint?: string;
}) {
  const { colors, config } = useLGTheme();
  const [over, setOver] = useState(false);

  const append = (fileList: FileList | null) => {
    if (!fileList || fileList.length === 0) return;
    const mapped: LGUploadFileItem[] = Array.from(fileList).map((f) => ({
      id: `${f.name}-${f.size}-${Date.now()}-${Math.random()}`,
      name: f.name,
      sizeText: f.size > 1024 * 1024 ? `${(f.size / 1024 / 1024).toFixed(1)} MB` : `${Math.max(1, Math.round(f.size / 1024))} KB`,
    }));
    onAddFiles(mapped);
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 8, width: '100%' }}>
      <label
        onDragOver={(e) => { e.preventDefault(); setOver(true); }}
        onDragLeave={() => setOver(false)}
        onDrop={(e) => {
          e.preventDefault();
          setOver(false);
          append(e.dataTransfer.files);
        }}
        style={{
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          gap: 6,
          padding: '20px 16px',
          borderRadius: scaledRadius(12, config),
          border: `1.5px dashed ${over ? colors.accent : 'color-mix(in srgb, var(--lg-border) 85%, transparent)'}`,
          background: over ? `color-mix(in srgb, ${colors.accent} 10%, transparent)` : 'rgba(var(--lg-window-base-rgb), 0.34)',
          cursor: 'pointer',
          transition: 'all 140ms ease',
        }}
      >
        <input type="file" multiple hidden onChange={(e) => append(e.target.files)} />
        <LGIcon name="upload" size={22} style={{ color: colors.accent }} />
        <span style={{ fontSize: 12.5, fontWeight: 550 }}>{hint}</span>
        <span className="lg-text-caption lg-subtle">支持多选上传预览（仅前端状态，不发往外部服务器）</span>
      </label>
      {files.length > 0 && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 5 }}>
          {files.map((f) => (
            <div key={f.id} className="lg-subtle-fill lg-row" style={{ padding: '6px 10px', justifyContent: 'space-between' }}>
              <span className="lg-row" style={{ gap: 6, minWidth: 0 }}>
                <LGIcon name="file" size={13} style={{ color: colors.accent }} />
                <span style={{ fontSize: 12.5, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{f.name}</span>
                <span className="lg-text-caption lg-subtle lg-tabular">{f.sizeText}</span>
              </span>
              <LGIconButton icon="close" label="移除" tooltip="" size={20} onClick={() => onRemoveFile(f.id)} />
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
