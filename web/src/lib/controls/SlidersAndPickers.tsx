import React, { useEffect, useRef, useState } from 'react';
import { useClickOutsideAndEscape } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { snappedSliderValue } from '../core/math.ts';
import { scaledRadius } from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGIconButton } from './Buttons.tsx';
import { LGInput, LGSearchField, LGTag } from './Inputs.tsx';

// MARK: - LGGlassSlider

export function LGGlassSlider({
  value,
  onChange,
  min = 0,
  max = 100,
  step = 1,
  startIcon,
  endIcon,
  tint,
  trackHeight = 5,
  knobSize = 16,
  showsValueBubble = true,
  formatValue,
  disabled = false,
}: {
  value: number;
  onChange: (next: number) => void;
  min?: number;
  max?: number;
  step?: number;
  startIcon?: string;
  endIcon?: string;
  tint?: string;
  trackHeight?: number;
  knobSize?: number;
  showsValueBubble?: boolean;
  formatValue?: (v: number) => string;
  disabled?: boolean;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const trackRef = useRef<HTMLDivElement | null>(null);
  const [dragging, setDragging] = useState(false);
  const [hovered, setHovered] = useState(false);

  const clamped = Math.min(max, Math.max(min, Number.isFinite(value) ? value : min));
  const frac = max > min ? (clamped - min) / (max - min) : 0;
  const engaged = (dragging || hovered) && !disabled;

  const updateFromClientX = (clientX: number) => {
    const rect = trackRef.current?.getBoundingClientRect();
    if (!rect) return;
    const usable = Math.max(1, rect.width - knobSize);
    const next = snappedSliderValue(clientX - rect.left, knobSize, usable, min, max, step);
    onChange(next);
  };

  const label = formatValue ? formatValue(clamped) : step >= 1 ? String(Math.round(clamped)) : clamped.toFixed(2);

  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 8, width: '100%', opacity: disabled ? 0.45 : 1 }}>
      {startIcon && <LGIcon name={startIcon} size={13} style={{ color: 'var(--lg-fg-muted)' }} />}
      <div
        ref={trackRef}
        role="slider"
        tabIndex={disabled ? -1 : 0}
        aria-valuemin={min}
        aria-valuemax={max}
        aria-valuenow={clamped}
        className="lg-slider-track lg-focusable"
        onPointerEnter={() => setHovered(true)}
        onPointerLeave={() => setHovered(false)}
        onPointerDown={(e) => {
          if (disabled) return;
          e.currentTarget.setPointerCapture(e.pointerId);
          setDragging(true);
          updateFromClientX(e.clientX);
        }}
        onPointerMove={(e) => {
          if (dragging && !disabled) updateFromClientX(e.clientX);
        }}
        onPointerUp={(e) => {
          setDragging(false);
          try {
            e.currentTarget.releasePointerCapture(e.pointerId);
          } catch {
            // ignore
          }
        }}
        onPointerCancel={(e) => {
          setDragging(false);
          try {
            e.currentTarget.releasePointerCapture(e.pointerId);
          } catch {
            // ignore
          }
        }}
        onKeyDown={(e) => {
          if (disabled) return;
          if (e.key === 'ArrowRight' || e.key === 'ArrowUp') {
            e.preventDefault();
            onChange(Math.min(max, Number((clamped + (step || 0.01)).toFixed(4))));
          } else if (e.key === 'ArrowLeft' || e.key === 'ArrowDown') {
            e.preventDefault();
            onChange(Math.max(min, Number((clamped - (step || 0.01)).toFixed(4))));
          }
        }}
        style={{
          height: Math.max(24, knobSize + 8),
          '--lg-slider-tint': resolvedTint,
        } as React.CSSProperties}
      >
        <div className="lg-slider-rail" style={{ height: trackHeight }} />
        <div
          className="lg-slider-fill"
          style={{
            height: trackHeight,
            width: `calc(${frac * 100}% - ${(frac - 0.5) * knobSize}px)`,
          }}
        />
        <div
          className="lg-slider-knob"
          data-active={engaged ? 'true' : 'false'}
          style={{
            width: knobSize,
            height: knobSize,
            left: `calc(${knobSize / 2}px + ${frac} * (100% - ${knobSize}px))`,
          }}
        >
          {showsValueBubble && engaged && <span className="lg-slider-bubble">{label}</span>}
        </div>
      </div>
      {endIcon && <LGIcon name={endIcon} size={13} style={{ color: 'var(--lg-fg-muted)' }} />}
    </div>
  );
}

