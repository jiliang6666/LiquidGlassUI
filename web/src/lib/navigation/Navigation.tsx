import React, { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { usePresence } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { LGDockMath, parsePageInput, stepSegmentedValue } from '../core/math.ts';
import {
  resolveControlHeight,
  resolveCornerRadius,
  scaledRadius,
} from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGTooltip } from '../tooltips/Tooltip.tsx';
import { LGGlassSurface } from '../surfaces/Surfaces.tsx';
import { LGIconButton, LGFloatingActionButton } from '../controls/Buttons.tsx';

// MARK: - LGSidebar

export interface LGSidebarItem {
  id: string;
  title: string;
  icon: string;
  isSelected?: boolean;
  badge?: number;
  onClick: () => void;
}

export function LGSidebar({
  brandName = 'LiquidGlassUI',
  brandSubtitle = 'React 组件库',
  brandIcon = 'sparkles',
  primaryItems,
  secondarySectionTitle = '快速演练',
  secondaryItems = [],
  collapsed,
  onToggleCollapse,
}: {
  brandName?: string;
  brandSubtitle?: string;
  brandIcon?: string;
  primaryItems: readonly LGSidebarItem[];
  secondarySectionTitle?: string;
  secondaryItems?: readonly LGSidebarItem[];
  collapsed: boolean;
  onToggleCollapse: () => void;
}) {
  const { colors, usesDynamicGlass } = useLGTheme();
  return (
    <aside
      className="lg-sidebar"
      style={{
        width: collapsed ? 64 : 210,
        background: usesDynamicGlass
          ? 'rgba(var(--lg-window-base-rgb), 0.24)'
          : 'rgba(var(--lg-window-base-rgb), 0.94)',
      }}
    >
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 9,
          padding: collapsed ? '4px 6px 14px' : '4px 8px 14px',
          justifyContent: collapsed ? 'center' : 'space-between',
        }}
      >
        {!collapsed && (
          <div className="lg-row" style={{ gap: 9, minWidth: 0 }}>
            <span
              style={{
                width: 28,
                height: 28,
                borderRadius: 9,
                display: 'inline-flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: `color-mix(in srgb, ${colors.accent} 20%, transparent)`,
                color: colors.accent,
                border: `0.7px solid color-mix(in srgb, ${colors.accent} 34%, transparent)`,
              }}
            >
              <LGIcon name={brandIcon} size={15} />
            </span>
            <div style={{ minWidth: 0 }}>
              <div style={{ fontSize: 13, fontWeight: 700, lineHeight: 1.2 }}>{brandName}</div>
              <div className="lg-text-caption lg-subtle">{brandSubtitle}</div>
            </div>
          </div>
        )}
        <LGIconButton
          icon={collapsed ? 'sidebarRight' : 'sidebarLeft'}
          label={collapsed ? '展开侧栏' : '收起侧栏'}
          size={26}
          onClick={onToggleCollapse}
        />
      </div>

      <nav style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
        {primaryItems.map((item) => {
          const btn = (
            <button
              key={item.id}
              type="button"
              className="lg-sidebar-item lg-focusable"
              data-selected={item.isSelected ? 'true' : 'false'}
              onClick={item.onClick}
              style={{ justifyContent: collapsed ? 'center' : 'flex-start', padding: collapsed ? '8px 0' : '7px 10px' }}
            >
              <LGIcon name={item.icon} size={15} style={{ color: item.isSelected ? colors.accent : undefined }} />
              {!collapsed && <span style={{ flex: 1, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{item.title}</span>}
              {!collapsed && item.badge ? (
                <span
                  className="lg-tabular"
                  style={{
                    fontSize: 10.5,
                    fontWeight: 650,
                    padding: '1px 6px',
                    borderRadius: 999,
                    background: `color-mix(in srgb, ${colors.danger} 20%, transparent)`,
                    color: colors.danger,
                  }}
                >
                  {item.badge}
                </span>
              ) : null}
            </button>
          );
          return collapsed ? (
            <LGTooltip key={item.id} text={item.title} edge="right">
              {btn}
            </LGTooltip>
          ) : (
            btn
          );
        })}
      </nav>

      {secondaryItems.length > 0 && (
        <>
          <div className="lg-soft-divider" style={{ margin: '14px 4px 10px', width: 'auto' }} />
          {!collapsed && (
            <div className="lg-text-caption lg-subtle" style={{ padding: '0 10px 6px', fontWeight: 600 }}>
              {secondarySectionTitle}
            </div>
          )}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
            {secondaryItems.map((item) => {
              const btn = (
                <button
                  key={item.id}
                  type="button"
                  className="lg-sidebar-item lg-focusable"
                  onClick={item.onClick}
                  style={{ justifyContent: collapsed ? 'center' : 'flex-start', padding: collapsed ? '8px 0' : '6px 10px' }}
                >
                  <LGIcon name={item.icon} size={14} />
                  {!collapsed && <span style={{ flex: 1 }}>{item.title}</span>}
                </button>
              );
              return collapsed ? (
                <LGTooltip key={item.id} text={item.title} edge="right">
                  {btn}
                </LGTooltip>
              ) : (
                btn
              );
            })}
          </div>
        </>
      )}
    </aside>
  );
}

