import React, { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { stepSegmentedValue } from '../core/math.ts';
import {
  LGControlMetrics,
  resolveControlHeight,
  resolveCornerRadius,
  scaledRadius,
  type LGControlSize,
} from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGIconButton } from './Buttons.tsx';

// MARK: - LGSwitch

export function LGSwitch({
  checked,
  onChange,
  size,
  tint,
  disabled = false,
  label,
  trackWidth,
  trackHeight,
  className = '',
  style,
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  size?: LGControlSize;
  tint?: string;
  disabled?: boolean;
  label?: string;
  trackWidth?: number;
  trackHeight?: number;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const defaultH = usesDynamicGlass
    ? (resolvedSize === 'small' ? 22 : resolvedSize === 'large' ? 30 : 26)
    : (resolvedSize === 'small' ? 18 : resolvedSize === 'large' ? 26 : 22);
  const h = trackHeight ?? (overrides.controlHeight ? Math.max(18, Math.min(36, overrides.controlHeight)) : defaultH);
  const defaultW = usesDynamicGlass
    ? (resolvedSize === 'small' ? 42 : resolvedSize === 'large' ? 56 : 48)
    : (resolvedSize === 'small' ? 32 : resolvedSize === 'large' ? 44 : 38);
  const w = trackWidth ?? (trackHeight || overrides.controlHeight ? Math.round(h * (usesDynamicGlass ? 1.85 : 1.72)) : defaultW);
  const thumbH = h - 4;
  const thumbW = usesDynamicGlass ? Math.min(w - 6, Math.max(thumbH, Math.round(w * 0.56))) : thumbH;
  const travel = w - thumbW - 4;
  const resolvedTint = tint ?? overrides.tint;

  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      disabled={disabled}
      onClick={() => onChange(!checked)}
      className={`lg-switch lg-focusable ${className}`}
      data-on={checked ? 'true' : 'false'}
      style={{
        width: w,
        height: h,
        opacity: disabled ? 0.48 : 1,
        ...(overrides.cornerRadius !== undefined ? { borderRadius: overrides.cornerRadius } : undefined),
        ...(resolvedTint ? ({ '--lg-switch-tint': resolvedTint } as React.CSSProperties) : undefined),
        ...style,
      }}
    >
      <span
        className="lg-switch-thumb"
        style={{
          width: thumbW,
          height: thumbH,
          transform: `translateX(${checked ? travel : 0}px)`,
        }}
      />
    </button>
  );
}

// MARK: - LGCheckbox & LGCheckboxGroup