export function LGThrottledSlider({
  value,
  onCommit,
  intervalMs = 80,
  ...rest
}: Omit<React.ComponentProps<typeof LGGlassSlider>, 'onChange'> & {
  onCommit: (next: number) => void;
  intervalMs?: number;
}) {
  const [local, setLocal] = useState(value);
  const timerRef = useRef<number | undefined>(undefined);
  useEffect(() => setLocal(value), [value]);
  useEffect(() => () => window.clearTimeout(timerRef.current), []);

  return (
    <LGGlassSlider
      {...rest}
      value={local}
      onChange={(next) => {
        setLocal(next);
        window.clearTimeout(timerRef.current);
        timerRef.current = window.setTimeout(() => onCommit(next), intervalMs);
      }}
    />
  );
}

// MARK: - LGRangeSlider

export function LGRangeSlider({
  lower,
  upper,
  onChange,
  min = 0,
  max = 100,
  step = 1,
  minSpan = 0,
  tint,
  formatValue = (v) => String(Math.round(v)),
}: {
  lower: number;
  upper: number;
  onChange: (next: [number, number]) => void;
  min?: number;
  max?: number;
  step?: number;
  minSpan?: number;
  tint?: string;
  formatValue?: (v: number) => string;
}) {
  const { colors } = useLGTheme();
  const trackRef = useRef<HTMLDivElement | null>(null);
  const [active, setActive] = useState<'lower' | 'upper' | null>(null);
  const resolvedTint = tint ?? colors.accent;
  const knobSize = 16;

  const span = Math.max(1e-6, max - min);
  const lowF = (lower - min) / span;
  const highF = (upper - min) / span;

  const apply = (clientX: number, thumb: 'lower' | 'upper') => {
    const rect = trackRef.current?.getBoundingClientRect();
    if (!rect) return;
    const usable = Math.max(1, rect.width - knobSize);
    const val = snappedSliderValue(clientX - rect.left, knobSize, usable, min, max, step);
    if (thumb === 'lower') {
      onChange([Math.min(upper - minSpan, Math.max(min, val)), upper]);
    } else {
      onChange([lower, Math.max(lower + minSpan, Math.min(max, val))]);
    }
  };

  return (
    <div
      ref={trackRef}
      className="lg-slider-track"
      style={{ height: 26, '--lg-slider-tint': resolvedTint } as React.CSSProperties}
      onPointerDown={(e) => {
        const rect = trackRef.current?.getBoundingClientRect();
        if (!rect) return;
        const val = snappedSliderValue(e.clientX - rect.left, knobSize, Math.max(1, rect.width - knobSize), min, max, step);
        const thumb = Math.abs(val - lower) <= Math.abs(val - upper) ? 'lower' : 'upper';
        setActive(thumb);
        e.currentTarget.setPointerCapture(e.pointerId);
        apply(e.clientX, thumb);
      }}
      onPointerMove={(e) => {
        if (active) apply(e.clientX, active);
      }}
      onPointerUp={(e) => {
        setActive(null);
        try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
      }}
      onPointerCancel={(e) => {
        setActive(null);
        try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
      }}
    >
      <div className="lg-slider-rail" style={{ height: 5 }} />
      <div
        className="lg-slider-fill"
        style={{
          height: 5,
          left: `calc(${knobSize / 2}px + ${lowF} * (100% - ${knobSize}px))`,
          width: `calc(${Math.max(0, highF - lowF)} * (100% - ${knobSize}px))`,
        }}
      />
      <div
        className="lg-slider-knob"
        data-active={active === 'lower' ? 'true' : 'false'}
        style={{ width: knobSize, height: knobSize, left: `calc(${knobSize / 2}px + ${lowF} * (100% - ${knobSize}px))` }}
      >
        {active === 'lower' && <span className="lg-slider-bubble">{formatValue(lower)}</span>}
      </div>
      <div
        className="lg-slider-knob"
        data-active={active === 'upper' ? 'true' : 'false'}
        style={{ width: knobSize, height: knobSize, left: `calc(${knobSize / 2}px + ${highF} * (100% - ${knobSize}px))` }}
      >
        {active === 'upper' && <span className="lg-slider-bubble">{formatValue(upper)}</span>}
      </div>
    </div>
  );
}