// MARK: - LGPageHeader & LGSheetTopBar

export function LGPageHeader({
  title,
  subtitle,
  badge,
  leading,
  trailing,
}: {
  title: string;
  subtitle?: string;
  badge?: number;
  leading?: React.ReactNode;
  trailing?: React.ReactNode;
}) {
  const { colors, usesDynamicGlass } = useLGTheme();
  return (
    <header
      className="lg-page-header"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        minHeight: 56,
        flexShrink: 0,
        borderBottom: '0.5px solid color-mix(in srgb, var(--lg-fg) 8%, transparent)',
        background: usesDynamicGlass
          ? 'rgba(var(--lg-window-base-rgb), 0.24)'
          : 'rgba(var(--lg-window-base-rgb), 0.96)',
      }}
    >
      {leading && <div style={{ flexShrink: 0, display: 'inline-flex' }}>{leading}</div>}
      <div style={{ flex: '1 1 auto', minWidth: 0 }}>
        <div className="lg-row" style={{ gap: 8 }}>
          <h1 style={{ margin: 0, fontSize: 17, fontWeight: 700, letterSpacing: '-0.02em', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{title}</h1>
          {badge !== undefined && (
            <span
              className="lg-tabular"
              style={{
                padding: '1px 7px',
                borderRadius: 999,
                fontSize: 11,
                fontWeight: 600,
                background: `color-mix(in srgb, ${colors.accent} 16%, transparent)`,
                color: colors.accent,
              }}
            >
              {badge}
            </span>
          )}
        </div>
        {subtitle && (
          <div
            className="lg-text-caption lg-muted lg-page-subtitle"
            style={{ marginTop: 1, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}
          >
            {subtitle}
          </div>
        )}
      </div>
      <div className="lg-row" style={{ gap: 6, flexShrink: 0 }}>{trailing}</div>
    </header>
  );
}

export function LGSheetTopBar({
  title,
  onClose,
  actions,
}: {
  title: string;
  onClose?: () => void;
  actions?: React.ReactNode;
}) {
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '14px 18px',
        borderBottom: '0.5px solid color-mix(in srgb, var(--lg-fg) 9%, transparent)',
      }}
    >
      <div style={{ fontSize: 16, fontWeight: 650, flex: 1 }}>{title}</div>
      {actions}
      {onClose && <LGIconButton icon="close" label="关闭" size={26} cornerRadius={999} onClick={onClose} />}
    </div>
  );
}

// MARK: - LGTabs (with smoothly gliding underline indicator)

