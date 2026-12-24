import React, { useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { stepSegmentedValue } from '../core/math.ts';
import { resolveControlHeight, scaledRadius, type LGControlSize } from '../core/spec.ts';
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
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  size?: LGControlSize;
  tint?: string;
  disabled?: boolean;
  label?: string;
  trackWidth?: number;
  trackHeight?: number;
}) {
  const { usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const w = trackWidth ?? (usesDynamicGlass ? (resolvedSize === 'small' ? 42 : resolvedSize === 'large' ? 56 : 48) : resolvedSize === 'small' ? 32 : resolvedSize === 'large' ? 44 : 38);
  const h = trackHeight ?? (usesDynamicGlass ? (resolvedSize === 'small' ? 22 : resolvedSize === 'large' ? 30 : 26) : resolvedSize === 'small' ? 18 : resolvedSize === 'large' ? 26 : 22);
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
      className="lg-switch lg-focusable"
      data-on={checked ? 'true' : 'false'}
      style={{
        width: w,
        height: h,
        opacity: disabled ? 0.48 : 1,
        ...(resolvedTint ? ({ '--lg-switch-tint': resolvedTint } as React.CSSProperties) : undefined),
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
  size = 'regular',
  tint,
  disabled = false,
}: {
  checked: boolean;
  onChange: (next: boolean) => void;
  label?: React.ReactNode;
  shape?: 'rounded' | 'circle';
  size?: LGControlSize;
  tint?: string;
  disabled?: boolean;
}) {
  const { colors, config, isDark, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const dim = size === 'small' ? 16 : size === 'large' ? 21 : 18;
  const r = shape === 'circle' ? 999 : scaledRadius(5, config);
  return (
    <label
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 8,
        cursor: disabled ? 'not-allowed' : 'pointer',
        opacity: disabled ? 0.5 : 1,
        userSelect: 'none',
      }}
    >
      <button
        type="button"
        role="checkbox"
        aria-checked={checked}
        disabled={disabled}
        onClick={() => onChange(!checked)}
        className="lg-focusable"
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
}: {
  options: ReadonlyArray<{ value: T; label: string; disabled?: boolean }>;
  value: T[];
  onChange: (next: T[]) => void;
  direction?: 'row' | 'column';
  tint?: string;
}) {
  return (
    <div style={{ display: 'flex', flexDirection: direction, flexWrap: 'wrap', gap: 12 }}>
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
}: {
  options: ReadonlyArray<{ value: T; label: string; disabled?: boolean }>;
  value: T;
  onChange: (next: T) => void;
  direction?: 'row' | 'column';
  tint?: string;
}) {
  const { colors, config, isDark, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  return (
    <div role="radiogroup" style={{ display: 'flex', flexDirection: direction, flexWrap: 'wrap', gap: 12 }}>
      {options.map((opt) => {
        const selected = opt.value === value;
        return (
          <label
            key={opt.value}
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 7,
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
              className="lg-focusable"
              style={{
                width: 17,
                height: 17,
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
                cursor: 'pointer',
              }}
            >
              {selected && (
                <span
                  style={{
                    width: 8.5,
                    height: 8.5,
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
  size = 'regular',
  tint,
  cornerRadius,
  chrome = true,
}: {
  options: ReadonlyArray<LGSegmentedOption<T>>;
  value: T;
  onChange: (next: T) => void;
  size?: LGControlSize;
  tint?: string;
  cornerRadius?: number;
  chrome?: boolean;
}) {
  const { config, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = overrides.controlSize ?? size;
  const h = resolvedSize === 'small' ? 24 : resolvedSize === 'large' ? 34 : 28;
  const resolvedTint = tint ?? overrides.tint;
  const shellRadius = cornerRadius ?? overrides.cornerRadius ?? (usesDynamicGlass ? 999 : scaledRadius(10, config));

  return (
    <div
      role="tablist"
      className={`lg-segmented ${chrome && usesDynamicGlass ? 'lg-floating-glass' : ''}`}
      data-tone="chrome"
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
      }}
    >
      {options.map((opt) => {
        const active = opt.value === value;
        return (
          <button
            key={opt.value}
            type="button"
            role="tab"
            aria-selected={active}
            disabled={opt.isDisabled}
            onClick={() => onChange(opt.value)}
            className="lg-segmented-item lg-focusable"
            data-active={active ? 'true' : 'false'}
            style={{
              height: h,
              borderRadius: shellRadius === 999 ? 999 : Math.max(4, shellRadius - 3),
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
}) {
  return (
    <LGSegmentedControl
      options={props.items.map((it) => ({ value: it.id, label: it.title, icon: it.systemImage }))}
      value={props.selectedID}
      onChange={props.onSelect}
      size={props.size}
      tint={props.tint}
    />
  );
}

export function LGToggleButton({
  pressed,
  onChange,
  label,
  icon,
  tint,
  size = 'regular',
}: {
  pressed: boolean;
  onChange: (next: boolean) => void;
  label: string;
  icon?: string;
  tint?: string;
  size?: LGControlSize;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const h = size === 'small' ? 26 : size === 'large' ? 36 : 30;
  return (
    <button
      type="button"
      aria-pressed={pressed}
      onClick={() => onChange(!pressed)}
      className="lg-btn lg-focusable"
      style={{
        height: h,
        padding: '0 12px',
        borderRadius: scaledRadius(8, config),
        background: pressed ? `color-mix(in srgb, ${resolvedTint} 20%, transparent)` : 'rgba(var(--lg-window-base-rgb), 0.45)',
        border: pressed
          ? `0.8px solid color-mix(in srgb, ${resolvedTint} 55%, transparent)`
          : '0.6px solid color-mix(in srgb, var(--lg-border) 72%, transparent)',
        color: pressed ? resolvedTint : 'var(--lg-fg)',
        fontSize: 12.5 * config.fontScale,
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
}: {
  options: ReadonlyArray<{ value: T; label: string; icon?: string }>;
  values: T[];
  onChange: (next: T[]) => void;
  multiple?: boolean;
  tint?: string;
}) {
  return (
    <div className="lg-row-wrap" style={{ gap: 6 }}>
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
}: {
  value: number;
  onChange: (next: number) => void;
  min?: number;
  max?: number;
  step?: number;
  unit?: string;
  tint?: string;
  height?: number;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const h = resolveControlHeight(height, overrides, 30);
  const btnSize = Math.max(18, h - 6);
  return (
    <div
      className="lg-subtle-fill"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 4,
        height: h,
        padding: '0 4px',
        borderRadius: overrides.cornerRadius ?? 999,
      }}
    >
      <LGIconButton
        icon="minus"
        label="减少"
        tooltip=""
        size={btnSize}
        tint={tint}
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
        tint={tint}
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
}: {
  value: number;
  onChange: (next: number) => void;
  min?: number;
  max?: number;
  step?: number;
  placeholder?: string;
}) {
  return (
    <div className="lg-input-shell lg-input-focus" style={{ width: 132, height: 32, padding: '0 6px' }}>
      <LGIconButton
        icon="minus"
        label="减少"
        tooltip=""
        size={22}
        disabled={value <= min}
        onClick={() => onChange(Math.max(min, Number((value - step).toFixed(4))))}
      />
      <input
        type="number"
        className="lg-input-el lg-tabular"
        style={{ textAlign: 'center' }}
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
        size={22}
        disabled={value >= max}
        onClick={() => onChange(Math.min(max, Number((value + step).toFixed(4))))}
      />
    </div>
  );
}

// MARK: - LGRatingBar (half-star hover + capsule glass option)

export function LGRatingBar({
  value,
  onChange,
  max = 5,
  allowsHalf = true,
  showsScore = true,
  style = 'capsule',
  starSize = 16,
  tint,
  readOnly = false,
}: {
  value: number | null;
  onChange?: (next: number | null) => void;
  max?: number;
  allowsHalf?: boolean;
  showsScore?: boolean;
  style?: 'capsule' | 'plain';
  starSize?: number;
  tint?: string;
  readOnly?: boolean;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const [hovered, setHovered] = useState<number | null>(null);
  const activeColor = tint ?? overrides.tint ?? colors.highlight;
  const shown = hovered ?? value ?? 0;

  const row = (
    <div
      style={{ display: 'inline-flex', alignItems: 'center', gap: 3 }}
      onPointerLeave={() => setHovered(null)}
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
            onPointerMove={(e) => {
              if (readOnly) return;
              const rect = e.currentTarget.getBoundingClientRect();
              const isLeft = allowsHalf && e.clientX - rect.left < rect.width / 2;
              setHovered(isLeft ? star - 0.5 : star);
            }}
            onClick={(e) => {
              if (readOnly || !onChange) return;
              const rect = e.currentTarget.getBoundingClientRect();
              const picked = allowsHalf && e.clientX - rect.left < rect.width / 2 ? star - 0.5 : star;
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

  if (style === 'plain') return row;
  return (
    <div
      className="lg-subtle-fill"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        height: 30,
        padding: '0 10px',
        borderRadius: overrides.cornerRadius ?? 999,
      }}
    >
      {row}
    </div>
  );
}
