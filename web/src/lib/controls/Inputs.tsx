import React, { useRef, useState } from 'react';
import { useClickOutsideAndEscape, usePresence } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { resolveControlHeight, resolveCornerRadius, scaledRadius } from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGIconButton } from './Buttons.tsx';

// MARK: - LGSearchField

export function LGSearchField({
  value,
  onChange,
  placeholder = '搜索…',
  compact = false,
  trailing,
  style,
}: {
  value: string;
  onChange: (next: string) => void;
  placeholder?: string;
  compact?: boolean;
  trailing?: React.ReactNode;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const h = compact ? 28 : 34;
  return (
    <div
      className="lg-input-shell lg-input-focus"
      style={{
        height: h,
        borderRadius: overrides.cornerRadius ?? scaledRadius(compact ? 8 : 10, config),
        ...style,
      }}
    >
      <LGIcon name="search" size={14} style={{ color: 'var(--lg-fg-muted)' }} />
      <input
        type="text"
        className="lg-input-el"
        value={value}
        placeholder={placeholder}
        onChange={(e) => onChange(e.target.value)}
      />
      {value && (
        <LGIconButton
          icon="close"
          label="清空"
          tooltip=""
          size={18}
          cornerRadius={999}
          onClick={() => onChange('')}
        />
      )}
      {trailing}
    </div>
  );
}

// MARK: - LGInput

export function LGInput({
  value,
  onChange,
  placeholder = '',
  prefix,
  suffix,
  clearable = false,
  disabled = false,
  error,
  type = 'text',
  style,
}: {
  value: string;
  onChange: (next: string) => void;
  placeholder?: string;
  prefix?: React.ReactNode;
  suffix?: React.ReactNode;
  clearable?: boolean;
  disabled?: boolean;
  error?: string;
  type?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 4, ...style }}>
      <div
        className="lg-input-shell lg-input-focus"
        data-disabled={disabled ? 'true' : 'false'}
        style={{
          height: 32,
          opacity: disabled ? 0.52 : 1,
          borderRadius: overrides.cornerRadius ?? scaledRadius(8, config),
          borderColor: error ? colors.danger : undefined,
        }}
      >
        {prefix && <span className="lg-muted" style={{ display: 'inline-flex', alignItems: 'center' }}>{prefix}</span>}
        <input
          type={type}
          className="lg-input-el"
          value={value}
          placeholder={placeholder}
          disabled={disabled}
          onChange={(e) => onChange(e.target.value)}
        />
        {clearable && value && !disabled && (
          <LGIconButton icon="close" label="清除" tooltip="" size={18} cornerRadius={999} onClick={() => onChange('')} />
        )}
        {suffix && <span className="lg-muted" style={{ display: 'inline-flex', alignItems: 'center' }}>{suffix}</span>}
      </div>
      {error && <span className="lg-text-caption" style={{ color: colors.danger }}>{error}</span>}
    </div>
  );
}

// MARK: - LGSecureField

export function LGSecureField({
  value,
  onChange,
  placeholder = '输入密码…',
  style,
}: {
  value: string;
  onChange: (next: string) => void;
  placeholder?: string;
  style?: React.CSSProperties;
}) {
  const [revealed, setRevealed] = useState(false);
  return (
    <LGInput
      type={revealed ? 'text' : 'password'}
      value={value}
      onChange={onChange}
      placeholder={placeholder}
      style={style}
      suffix={
        <LGIconButton
          icon={revealed ? 'eyeOff' : 'eye'}
          label={revealed ? '隐藏密码' : '显示密码'}
          size={22}
          cornerRadius={999}
          onClick={() => setRevealed((r) => !r)}
        />
      }
    />
  );
}

// MARK: - LGTextEditor