export function LGCheckbox({
  checked,
  onChange,
  label,
  shape = 'rounded',
  size,
  tint,
  disabled = false,
  className = '',
  style,
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  label?: React.ReactNode;
  shape?: 'rounded' | 'circle';
  size?: LGControlSize;
  tint?: string;
  disabled?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config, isDark, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const dim = resolvedSize === 'small' ? 16 : resolvedSize === 'large' ? 21 : 18;
  const r =
    shape === 'circle'
      ? 999
      : overrides.cornerRadius !== undefined
        ? Math.min(dim / 2, Math.max(0, overrides.cornerRadius))
        : scaledRadius(5, config);
  return (
    <label
      className={`lg-checkbox-label ${className}`}
      data-disabled={disabled ? 'true' : 'false'}
      style={{
        cursor: disabled ? 'not-allowed' : 'pointer',
        opacity: disabled ? 0.5 : 1,
        userSelect: 'none',
        ...({ '--lg-control-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      <button
        type="button"
        role="checkbox"
        aria-checked={checked}
        disabled={disabled}
        onClick={() => onChange(!checked)}
        className="lg-checkbox-box lg-focusable"
        data-checked={checked ? 'true' : 'false'}
        style={{
          width: dim,
          height: dim,
          padding: 0,
          borderRadius: r,
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          border: checked
            ? 'none'
            : (usesDynamicGlass
                ? `0.8px solid ${isDark ? 'rgba(255, 255, 255, 0.28)' : 'rgba(255, 255, 255, 0.78)'}`
                : '1px solid color-mix(in srgb, var(--lg-fg) 24%, transparent)'),
          background: checked
            ? (usesDynamicGlass
                ? `linear-gradient(to bottom, color-mix(in srgb, ${resolvedTint} 88%, #ffffff), ${resolvedTint})`
                : resolvedTint)
            : (usesDynamicGlass
                ? (isDark ? 'rgba(255, 255, 255, 0.08)' : 'rgba(255, 255, 255, 0.46)')
                : 'rgba(var(--lg-window-base-rgb), 0.55)'),
          boxShadow: checked && usesDynamicGlass
            ? `inset 0 0.75px 0 rgba(255, 255, 255, 0.42), 0 1.5px 6px color-mix(in srgb, ${resolvedTint} 30%, transparent)`
            : (usesDynamicGlass ? `inset 0 0.5px 0 ${isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.80)'}` : undefined),
          color: '#FFFFFF',
          transition: 'all 140ms var(--lg-spring-ease)',
          cursor: disabled ? 'not-allowed' : 'pointer',
        }}
      >
        {checked && <LGIcon name="check" size={dim - 5} strokeWidth={2.6} />}
      </button>
      {label !== undefined && <span style={{ fontSize: 13 * config.fontScale }}>{label}</span>}
    </label>
  );
}

export function LGCheckboxGroup<T extends string>({
  options,
  value,
  onChange,
  direction = 'row',
  tint,
  className = '',
  style,
}: {
  options: ReadonlyArray<{ value: T; label: string; disabled?: boolean }>;
  value: T[];
  onChange: (next: T[]) => void;
  direction?: 'row' | 'column';
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  return (
    <div className={className} style={{ display: 'flex', flexDirection: direction, flexWrap: 'wrap', gap: 10, ...style }}>
      {options.map((opt) => (
        <LGCheckbox
          key={opt.value}
          label={opt.label}
          tint={tint}
          disabled={opt.disabled}
          checked={value.includes(opt.value)}
          onChange={(on) =>
            onChange(on ? [...value, opt.value] : value.filter((v) => v !== opt.value))
          }
        />
      ))}
    </div>
  );
}

// MARK: - LGRadioGroup

export function LGRadioGroup<T extends string>({
  options,
  value,
  onChange,
  direction = 'row',
  tint,
  size,
  className = '',
  style,
}: {
  options: ReadonlyArray<{ value: T; label: string; disabled?: boolean }>;
  value: T;
  onChange: (next: T) => void;
  direction?: 'row' | 'column';
  tint?: string;
  size?: LGControlSize;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config, isDark, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const dim = resolvedSize === 'small' ? 15 : resolvedSize === 'large' ? 20 : 17;
  const dotDim = Math.round(dim * 0.5);
  return (
    <div
      role="radiogroup"
      className={className}
      style={{
        display: 'flex',
        flexDirection: direction,
        flexWrap: 'wrap',
        gap: 10,
        ...({ '--lg-control-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      {options.map((opt) => {
        const selected = opt.value === value;
        return (
          <label
            key={opt.value}
            className="lg-radio-label"
            data-disabled={opt.disabled ? 'true' : 'false'}
            style={{
              cursor: opt.disabled ? 'not-allowed' : 'pointer',
              opacity: opt.disabled ? 0.45 : 1,
              userSelect: 'none',
            }}
          >
            <button
              type="button"
              role="radio"
              aria-checked={selected}
              disabled={opt.disabled}
              onClick={() => onChange(opt.value)}
              className="lg-radio-circle lg-focusable"
              data-checked={selected ? 'true' : 'false'}
              style={{
                width: dim,
                height: dim,
                borderRadius: '50%',
                padding: 0,
                display: 'inline-flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: usesDynamicGlass
                  ? (isDark ? 'rgba(255, 255, 255, 0.08)' : 'rgba(255, 255, 255, 0.46)')
                  : 'rgba(var(--lg-window-base-rgb), 0.55)',
                border: selected
                  ? `1.4px solid ${usesDynamicGlass ? `color-mix(in srgb, ${resolvedTint} 80%, rgba(255, 255, 255, 0.4))` : resolvedTint}`
                  : (usesDynamicGlass
                      ? `0.85px solid ${isDark ? 'rgba(255, 255, 255, 0.28)' : 'rgba(255, 255, 255, 0.78)'}`
                      : '1px solid color-mix(in srgb, var(--lg-fg) 24%, transparent)'),
                boxShadow: selected && usesDynamicGlass
                  ? `0 0 8px color-mix(in srgb, ${resolvedTint} 26%, transparent)`
                  : (usesDynamicGlass ? `inset 0 0.5px 0 ${isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.80)'}` : undefined),
                transition: 'border-color 140ms ease, box-shadow 140ms ease, filter 140ms ease',
                cursor: opt.disabled ? 'not-allowed' : 'pointer',
              }}
            >
              {selected && (
                <span
                  style={{
                    width: dotDim,
                    height: dotDim,
                    borderRadius: '50%',
                    background: resolvedTint,
                  }}
                />
              )}
            </button>
            <span style={{ fontSize: 13 * config.fontScale }}>{opt.label}</span>
          </label>
        );
      })}
    </div>
  );
}

// MARK: - LGSegmentedControl / LGSegmentedTabs / LGToggleButton / LGToggleGroup

export interface LGSegmentedOption<T extends string> {
  value: T;
  label: string;
  icon?: string;
  isDisabled?: boolean;
}

export function LGSegmentedControl<T extends string>({
  options,
  value,
  onChange,
  size,
  tint,
  cornerRadius,
  chrome = true,
  className = '',
  style,
}: {
  options: ReadonlyArray<LGSegmentedOption<T>>;
  value: T;
  onChange: (next: T) => void;
  size?: LGControlSize;
  tint?: string;
  cornerRadius?: number;
  chrome?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const baseH = resolvedSize === 'small' ? 24 : resolvedSize === 'large' ? 34 : 28;
  const h = overrides.controlHeight ? Math.max(20, overrides.controlHeight - 6) : baseH;
  const resolvedTint = tint ?? overrides.tint;
  const shellRadius = cornerRadius ?? overrides.cornerRadius ?? (usesDynamicGlass ? 999 : scaledRadius(10, config));
  const itemRadius = shellRadius === 999 ? 999 : Math.max(4, shellRadius - 3);

  const containerRef = useRef<HTMLDivElement | null>(null);
  const itemRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const animatedRef = useRef(false);
  const [thumb, setThumb] = useState<{ left: number; top: number; width: number; height: number; ready: boolean; animated: boolean }>({
    left: 0,
    top: 3,
    width: 0,
    height: h,
    ready: false,
    animated: false,
  });

  const activeIdx = options.findIndex((o) => o.value === value);

  const measure = useCallback(() => {
    const activeEl = activeIdx >= 0 ? itemRefs.current[activeIdx] : null;
    if (!activeEl) {
      setThumb((prev) => (prev.ready ? { ...prev, ready: false } : prev));
      return;
    }
    const left = activeEl.offsetLeft;
    const top = activeEl.offsetTop;
    const width = activeEl.offsetWidth;
    const height = activeEl.offsetHeight;
    if (width <= 0) return;
    const shouldAnimate = animatedRef.current;
    animatedRef.current = true;
    setThumb((prev) => {
      if (
        prev.ready &&
        prev.left === left &&
        prev.top === top &&
        prev.width === width &&
        prev.height === height &&
        prev.animated === shouldAnimate
      ) {
        return prev;
      }
      return { left, top, width, height, ready: true, animated: shouldAnimate };
    });
  }, [activeIdx]);

  useLayoutEffect(() => {
    measure();
  }, [measure, options, h, config.fontScale]);

  useEffect(() => {
    const container = containerRef.current;
    if (!container || typeof ResizeObserver === 'undefined') return;
    const ro = new ResizeObserver(() => measure());
    ro.observe(container);
    return () => ro.disconnect();
  }, [measure]);

  return (
    <div
      ref={containerRef}
      role="tablist"
      className={`lg-segmented ${chrome && usesDynamicGlass ? 'lg-floating-glass' : ''} ${className}`}
      data-tone="chrome"
      data-chrome={chrome ? 'true' : 'false'}
      data-has-thumb={thumb.ready ? 'true' : 'false'}
      onKeyDown={(e) => {
        if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
          const next = stepSegmentedValue(value, e.key === 'ArrowRight' ? 1 : -1, options);
          if (next !== null) {
            e.preventDefault();
            onChange(next);
          }
        }
      }}
      style={{
        borderRadius: shellRadius,
        background: !usesDynamicGlass
          ? 'color-mix(in srgb, var(--lg-selection-fill) 62%, transparent)'
          : (!chrome ? 'rgba(255, 255, 255, 0.16)' : undefined),
        border: !usesDynamicGlass
          ? '0.6px solid color-mix(in srgb, var(--lg-border) 75%, transparent)'
          : (!chrome ? '0.6px solid rgba(255, 255, 255, 0.45)' : undefined),
        ...(resolvedTint ? ({ '--lg-seg-tint': resolvedTint } as React.CSSProperties) : undefined),
        ...style,
      }}
    >
      {thumb.ready && (
        <span
          aria-hidden="true"
          className="lg-segmented-thumb"
          data-animated={thumb.animated ? 'true' : 'false'}
          style={{
            width: thumb.width,
            height: thumb.height,
            borderRadius: itemRadius,
            transform: `translate3d(${thumb.left}px, ${thumb.top}px, 0)`,
          }}
        />
      )}
      {options.map((opt, idx) => {
        const active = opt.value === value;
        return (
          <button
            key={opt.value}
            ref={(el) => {
              itemRefs.current[idx] = el;
            }}
            type="button"
            role="tab"
            aria-selected={active}
            disabled={opt.isDisabled}
            onClick={() => onChange(opt.value)}
            className="lg-segmented-item lg-focusable"
            data-active={active ? 'true' : 'false'}
            style={{
              height: h,
              borderRadius: itemRadius,
            }}
          >
            {opt.icon && <LGIcon name={opt.icon} size={13} />}
            <span>{opt.label}</span>
          </button>
        );
      })}
    </div>
  );
}

export function LGSegmentedTabs(props: {
  items: ReadonlyArray<{ id: string; title: string; systemImage?: string }>;
  selectedID: string;
  onSelect: (id: string) => void;
  size?: LGControlSize;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  return (
    <LGSegmentedControl
      options={props.items.map((it) => ({ value: it.id, label: it.title, icon: it.systemImage }))}
      value={props.selectedID}
      onChange={props.onSelect}
      size={props.size}
      tint={props.tint}
      className={props.className}
      style={props.style}
    />
  );
}

export function LGToggleButton({
  pressed,
  onChange,
  label,
  icon,
  tint,
  size,
  className = '',
  style,
}: {
  pressed: boolean;
  onChange: (next: boolean) => void;
  label: string;
  icon?: string;
  tint?: string;
  size?: LGControlSize;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const baseH = resolvedSize === 'small' ? 26 : resolvedSize === 'large' ? 36 : 30;
  const h = resolveControlHeight(undefined, overrides, baseH);
  const r = resolveCornerRadius(undefined, overrides, 8, config);
  return (
    <button
      type="button"
      aria-pressed={pressed}
      onClick={() => onChange(!pressed)}
      className={`lg-btn lg-toggle-btn lg-focusable ${className}`}
      style={{
        height: h,
        padding: '0 12px',
        borderRadius: r,
        fontSize: 12.5 * config.fontScale,
        ...({ '--lg-toggle-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      {icon && <LGIcon name={icon} size={13} />}
      <span>{label}</span>
    </button>
  );
}

export function LGToggleGroup<T extends string>({
  options,
  values,
  onChange,
  multiple = true,
  tint,
  className = '',
  style,
}: {
  options: ReadonlyArray<{ value: T; label: string; icon?: string }>;
  values: T[];
  onChange: (next: T[]) => void;
  multiple?: boolean;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  return (
    <div className={`lg-row-wrap ${className}`} style={{ gap: 6, ...style }}>
      {options.map((opt) => {
        const active = values.includes(opt.value);
        return (
          <LGToggleButton
            key={opt.value}
            label={opt.label}
            icon={opt.icon}
            tint={tint}
            pressed={active}
            onChange={(on) => {
              if (!multiple) {
                onChange(on ? [opt.value] : []);
              } else {
                onChange(on ? [...values, opt.value] : values.filter((v) => v !== opt.value));
              }
            }}
          />
        );
      })}
    </div>
  );
}

// MARK: - LGStepper & LGInputNumber

export function LGStepper({
  value,
  onChange,
  min = 0,
  max = 100,
  step = 1,
  unit = '',
  tint,
  height,
  size,
  className = '',
  style,
}: {
  value: number;
  onChange: (next: number) => void;
  min?: number;
  max?: number;
  step?: number;
  unit?: string;
  tint?: string;
  height?: number;
  size?: LGControlSize;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const baseH = resolvedSize === 'small' ? 26 : resolvedSize === 'large' ? 36 : 30;
  const h = resolveControlHeight(height, overrides, baseH);
  const resolvedTint = tint ?? overrides.tint;
  const btnSize = Math.max(18, h - 6);
  return (
    <div
      className={`lg-subtle-fill ${className}`}
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 4,
        height: h,
        padding: '0 4px',
        borderRadius: overrides.cornerRadius ?? 999,
        ...style,
      }}
    >
      <LGIconButton
        icon="minus"
        label="减少"
        tooltip=""
        size={btnSize}
        tint={resolvedTint}
        cornerRadius={999}
        disabled={value <= min}
        onClick={() => onChange(Math.max(min, Number((value - step).toFixed(4))))}
      />
      <span
        className="lg-tabular"
        style={{ minWidth: 44, textAlign: 'center', fontSize: 12 * config.fontScale, fontWeight: 550 }}
      >
        {value}{unit}
      </span>
      <LGIconButton
        icon="plus"
        label="增加"
        tooltip=""
        size={btnSize}
        tint={resolvedTint}
        cornerRadius={999}
        disabled={value >= max}
        onClick={() => onChange(Math.min(max, Number((value + step).toFixed(4))))}
      />
    </div>
  );
}

export function LGInputNumber({
  value,
  onChange,
  min = 0,
  max = 9999,
  step = 1,
  placeholder = '0',
  size,
  tint,
  className = '',
  style,
}: {
  value: number;
  onChange: (next: number) => void;
  min?: number;
  max?: number;
  step?: number;
  placeholder?: string;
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
  const btnSize = Math.max(18, h - 10);
  return (
    <div
      className={`lg-input-shell lg-input-focus ${className}`}
      style={{ width: 132, height: h, borderRadius: r, padding: '0 6px', ...style }}
    >
      <LGIconButton
        icon="minus"
        label="减少"
        tooltip=""
        size={btnSize}
        tint={resolvedTint}
        disabled={value <= min}
        onClick={() => onChange(Math.max(min, Number((value - step).toFixed(4))))}
      />
      <input
        type="number"
        className="lg-input-el lg-tabular"
        style={{ textAlign: 'center', fontSize: metrics.fontSize * config.fontScale }}
        value={value}
        min={min}
        max={max}
        step={step}
        placeholder={placeholder}
        onChange={(e) => {
          const parsed = Number(e.target.value);
          if (Number.isFinite(parsed)) onChange(Math.min(max, Math.max(min, parsed)));
        }}
      />
      <LGIconButton
        icon="plus"
        label="增加"
        tooltip=""
        size={btnSize}
        tint={resolvedTint}
        disabled={value >= max}
        onClick={() => onChange(Math.min(max, Number((value + step).toFixed(4))))}
      />
    </div>
  );
}

// MARK: - LGRatingBar (half-star hover + capsule glass option, cached rect + rAF coalescing)

export function LGRatingBar({
  value,
  onChange,
  max = 5,
  allowsHalf = true,
  showsScore = true,
  variant,
  style = 'capsule',
  starSize = 16,
  tint,
  readOnly = false,
  className = '',
}: {
  value: number | null;
  onChange?: (next: number | null) => void;
  max?: number;
  allowsHalf?: boolean;
  showsScore?: boolean;
  variant?: 'capsule' | 'plain';
  style?: 'capsule' | 'plain' | React.CSSProperties;
  starSize?: number;
  tint?: string;
  readOnly?: boolean;
  className?: string;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const [hovered, setHovered] = useState<number | null>(null);
  const activeColor = tint ?? overrides.tint ?? colors.highlight;
  const shown = hovered ?? value ?? 0;

  const resolvedVariant: 'capsule' | 'plain' =
    variant ?? (typeof style === 'string' ? style : 'capsule');
  const inlineStyle: React.CSSProperties | undefined =
    typeof style === 'object' ? style : undefined;
  const h = resolveControlHeight(undefined, overrides, 30);

  const cachedStarRectRef = useRef<{ star: number; left: number; width: number } | null>(null);
  const pendingMoveRef = useRef<{ star: number; clientX: number } | null>(null);
  const rafRef = useRef<number | null>(null);
  const lastHoveredRef = useRef<number | null>(null);

  useEffect(
    () => () => {
      if (rafRef.current !== null) window.cancelAnimationFrame(rafRef.current);
    },
    []
  );

  const cancelHoverRaf = () => {
    if (rafRef.current !== null) {
      window.cancelAnimationFrame(rafRef.current);
      rafRef.current = null;
    }
    pendingMoveRef.current = null;
  };

  const computeStarValue = (star: number, clientX: number, fallbackEl?: HTMLElement): number => {
    const cached = cachedStarRectRef.current;
    const rect =
      cached && cached.star === star
        ? cached
        : fallbackEl
          ? fallbackEl.getBoundingClientRect()
          : null;
    if (!rect) return star;
    const isLeft = allowsHalf && clientX - rect.left < rect.width / 2;
    return isLeft ? star - 0.5 : star;
  };

  const row = (
    <div
      className={resolvedVariant === 'plain' ? className : undefined}
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 3,
        ...(resolvedVariant === 'plain' ? inlineStyle : undefined),
      }}
      onPointerLeave={() => {
        cancelHoverRaf();
        cachedStarRectRef.current = null;
        if (lastHoveredRef.current !== null) {
          lastHoveredRef.current = null;
          setHovered(null);
        }
      }}
    >
      {Array.from({ length: max }).map((_, idx) => {
        const star = idx + 1;
        const isFull = shown >= star;
        const isHalf = !isFull && allowsHalf && shown >= star - 0.5;
        return (
          <button
            key={star}
            type="button"
            disabled={readOnly}
            aria-label={`${star} 星`}
            className="lg-focusable"
            onPointerEnter={(e) => {
              if (readOnly) return;
              const r = e.currentTarget.getBoundingClientRect();
              cachedStarRectRef.current = { star, left: r.left, width: r.width };
              const next = computeStarValue(star, e.clientX);
              if (next !== lastHoveredRef.current) {
                lastHoveredRef.current = next;
                setHovered(next);
              }
            }}
            onPointerMove={(e) => {
              if (readOnly) return;
              if (!cachedStarRectRef.current || cachedStarRectRef.current.star !== star) {
                const r = e.currentTarget.getBoundingClientRect();
                cachedStarRectRef.current = { star, left: r.left, width: r.width };
              }
              pendingMoveRef.current = { star, clientX: e.clientX };
              if (rafRef.current === null) {
                rafRef.current = window.requestAnimationFrame(() => {
                  rafRef.current = null;
                  const move = pendingMoveRef.current;
                  if (!move) return;
                  const next = computeStarValue(move.star, move.clientX);
                  if (next !== lastHoveredRef.current) {
                    lastHoveredRef.current = next;
                    setHovered(next);
                  }
                });
              }
            }}
            onClick={(e) => {
              if (readOnly || !onChange) return;
              const picked = computeStarValue(star, e.clientX, e.currentTarget);
              onChange(value === picked ? null : picked);
            }}
            style={{
              background: 'none',
              border: 'none',
              padding: 2,
              cursor: readOnly ? 'default' : 'pointer',
              display: 'inline-flex',
              color: isFull || isHalf ? activeColor : 'color-mix(in srgb, var(--lg-fg) 26%, transparent)',
              transform: hovered !== null && (isFull || isHalf) ? 'scale(1.12)' : 'scale(1)',
              transition: 'transform 120ms var(--lg-spring-ease), color 120ms ease',
            }}
          >
            <LGIcon name={isHalf ? 'starHalf' : 'star'} size={starSize} filled={isFull} />
          </button>
        );
      })}
      {showsScore && (value !== null || hovered !== null) && (
        <>
          <span
            aria-hidden="true"
            style={{
              width: 0.5,
              height: starSize,
              margin: '0 5px',
              background: 'color-mix(in srgb, var(--lg-border) 80%, transparent)',
            }}
          />
          <span
            className="lg-tabular"
            style={{
              minWidth: 24,
              textAlign: 'right',
              fontSize: 12 * config.fontScale,
              fontWeight: 550,
              color: hovered !== null ? activeColor : 'var(--lg-fg)',
            }}
          >
            {shown.toFixed(1)}
          </span>
        </>
      )}
    </div>
  );

  if (resolvedVariant === 'plain') return row;
  return (
    <div
      className={`lg-subtle-fill ${className}`}
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        height: h,
        padding: '0 10px',
        borderRadius: overrides.cornerRadius ?? 999,
        ...inlineStyle,
      }}
    >
      {row}
    </div>
  );
}