// MARK: - LGColorPickerPanel & LGColorPicker

export const LG_COLOR_PRESETS = [
  '#1F4577', '#5B86C0', '#1F8A80', '#5FC4B4', '#2A5A45', '#6FA07C',
  '#8A5A55', '#C98C86', '#7F4126', '#C26A3C', '#9A2E58', '#D2587A',
  '#6E589E', '#C47D99', '#3176A8', '#38824F', '#A26008', '#B33A42',
];

export function LGColorPickerPanel({
  value,
  onChange,
  presets = LG_COLOR_PRESETS,
}: {
  value: string;
  onChange: (hex: string) => void;
  presets?: readonly string[];
}) {
  const [hexDraft, setHexDraft] = useState(value);
  useEffect(() => setHexDraft(value), [value]);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 10, width: 236 }}>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(6, 1fr)', gap: 7 }}>
        {presets.map((hex) => {
          const active = hex.toLowerCase() === value.toLowerCase();
          return (
            <button
              key={hex}
              type="button"
              onClick={() => onChange(hex)}
              aria-label={`选择颜色 ${hex}`}
              className="lg-focusable"
              style={{
                width: 28,
                height: 28,
                borderRadius: 8,
                border: active ? '2px solid var(--lg-fg)' : '1px solid rgba(255,255,255,0.4)',
                background: hex,
                cursor: 'pointer',
                transform: active ? 'scale(1.1)' : 'scale(1)',
                transition: 'transform 120ms var(--lg-spring-ease)',
              }}
            />
          );
        })}
      </div>
      <div className="lg-row" style={{ gap: 8 }}>
        <input
          type="color"
          value={/^#[0-9a-fA-F]{6}$/.test(value) ? value : '#1F4577'}
          onChange={(e) => onChange(e.target.value.toUpperCase())}
          style={{ width: 32, height: 32, border: 'none', borderRadius: 8, padding: 0, cursor: 'pointer', background: 'transparent' }}
        />
        <LGInput
          value={hexDraft}
          onChange={(v) => {
            setHexDraft(v);
            if (/^#[0-9a-fA-F]{6}$/.test(v.trim())) onChange(v.trim().toUpperCase());
          }}
          placeholder="#1F4577"
          style={{ flex: 1 }}
        />
      </div>
    </div>
  );
}