export function LGTextEditor({
  value,
  onChange,
  placeholder = '输入多行文本…',
  maxLength,
  rows = 3,
}: {
  value: string;
  onChange: (next: string) => void;
  placeholder?: string;
  maxLength?: number;
  rows?: number;
}) {
  const { config } = useLGTheme();
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 4, width: '100%' }}>
      <div
        className="lg-input-shell lg-input-focus"
        style={{
          alignItems: 'stretch',
          padding: '8px 10px',
          borderRadius: scaledRadius(10, config),
        }}
      >
        <textarea
          className="lg-input-el"
          rows={rows}
          value={value}
          placeholder={placeholder}
          maxLength={maxLength}
          onChange={(e) => onChange(e.target.value)}
          style={{ resize: 'vertical', lineHeight: 1.5 }}
        />
      </div>
      {maxLength !== undefined && (
        <span className="lg-text-caption lg-subtle lg-tabular" style={{ textAlign: 'right' }}>
          {value.length} / {maxLength}
        </span>
      )}
    </div>
  );
}

// MARK: - LGInputOTP

export function LGInputOTP({
  length = 6,
  value,
  onChange,
}: {
  length?: number;
  value: string;
  onChange: (next: string) => void;
}) {
  const { config } = useLGTheme();
  const refs = useRef<Array<HTMLInputElement | null>>([]);
  const chars = Array.from({ length }, (_, i) => value[i] ?? '');

  const setChar = (idx: number, ch: string) => {
    const digit = ch.replace(/[^a-zA-Z0-9]/g, '').slice(-1);
    const next = chars.map((c, i) => (i === idx ? digit : c)).join('');
    onChange(next);
    if (digit && idx < length - 1) refs.current[idx + 1]?.focus();
  };

  return (
      <div style={{ display: 'inline-flex', gap: 6, maxWidth: '100%' }}>
      {chars.map((ch, idx) => (
        <input
          key={idx}
          ref={(el) => {
            refs.current[idx] = el;
          }}
          className="lg-subtle-fill lg-input-focus lg-tabular"
          value={ch}
          maxLength={1}
          aria-label={`第 ${idx + 1} 位`}
          onFocus={(e) => e.currentTarget.select()}
          onChange={(e) => setChar(idx, e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Backspace' && !ch && idx > 0) refs.current[idx - 1]?.focus();
          }}
          onPaste={(e) => {
            e.preventDefault();
            const pasted = e.clipboardData.getData('text').replace(/[^a-zA-Z0-9]/g, '').slice(0, length);
            onChange(pasted);
            refs.current[Math.min(length - 1, pasted.length)]?.focus();
          }}
          style={{
            flex: '0 1 36px',
            minWidth: 28,
            width: 36,
            height: 40,
            textAlign: 'center',
            fontSize: 16,
            fontWeight: 650,
            outline: 'none',
            borderRadius: scaledRadius(9, config),
          }}
        />
      ))}
    </div>
  );
}

// MARK: - LGInputTag

export function LGInputTag({
  tags,
  onChange,
  placeholder = '添加标签后回车…',
}: {
  tags: string[];
  onChange: (next: string[]) => void;
  placeholder?: string;
}) {
  const [draft, setDraft] = useState('');
  const addTokens = (raw: string) => {
    const items = raw
      .split(/[,，;；\n]+/)
      .map((s) => s.trim())
      .filter((s) => s.length > 0 && !tags.includes(s));
    if (items.length > 0) onChange([...tags, ...items]);
    setDraft('');
  };
  return (
    <div
      className="lg-input-shell lg-input-focus"
      style={{ flexWrap: 'wrap', minHeight: 34, height: 'auto', padding: '4px 8px', gap: 5 }}
    >
      {tags.map((tag) => (
        <LGTag key={tag} label={tag} onClose={() => onChange(tags.filter((t) => t !== tag))} />
      ))}
      <input
        className="lg-input-el"
        style={{ minWidth: 90, height: 24 }}
        value={draft}
        placeholder={placeholder}
        onChange={(e) => setDraft(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter' || e.key === ',') {
            e.preventDefault();
            addTokens(draft);
          } else if (e.key === 'Backspace' && !draft && tags.length > 0) {
            onChange(tags.slice(0, -1));
          }
        }}
        onPaste={(e) => {
          const text = e.clipboardData.getData('text');
          if (/[,，;；\n]/.test(text)) {
            e.preventDefault();
            addTokens(text);
          }
        }}
      />
    </div>
  );
}

// MARK: - LGAutocomplete & LGMentionInput