export function LGTabs({
  items,
  activeKey,
  onChange,
  tint,
  className = '',
  style,
}: {
  items: ReadonlyArray<{ key: string; label: string; badge?: number; disabled?: boolean }>;
  activeKey: string;
  onChange: (key: string) => void;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const tabHeight = overrides.controlHeight ? resolveControlHeight(undefined, overrides, 34) : undefined;
  const listRef = useRef<HTMLDivElement | null>(null);
  const itemRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const animatedRef = useRef(false);
  const [indicator, setIndicator] = useState<{ left: number; width: number; ready: boolean; animated: boolean }>({
    left: 0,
    width: 0,
    ready: false,
    animated: false,
  });

  const activeIdx = items.findIndex((it) => it.key === activeKey);

  const measure = useCallback(() => {
    const activeEl = activeIdx >= 0 ? itemRefs.current[activeIdx] : null;
    if (!activeEl) {
      setIndicator((prev) => (prev.ready ? { ...prev, ready: false } : prev));
      return;
    }
    const left = activeEl.offsetLeft;
    const width = activeEl.offsetWidth;
    if (width <= 0) return;
    const shouldAnimate = animatedRef.current;
    animatedRef.current = true;
    setIndicator((prev) => {
      if (prev.ready && prev.left === left && prev.width === width && prev.animated === shouldAnimate) {
        return prev;
      }
      return { left, width, ready: true, animated: shouldAnimate };
    });
  }, [activeIdx]);

  useLayoutEffect(() => {
    measure();
  }, [measure, items, config.fontScale, tabHeight]);

  useEffect(() => {
    const list = listRef.current;
    if (!list || typeof ResizeObserver === 'undefined') return;
    const ro = new ResizeObserver(() => measure());
    ro.observe(list);
    return () => ro.disconnect();
  }, [measure]);

  return (
    <div
      ref={listRef}
      role="tablist"
      className={`lg-tabs ${className}`}
      onKeyDown={(e) => {
        if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
          const next = stepSegmentedValue(
            activeKey,
            e.key === 'ArrowRight' ? 1 : -1,
            items.map((it) => ({ value: it.key, isDisabled: it.disabled }))
          );
          if (next !== null) {
            e.preventDefault();
            onChange(next);
          }
        }
      }}
      style={{
        ...({ '--lg-tab-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      {items.map((it, idx) => {
        const active = it.key === activeKey;
        return (
          <button
            key={it.key}
            ref={(el) => {
              itemRefs.current[idx] = el;
            }}
            type="button"
            role="tab"
            aria-selected={active}
            disabled={it.disabled}
            onClick={() => onChange(it.key)}
            className="lg-tab-btn lg-focusable"
            data-active={active ? 'true' : 'false'}
            style={tabHeight ? { height: tabHeight } : undefined}
          >
            <span>{it.label}</span>
            {it.badge !== undefined && (
              <span className="lg-tabular" style={{ fontSize: 10.5, padding: '1px 6px', borderRadius: 999, background: `color-mix(in srgb, ${colors.danger} 18%, transparent)`, color: colors.danger }}>
                {it.badge}
              </span>
            )}
            {active && !indicator.ready && (
              <span
                style={{
                  position: 'absolute',
                  left: 0,
                  right: 0,
                  bottom: -0.6,
                  height: 2,
                  borderRadius: 999,
                  background: resolvedTint,
                }}
              />
            )}
          </button>
        );
      })}
      {indicator.ready && (
        <span
          aria-hidden="true"
          className="lg-tabs-indicator"
          data-animated={indicator.animated ? 'true' : 'false'}
          style={{
            width: indicator.width,
            transform: `translate3d(${indicator.left}px, 0, 0)`,
          }}
        />
      )}
    </div>
  );
}

// MARK: - LGBreadcrumb & LGSteps

export function LGBreadcrumb({
  items,
  onSelect,
  className = '',
  style,
}: {
  items: ReadonlyArray<{ id: string; label: string; icon?: string }>;
  onSelect?: (id: string) => void;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const itemRadius = resolveCornerRadius(undefined, overrides, 6, config);
  return (
    <nav aria-label="面包屑" className={className} style={{ display: 'flex', alignItems: 'center', gap: 4, flexWrap: 'wrap', ...style }}>
      {items.map((it, idx) => {
        const last = idx === items.length - 1;
        return (
          <React.Fragment key={it.id}>
            <button
              type="button"
              disabled={last}
              onClick={() => onSelect?.(it.id)}
              className="lg-breadcrumb-item lg-focusable"
              style={{
                borderRadius: itemRadius,
                ...(overrides.tint && !last ? { '--lg-accent': overrides.tint } as React.CSSProperties : undefined),
              }}
            >
              {it.icon && <LGIcon name={it.icon} size={13} />}
              {it.label}
            </button>
            {!last && <LGIcon name="chevronRight" size={12} style={{ color: 'var(--lg-fg-subtle)' }} />}
          </React.Fragment>
        );
      })}
    </nav>
  );
}

export function LGSteps({
  steps,
  current,
  onSelect,
  tint,
  className = '',
  style,
}: {
  steps: ReadonlyArray<{ id: string; title: string; subtitle?: string }>;
  current: number;
  onSelect?: (index: number) => void;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const itemRadius = resolveCornerRadius(undefined, overrides, 10, config);
  return (
    <div className={className} style={{ display: 'flex', alignItems: 'flex-start', gap: 8, width: '100%', flexWrap: 'wrap', ...style }}>
      {steps.map((s, idx) => {
        const done = idx < current;
        const active = idx === current;
        return (
          <React.Fragment key={s.id}>
            <button
              type="button"
              onClick={() => onSelect?.(idx)}
              className="lg-step-btn lg-focusable"
              data-interactive={onSelect ? 'true' : 'false'}
              style={{ borderRadius: itemRadius }}
            >
              <span
                className="lg-tabular"
                style={{
                  width: 24,
                  height: 24,
                  borderRadius: '50%',
                  display: 'inline-flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  fontSize: 12,
                  fontWeight: 650,
                  background: done
                    ? colors.success
                    : active
                      ? resolvedTint
                      : 'color-mix(in srgb, var(--lg-fg) 10%, transparent)',
                  color: done || active ? '#FFFFFF' : 'var(--lg-fg-muted)',
                }}
              >
                {done ? <LGIcon name="check" size={13} strokeWidth={2.5} /> : idx + 1}
              </span>
              <div>
                <div style={{ fontSize: 12.5, fontWeight: active ? 650 : 500, color: active ? 'var(--lg-fg)' : 'var(--lg-fg-muted)' }}>
                  {s.title}
                </div>
                {s.subtitle && <div className="lg-text-caption lg-subtle">{s.subtitle}</div>}
              </div>
            </button>
            {idx < steps.length - 1 && (
              <div
                style={{
                  flex: 1,
                  minWidth: 20,
                  height: 1.5,
                  marginTop: 15,
                  background: done ? colors.success : 'color-mix(in srgb, var(--lg-fg) 12%, transparent)',
                }}
              />
            )}
          </React.Fragment>
        );
      })}
    </div>
  );
}

// MARK: - LGPaginationBar

export function LGPaginationBar({
  page,
  pageCount,
  totalCount,
  pageSize = 20,
  onPageChange,
  onPageSizeChange,
  tint,
  className = '',
  style,
}: {
  page: number;
  pageCount: number;
  totalCount: number;
  pageSize?: number;
  onPageChange: (next: number) => void;
  onPageSizeChange?: (next: number) => void;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const pillRadius = overrides.cornerRadius ?? 999;
  const btnH = overrides.controlHeight ? Math.max(22, overrides.controlHeight - 6) : 24;
  const [jump, setJump] = useState('');
  const total = Math.max(1, pageCount);
  const start = Math.max(1, Math.min(page - 2, total - 4));
  const pages = Array.from({ length: Math.min(5, total) }, (_, i) => start + i).filter((p) => p <= total);

  return (
    <div
      className={className}
      style={{
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        flexWrap: 'wrap',
        gap: 10,
        ...({ '--lg-page-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      <span className="lg-text-caption lg-muted lg-tabular">
        共 {totalCount} 条 · 第 {page} / {total} 页
      </span>
      <div className={usesDynamicGlass ? 'lg-floating-glass' : 'lg-subtle-fill'} data-tone="chrome" style={{ display: 'inline-flex', alignItems: 'center', gap: 2, padding: 3, borderRadius: pillRadius }}>
        <LGIconButton icon="chevronLeft" label="上一页" tooltip="" size={btnH} tint={resolvedTint} cornerRadius={pillRadius} disabled={page <= 1} onClick={() => onPageChange(page - 1)} />
        {pages.map((p) => (
          <button
            key={p}
            type="button"
            onClick={() => onPageChange(p)}
            className="lg-page-btn lg-focusable lg-tabular"
            data-active={p === page ? 'true' : 'false'}
            style={{ height: btnH, borderRadius: pillRadius }}
          >
            {p}
          </button>
        ))}
        <LGIconButton icon="chevronRight" label="下一页" tooltip="" size={btnH} tint={resolvedTint} cornerRadius={pillRadius} disabled={page >= total} onClick={() => onPageChange(page + 1)} />
      </div>
      <div className="lg-row" style={{ gap: 6 }}>
        <span className="lg-text-caption lg-subtle">跳至</span>
        <input
          className="lg-input-shell lg-input-focus lg-tabular"
          value={jump}
          placeholder={String(page)}
          onChange={(e) => setJump(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') {
              const parsed = parsePageInput(jump);
              if (parsed !== null) onPageChange(Math.min(total, Math.max(1, parsed)));
              setJump('');
            }
          }}
          style={{ width: 44, height: btnH, textAlign: 'center', padding: '0 4px', fontSize: 11.5 }}
        />
        {onPageSizeChange && (
          <select
            value={pageSize}
            onChange={(e) => onPageSizeChange(Number(e.target.value))}
            className="lg-subtle-fill lg-page-select lg-focusable"
            style={{ height: btnH }}
          >
            {[10, 20, 50].map((s) => (
              <option key={s} value={s}>{s} / 页</option>
            ))}
          </select>
        )}
      </div>
    </div>
  );
}

// MARK: - LGMenu & LGDropdown

export interface LGMenuItem {
  id: string;
  label: string;
  icon?: string;
  shortcut?: string;
  destructive?: boolean;
  onSelect: () => void;
}

export function LGDropdown({
  trigger,
  items,
  align = 'left',
}: {
  trigger: React.ReactNode;
  items: readonly LGMenuItem[];
  align?: 'left' | 'right';
}) {
  const { colors } = useLGTheme();
  const [open, setOpen] = useState(false);
  const presence = usePresence(open, 140);
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);
  return (
    <div style={{ position: 'relative', display: 'inline-block' }}>
      <div onClick={() => setOpen((o) => !o)} style={{ display: 'inline-flex' }}>{trigger}</div>
      {presence.mounted && (
        <>
          {open && <div style={{ position: 'fixed', inset: 0, zIndex: 75 }} onClick={() => setOpen(false)} />}
          <div
            className="lg-popover-glass lg-popover-animated"
            data-state={presence.state}
            style={{
              position: 'absolute',
              top: 'calc(100% + 6px)',
              ...(align === 'right' ? { right: 0 } : { left: 0 }),
              zIndex: 80,
              minWidth: 168,
              borderRadius: 12,
              padding: 4,
            }}
          >
            {items.map((it) => (
              <button
                key={it.id}
                type="button"
                className="lg-sidebar-item lg-focusable"
                onClick={() => {
                  setOpen(false);
                  it.onSelect();
                }}
                style={{ color: it.destructive ? colors.danger : undefined }}
              >
                {it.icon && <LGIcon name={it.icon} size={13} />}
                <span style={{ flex: 1 }}>{it.label}</span>
                {it.shortcut && <span className="lg-text-caption lg-subtle">{it.shortcut}</span>}
              </button>
            ))}
          </div>
        </>
      )}
    </div>
  );
}

export function LGMenu(props: { label: string; items: readonly LGMenuItem[] }) {
  return (
    <LGDropdown
      items={props.items}
      trigger={
        <button type="button" className="lg-btn lg-btn--bordered lg-focusable" style={{ height: 30, padding: '0 12px', borderRadius: 8, fontSize: 12.5 }}>
          <span>{props.label}</span>
          <LGIcon name="chevronDown" size={13} />
        </button>
      }
    />
  );
}

// MARK: - LGBacktop, LGAnchor, LGAffixContainer

export function LGBacktop({ visible, onClick }: { visible: boolean; onClick: () => void }) {
  const presence = usePresence(visible, 160);
  if (!presence.mounted) return null;
  return (
    <div
      className="lg-dialog-panel"
      data-state={presence.state}
      style={{ position: 'fixed', right: 24, bottom: 24, zIndex: 70 }}
    >
      <LGFloatingActionButton icon="arrowUp" label="回到顶部" size={40} onClick={onClick} />
    </div>
  );
}

export function LGAnchor({
  items,
  activeID,
  onSelect,
  tint,
  className = '',
  style,
}: {
  items: ReadonlyArray<{ id: string; title: string }>;
  activeID: string;
  onSelect: (id: string) => void;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  return (
    <div
      className={className}
      style={{
        display: 'flex',
        flexDirection: 'column',
        gap: 2,
        borderLeft: '1.5px solid color-mix(in srgb, var(--lg-fg) 10%, transparent)',
        paddingLeft: 8,
        ...({ '--lg-anchor-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      {items.map((it) => {
        const active = it.id === activeID;
        return (
          <button
            key={it.id}
            type="button"
            onClick={() => onSelect(it.id)}
            className="lg-anchor-item lg-focusable"
            data-active={active ? 'true' : 'false'}
          >
            {it.title}
          </button>
        );
      })}
    </div>
  );
}

export function LGAffixContainer({ header, children }: { header: React.ReactNode; children: React.ReactNode }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
      <div style={{ position: 'sticky', top: 0, zIndex: 20 }}>{header}</div>
      {children}
    </div>
  );
}

// MARK: - Floating Toolbar & Cosine-Magnified Dock

export function LGToolbar({ children, style }: { children: React.ReactNode; style?: React.CSSProperties }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 10, ...style }}>
      {children}
    </div>
  );
}

export function LGToolbarGroup({
  children,
  variant = 'regular',
}: {
  children: React.ReactNode;
  variant?: 'regular' | 'clear' | 'tinted';
}) {
  return (
    <LGGlassSurface variant={variant} cornerRadius={999} padding="4px 6px" style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
      {children}
    </LGGlassSurface>
  );
}

export function LGToolbarButton({
  icon,
  label,
  active = false,
  onClick,
  showLabel = false,
  tint,
  className = '',
  style,
}: {
  icon: string;
  label: string;
  active?: boolean;
  onClick?: () => void;
  showLabel?: boolean;
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  return showLabel ? (
    <button
      type="button"
      onClick={onClick}
      className={`lg-btn lg-toolbar-btn lg-focusable ${className}`}
      data-active={active ? 'true' : 'false'}
      style={{
        height: 28,
        padding: '0 10px',
        borderRadius: 999,
        fontSize: 12,
        ...({ '--lg-toolbar-tint': resolvedTint } as React.CSSProperties),
        ...style,
      }}
    >
      <LGIcon name={icon} size={13} />
      <span>{label}</span>
    </button>
  ) : (
    <LGIconButton icon={icon} label={label} active={active} tint={resolvedTint} cornerRadius={999} size={28} onClick={onClick} className={className} style={style} />
  );
}

export interface LGDockItem {
  id: string;
  title: string;
  icon: string;
  tint?: string;
  badgeCount?: number;
  isActive?: boolean;
  onSelect?: () => void;
}

export function LGDock({
  items,
  iconSize = 44,
  magnification = 1.42,
  magnificationRadius = 110,
  className = '',
  style,
}: {
  items: readonly LGDockItem[];
  iconSize?: number;
  magnification?: number;
  magnificationRadius?: number;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config, reduceMotion } = useLGTheme();
  const overrides = useLGOverrides();
  const [pointerX, setPointerX] = useState<number | null>(null);
  const rectRef = useRef<DOMRect | null>(null);
  const pendingClientXRef = useRef<number | null>(null);
  const rafRef = useRef<number | null>(null);
  const lastQuantizedRef = useRef<number | null>(null);
  const padX = 14;
  const gap = 10;
  const step = iconSize + gap;

  useEffect(
    () => () => {
      if (rafRef.current !== null) window.cancelAnimationFrame(rafRef.current);
    },
    []
  );

  return (
    <LGGlassSurface
      variant="regular"
      cornerRadius={overrides.cornerRadius ?? scaledRadius(22, config)}
      padding={`10px ${padX}px`}
      className={className}
      style={{ display: 'inline-flex', alignItems: 'flex-end', gap, ...style }}
    >
      <div
        style={{ display: 'inline-flex', alignItems: 'flex-end', gap }}
        onPointerEnter={(e) => {
          if (reduceMotion) return;
          rectRef.current = e.currentTarget.getBoundingClientRect();
        }}
        onPointerMove={(e) => {
          if (reduceMotion) return;
          if (!rectRef.current) rectRef.current = e.currentTarget.getBoundingClientRect();
          pendingClientXRef.current = e.clientX;
          if (rafRef.current === null) {
            rafRef.current = window.requestAnimationFrame(() => {
              rafRef.current = null;
              const rect = rectRef.current;
              const clientX = pendingClientXRef.current;
              if (!rect || clientX === null) return;
              const q = Math.round((clientX - rect.left) * 2) / 2;
              if (q !== lastQuantizedRef.current) {
                lastQuantizedRef.current = q;
                setPointerX(q);
              }
            });
          }
        }}
        onPointerLeave={() => {
          if (rafRef.current !== null) {
            window.cancelAnimationFrame(rafRef.current);
            rafRef.current = null;
          }
          rectRef.current = null;
          pendingClientXRef.current = null;
          if (lastQuantizedRef.current !== null) {
            lastQuantizedRef.current = null;
            setPointerX(null);
          }
        }}
      >
        {items.map((item, idx) => {
          const centerX = idx * step + iconSize / 2;
          const scale =
            !reduceMotion && pointerX !== null
              ? LGDockMath.magnificationScale(pointerX - centerX, magnificationRadius, magnification)
              : 1;
          const lift = !reduceMotion ? LGDockMath.liftOffset(scale, magnification) : 0;
          const tint = item.tint ?? overrides.tint ?? colors.accent;
          return (
            <LGTooltip key={item.id} text={item.title} edge="top">
              <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 4 }}>
                <button
                  type="button"
                  onClick={item.onSelect}
                  aria-label={item.title}
                  className="lg-focusable"
                  style={{
                    position: 'relative',
                    width: iconSize,
                    height: iconSize,
                    borderRadius: 13,
                    border: '0.75px solid rgba(255, 255, 255, 0.5)',
                    background: `linear-gradient(135deg, color-mix(in srgb, ${tint} 36%, transparent), color-mix(in srgb, ${tint} 14%, transparent))`,
                    color: tint,
                    display: 'inline-flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    cursor: 'pointer',
                    transformOrigin: 'bottom center',
                    transform: `translateY(${lift}px) scale(${scale})`,
                    transition: pointerX === null ? 'transform 180ms var(--lg-spring-ease)' : 'transform 60ms linear',
                  }}
                >
                  <LGIcon name={item.icon} size={Math.round(iconSize * 0.46)} strokeWidth={2} />
                  {item.badgeCount ? (
                    <span
                      className="lg-tabular"
                      style={{
                        position: 'absolute',
                        top: -5,
                        right: -5,
                        minWidth: 17,
                        height: 17,
                        padding: '0 4px',
                        borderRadius: 999,
                        background: colors.danger,
                        color: '#FFF',
                        fontSize: 10,
                        fontWeight: 700,
                        display: 'inline-flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                      }}
                    >
                      {item.badgeCount}
                    </span>
                  ) : null}
                </button>
                <span style={{ width: 5, height: 5, borderRadius: '50%', background: item.isActive ? tint : 'transparent' }} />
              </div>
            </LGTooltip>
          );
        })}
      </div>
    </LGGlassSurface>
  );
}