export function LGColorPicker({
  value,
  onChange,
  presets,
}: {
  value: string;
  onChange: (hex: string) => void;
  presets?: readonly string[];
}) {
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  return (
    <div ref={wrapRef} style={{ position: 'relative', display: 'inline-block' }}>
      <button
        type="button"
        aria-haspopup="dialog"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-subtle-fill lg-focusable"
        style={{
          display: 'inline-flex',
          alignItems: 'center',
          gap: 8,
          height: 30,
          padding: '0 10px 0 6px',
          borderRadius: 999,
          cursor: 'pointer',
        }}
      >
        <span style={{ width: 18, height: 18, borderRadius: 6, background: value, border: '1px solid rgba(255,255,255,0.5)' }} />
        <span className="lg-text-code" style={{ fontSize: 11.5 }}>{value.toUpperCase()}</span>
      </button>
      {open && (
        <div
          className="lg-popover-glass"
          style={{ position: 'absolute', top: 'calc(100% + 8px)', left: 0, zIndex: 80, borderRadius: 16, padding: 12 }}
        >
          <LGColorPickerPanel value={value} onChange={(h) => { onChange(h); }} presets={presets} />
          <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 8 }}>
            <button type="button" className="lg-btn lg-btn--plain" style={{ height: 24, fontSize: 11.5 }} onClick={() => setOpen(false)}>
              完成
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

// MARK: - LGSelectField, LGMultiSelect, LGCascader, LGTreeSelect

export interface LGSelectOption<T extends string> {
  value: T;
  label: string;
  description?: string;
  icon?: string;
}

export function LGSelectField<T extends string>({
  options,
  value,
  onChange,
  placeholder = '请选择…',
  style,
}: {
  options: ReadonlyArray<LGSelectOption<T>>;
  value: T;
  onChange: (next: T) => void;
  placeholder?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  const current = options.find((o) => o.value === value);
  return (
    <div ref={wrapRef} style={{ position: 'relative', minWidth: 160, ...style }}>
      <button
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus"
        data-focused={open ? 'true' : 'false'}
        style={{ width: '100%', height: 32, cursor: 'pointer', justifyContent: 'space-between', borderRadius: scaledRadius(8, config) }}
      >
        <span className="lg-row" style={{ gap: 6, minWidth: 0 }}>
          {current?.icon && <LGIcon name={current.icon} size={13} />}
          <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
            {current?.label ?? placeholder}
          </span>
        </span>
        <LGIcon name="chevronUpDown" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
      </button>
      {open && (
        <div
          role="listbox"
          className="lg-popover-glass"
          style={{
            position: 'absolute',
            top: 'calc(100% + 6px)',
            left: 0,
            right: 0,
            zIndex: 80,
            borderRadius: 12,
            padding: 4,
            maxHeight: 240,
            overflowY: 'auto',
          }}
        >
          {options.map((opt) => {
            const active = opt.value === value;
            return (
              <button
                key={opt.value}
                type="button"
                role="option"
                aria-selected={active}
                className="lg-sidebar-item"
                data-selected={active ? 'true' : 'false'}
                onClick={() => {
                  onChange(opt.value);
                  setOpen(false);
                }}
              >
                {opt.icon && <LGIcon name={opt.icon} size={13} />}
                <span style={{ flex: 1 }}>{opt.label}</span>
                {active && <LGIcon name="check" size={13} style={{ color: colors.accent }} />}
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}

export function LGMultiSelect<T extends string>({
  options,
  values,
  onChange,
  placeholder = '选择多个选项…',
}: {
  options: ReadonlyArray<LGSelectOption<T>>;
  values: T[];
  onChange: (next: T[]) => void;
  placeholder?: string;
}) {
  const { colors, config } = useLGTheme();
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  return (
    <div ref={wrapRef} style={{ position: 'relative', minWidth: 220 }}>
      <div
        role="button"
        tabIndex={0}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus"
        data-focused={open ? 'true' : 'false'}
        style={{
          minHeight: 34,
          height: 'auto',
          padding: '4px 8px',
          flexWrap: 'wrap',
          gap: 5,
          cursor: 'pointer',
          borderRadius: scaledRadius(8, config),
        }}
      >
        {values.length === 0 ? (
          <span className="lg-subtle" style={{ flex: 1 }}>{placeholder}</span>
        ) : (
          <div className="lg-row-wrap" style={{ flex: 1, gap: 4 }}>
            {values.map((v) => {
              const opt = options.find((o) => o.value === v);
              return (
                <LGTag
                  key={v}
                  label={opt?.label ?? v}
                  onClose={() => onChange(values.filter((x) => x !== v))}
                />
              );
            })}
          </div>
        )}
        <LGIcon name="chevronDown" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
      </div>
      {open && (
        <div
          className="lg-popover-glass"
          style={{ position: 'absolute', top: 'calc(100% + 6px)', left: 0, right: 0, zIndex: 80, borderRadius: 12, padding: 4 }}
        >
          {options.map((opt) => {
            const checked = values.includes(opt.value);
            return (
              <button
                key={opt.value}
                type="button"
                className="lg-sidebar-item"
                data-selected={checked ? 'true' : 'false'}
                onClick={() =>
                  onChange(checked ? values.filter((x) => x !== opt.value) : [...values, opt.value])
                }
              >
                <span style={{ flex: 1 }}>{opt.label}</span>
                {checked && <LGIcon name="check" size={13} style={{ color: colors.accent }} />}
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}

export interface LGTreeNode {
  id: string;
  label: string;
  icon?: string;
  children?: LGTreeNode[];
}

export function LGTreeSelect({
  nodes,
  selectedID,
  onSelect,
  placeholder = '选择节点…',
}: {
  nodes: readonly LGTreeNode[];
  selectedID: string | null;
  onSelect: (id: string | null) => void;
  placeholder?: string;
}) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [expanded, setExpanded] = useState<Set<string>>(() => new Set(nodes.map((n) => n.id)));
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));

  const nodeMatches = (node: LGTreeNode, q: string): boolean => {
    if (!q) return true;
    if (node.label.toLowerCase().includes(q)) return true;
    return node.children?.some((child) => nodeMatches(child, q)) ?? false;
  };

  const findLabel = (list: readonly LGTreeNode[]): string | null => {
    for (const n of list) {
      if (n.id === selectedID) return n.label;
      if (n.children) {
        const sub = findLabel(n.children);
        if (sub) return sub;
      }
    }
    return null;
  };

  const renderNodes = (list: readonly LGTreeNode[], depth = 0): React.ReactNode =>
    list.map((node) => {
      const hasChildren = (node.children?.length ?? 0) > 0;
      const isExp = expanded.has(node.id);
      const q = query.trim().toLowerCase();
      if (!nodeMatches(node, q)) return null;
      return (
        <div key={node.id}>
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: 4,
              paddingLeft: depth * 16 + 6,
              paddingRight: 8,
              height: 29,
              borderRadius: 8,
              cursor: 'pointer',
              background: node.id === selectedID ? 'color-mix(in srgb, var(--lg-accent) 16%, transparent)' : 'transparent',
            }}
            onClick={() => {
              onSelect(node.id);
              setOpen(false);
            }}
          >
            {hasChildren ? (
              <button
                type="button"
                aria-label="展开或折叠"
                onClick={(e) => {
                  e.stopPropagation();
                  setExpanded((prev) => {
                    const next = new Set(prev);
                    if (next.has(node.id)) next.delete(node.id);
                    else next.add(node.id);
                    return next;
                  });
                }}
                style={{ border: 'none', background: 'none', padding: 2, cursor: 'pointer', display: 'inline-flex', color: 'var(--lg-fg-muted)' }}
              >
                <LGIcon name={isExp ? 'chevronDown' : 'chevronRight'} size={12} />
              </button>
            ) : (
              <span style={{ width: 16 }} />
            )}
            <LGIcon name={node.icon ?? (hasChildren ? 'cube' : 'file')} size={13} style={{ color: 'var(--lg-accent)' }} />
            <span style={{ fontSize: 12.5, fontWeight: node.id === selectedID ? 600 : 400 }}>{node.label}</span>
          </div>
          {hasChildren && isExp && renderNodes(node.children!, depth + 1)}
        </div>
      );
    });

  const label = findLabel(nodes);
  return (
    <div ref={wrapRef} style={{ position: 'relative', minWidth: 210 }}>
      <div
        role="button"
        tabIndex={0}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus"
        data-focused={open ? 'true' : 'false'}
        style={{ height: 32, cursor: 'pointer', justifyContent: 'space-between' }}
      >
        <span className="lg-row" style={{ gap: 6 }}>
          <LGIcon name="list" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
          <span className={label ? '' : 'lg-subtle'}>{label ?? placeholder}</span>
        </span>
        <span className="lg-row" style={{ gap: 2 }}>
          {selectedID && (
            <LGIconButton
              icon="close"
              label="清除"
              tooltip=""
              size={18}
              cornerRadius={999}
              onClick={(e) => {
                e.stopPropagation();
                onSelect(null);
              }}
            />
          )}
          <LGIcon name="chevronDown" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
        </span>
      </div>
      {open && (
        <div
          className="lg-popover-glass"
          style={{ position: 'absolute', top: 'calc(100% + 6px)', left: 0, width: 260, zIndex: 80, borderRadius: 14, padding: 8 }}
        >
          <LGSearchField value={query} onChange={setQuery} placeholder="筛选节点…" compact style={{ marginBottom: 6 }} />
          <div style={{ maxHeight: 220, overflowY: 'auto' }}>{renderNodes(nodes)}</div>
        </div>
      )}
    </div>
  );
}

export function LGCascader({
  nodes,
  path,
  onChange,
  placeholder = '请选择分类路径',
}: {
  nodes: readonly LGTreeNode[];
  path: string[];
  onChange: (nextPath: string[]) => void;
  placeholder?: string;
}) {
  const [open, setOpen] = useState(false);
  const [col0, setCol0] = useState<string | null>(path[0] ?? nodes[0]?.id ?? null);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  const level1 = nodes.find((n) => n.id === col0)?.children ?? [];
  const label = path
    .map((id, i) => {
      if (i === 0) return nodes.find((n) => n.id === id)?.label ?? id;
      const parent = nodes.find((n) => n.id === path[0]);
      return parent?.children?.find((c) => c.id === id)?.label ?? id;
    })
    .join(' / ');

  return (
    <div ref={wrapRef} style={{ position: 'relative', minWidth: 210 }}>
      <button
        type="button"
        aria-haspopup="dialog"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-input-shell lg-input-focus"
        data-focused={open ? 'true' : 'false'}
        style={{ width: '100%', height: 32, cursor: 'pointer', justifyContent: 'space-between' }}
      >
        <span className={label ? '' : 'lg-subtle'}>{label || placeholder}</span>
        <LGIcon name="chevronDown" size={13} style={{ color: 'var(--lg-fg-muted)' }} />
      </button>
      {open && (
        <div
          className="lg-popover-glass"
          style={{ position: 'absolute', top: 'calc(100% + 6px)', left: 0, zIndex: 80, borderRadius: 14, padding: 6, display: 'flex', gap: 6 }}
        >
          <div style={{ width: 130, display: 'flex', flexDirection: 'column', gap: 2 }}>
            {nodes.map((n) => (
              <button
                key={n.id}
                type="button"
                className="lg-sidebar-item"
                data-selected={col0 === n.id ? 'true' : 'false'}
                onClick={() => {
                  setCol0(n.id);
                  if (!n.children?.length) {
                    onChange([n.id]);
                    setOpen(false);
                  }
                }}
              >
                <span style={{ flex: 1 }}>{n.label}</span>
                {n.children?.length ? <LGIcon name="chevronRight" size={12} /> : null}
              </button>
            ))}
          </div>
          {level1.length > 0 && (
            <>
              <div className="lg-soft-vdivider" />
              <div style={{ width: 130, display: 'flex', flexDirection: 'column', gap: 2 }}>
                {level1.map((c) => (
                  <button
                    key={c.id}
                    type="button"
                    className="lg-sidebar-item"
                    data-selected={path[1] === c.id ? 'true' : 'false'}
                    onClick={() => {
                      onChange([col0!, c.id]);
                      setOpen(false);
                    }}
                  >
                    {c.label}
                  </button>
                ))}
              </div>
            </>
          )}
        </div>
      )}
    </div>
  );
}