export function LGAutocomplete({
  value,
  onChange,
  suggestions,
  placeholder = '输入关键词…',
}: {
  value: string;
  onChange: (next: string) => void;
  suggestions: readonly string[];
  placeholder?: string;
}) {
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  const filtered = suggestions.filter(
    (s) => s.toLowerCase().includes(value.trim().toLowerCase()) && s.toLowerCase() !== value.trim().toLowerCase()
  );
  const isOpen = open && filtered.length > 0;
  const presence = usePresence(isOpen, 140);
  const lastItemsRef = useRef<string[]>([]);
  if (filtered.length > 0) lastItemsRef.current = filtered;
  const displayItems = filtered.length > 0 ? filtered : lastItemsRef.current;

  return (
    <div ref={wrapRef} style={{ position: 'relative', width: '100%' }}>
      <LGInput
        value={value}
        onChange={(v) => {
          onChange(v);
          setOpen(true);
        }}
        placeholder={placeholder}
        prefix={<LGIcon name="search" size={13} />}
      />
      {presence.mounted && displayItems.length > 0 && (
        <div
          className="lg-popover-glass lg-popover-animated"
          data-state={presence.state}
          style={{
            position: 'absolute',
            top: 'calc(100% + 6px)',
            left: 0,
            right: 0,
            zIndex: 60,
            borderRadius: 12,
            padding: 4,
            maxHeight: 190,
            overflowY: 'auto',
          }}
        >
          {displayItems.map((item) => (
            <button
              key={item}
              type="button"
              onClick={() => {
                onChange(item);
                setOpen(false);
              }}
              className="lg-sidebar-item lg-focusable"
              style={{ height: 30, padding: '0 10px' }}
            >
              {item}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

export function LGMentionInput({
  value,
  onChange,
  candidates,
  placeholder = '输入内容，使用 @ 提及成员…',
}: {
  value: string;
  onChange: (next: string) => void;
  candidates: readonly string[];
  placeholder?: string;
}) {
  const match = value.match(/(?:^|\s)@([^\s@]*)$/);
  const filtered = match ? candidates.filter((c) => c.toLowerCase().includes(match[1].toLowerCase())) : [];
  const isOpen = Boolean(match && filtered.length > 0);
  const presence = usePresence(isOpen, 140);
  const lastItemsRef = useRef<string[]>([]);
  if (filtered.length > 0) lastItemsRef.current = filtered;
  const displayItems = filtered.length > 0 ? filtered : lastItemsRef.current;

  return (
    <div style={{ position: 'relative', width: '100%' }}>
      <LGTextEditor value={value} onChange={onChange} placeholder={placeholder} rows={2} />
      {presence.mounted && displayItems.length > 0 && (
        <div
          className="lg-popover-glass lg-popover-animated"
          data-state={presence.state}
          data-placement="top"
          style={{ position: 'absolute', bottom: 'calc(100% + 6px)', left: 0, zIndex: 60, borderRadius: 12, padding: 4, minWidth: 160 }}
        >
          {displayItems.map((name) => (
            <button
              key={name}
              type="button"
              className="lg-sidebar-item lg-focusable"
              onClick={() => {
                if (!match) return;
                const prefix = value.slice(0, value.length - match[1].length - 1);
                onChange(`${prefix}@${name} `);
              }}
            >
              <LGIcon name="user" size={13} />
              <span>{name}</span>
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

// MARK: - LGForm / LGFormItem

export function LGForm({ children, gap = 14 }: { children: React.ReactNode; gap?: number }) {
  return <div style={{ display: 'flex', flexDirection: 'column', gap }}>{children}</div>;
}

export function LGFormItem({
  label,
  hint,
  required = false,
  labelWidth = 110,
  children,
}: {
  label: string;
  hint?: string;
  required?: boolean;
  labelWidth?: number;
  children: React.ReactNode;
}) {
  const { colors } = useLGTheme();
  return (
    <div className="lg-form-item" style={{ '--lg-form-label-w': `${labelWidth}px` } as React.CSSProperties}>
      <div style={{ paddingTop: 6, fontSize: 12.5, fontWeight: 550, color: 'var(--lg-fg-muted)' }}>
        {required && <span style={{ color: colors.danger, marginRight: 3 }}>*</span>}
        {label}
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 4, minWidth: 0 }}>
        {children}
        {hint && <span className="lg-text-caption lg-subtle">{hint}</span>}
      </div>
    </div>
  );
}

// MARK: - Chips & Tags

export function LGStatusChip({
  label,
  tone = 'info',
  icon,
  tint,
  className = '',
  style,
}: {
  label: string;
  tone?: 'info' | 'success' | 'warning' | 'danger' | 'neutral';
  icon?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark } = useLGTheme();
  const overrides = useLGOverrides();
  const c =
    tint ??
    (tone === 'info'
      ? colors.info
      : tone === 'success'
        ? colors.success
        : tone === 'warning'
          ? colors.warning
          : tone === 'danger'
            ? colors.danger
            : overrides.tint);
  const pad = overrides.controlSize === 'small' ? '2px 7px' : overrides.controlSize === 'large' ? '4px 11px' : undefined;
  return (
    <span
      className={`lg-chip ${className}`}
      style={{
        color: c ?? 'var(--lg-fg-muted)',
        background: c ? `color-mix(in srgb, ${c} ${isDark ? 24 : 13}%, transparent)` : 'color-mix(in srgb, var(--lg-fg) 8%, transparent)',
        border: `0.6px solid ${c ? `color-mix(in srgb, ${c} 34%, transparent)` : 'transparent'}`,
        ...(overrides.cornerRadius !== undefined ? { borderRadius: overrides.cornerRadius } : undefined),
        ...(overrides.controlHeight !== undefined ? { height: resolveControlHeight(undefined, overrides, 24) } : undefined),
        ...(pad ? { padding: pad } : undefined),
        ...style,
      }}
    >
      {icon ? (
        <LGIcon name={icon} size={11.5} />
      ) : (
        <span style={{ width: 6, height: 6, borderRadius: '50%', background: c ?? 'var(--lg-fg-subtle)' }} />
      )}
      {label}
    </span>
  );
}

export function LGFilterChip({
  label,
  selected,
  onClick,
  icon,
  tint,
  className = '',
  style,
}: {
  label: string;
  selected: boolean;
  onClick: () => void;
  icon?: string;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const pad = overrides.controlSize === 'small' ? '2px 8px' : overrides.controlSize === 'large' ? '5px 12px' : undefined;
  return (
    <button
      type="button"
      aria-pressed={selected}
      onClick={onClick}
      className={`lg-chip lg-filter-chip lg-focusable ${className}`}
      style={{
        ...({ '--lg-chip-tint': resolvedTint } as React.CSSProperties),
        ...(overrides.cornerRadius !== undefined ? { borderRadius: overrides.cornerRadius } : undefined),
        ...(overrides.controlHeight !== undefined ? { height: resolveControlHeight(undefined, overrides, 26) } : undefined),
        ...(pad ? { padding: pad } : undefined),
        ...style,
      }}
    >
      {icon && <LGIcon name={icon} size={12} />}
      {label}
    </button>
  );
}

export function LGTag({
  label,
  tint,
  onClose,
  className = '',
  style,
}: {
  label: string;
  tint?: string;
  onClose?: () => void;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark, config } = useLGTheme();
  const overrides = useLGOverrides();
  const c = tint ?? overrides.tint ?? colors.accent;
  const r = resolveCornerRadius(undefined, overrides, 6, config);
  const pad = overrides.controlSize === 'small' ? '1px 6px' : overrides.controlSize === 'large' ? '4px 10px' : '2px 8px';
  return (
    <span
      className={`lg-chip ${className}`}
      style={{
        padding: pad,
        borderRadius: r,
        color: c,
        background: `color-mix(in srgb, ${c} ${isDark ? 22 : 12}%, transparent)`,
        border: `0.6px solid color-mix(in srgb, ${c} 28%, transparent)`,
        ...(overrides.controlHeight !== undefined ? { height: resolveControlHeight(undefined, overrides, 22) } : undefined),
        ...style,
      }}
    >
      <span>{label}</span>
      {onClose && (
        <button
          type="button"
          onClick={(e) => {
            e.stopPropagation();
            onClose();
          }}
          aria-label={`移除 ${label}`}
          className="lg-tag-close lg-focusable"
        >
          <LGIcon name="close" size={11} />
        </button>
      )}
    </span>
  );
}
