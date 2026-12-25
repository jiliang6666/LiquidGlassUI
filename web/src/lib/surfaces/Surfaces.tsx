import React, { useEffect, useRef, useState } from 'react';
import { ensureScrollActivityTracker } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { resolveCornerRadius, scaledRadius } from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';

// MARK: - Flowing Pigment Canvas & Noise

export function LGPigmentBackground({
  isActive = true,
  className = '',
  style,
}: {
  isActive?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { preferences, reduceMotion, usesDynamicGlass } = useLGTheme();

  useEffect(() => {
    ensureScrollActivityTracker();
  }, []);

  const animates = isActive && preferences.backgroundMotion && !reduceMotion && usesDynamicGlass;

  return (
    <div
      className={`lg-pigment-canvas ${className}`}
      data-animates={animates ? 'true' : 'false'}
      style={style}
      aria-hidden="true"
    >
      <div className="lg-blob lg-blob--1" />
      <div className="lg-blob lg-blob--2" />
      <div className="lg-blob lg-blob--3" />
      <div className="lg-pigment-sheen" />
      {usesDynamicGlass && <LGNoiseOverlay />}
    </div>
  );
}

export function LGNoiseOverlay({ opacity = 0.028 }: { opacity?: number }) {
  return <div className="lg-noise" style={{ opacity }} aria-hidden="true" />;
}

// MARK: - Cards, Panel Glass, Subtle Fill, Popover Glass, LGGlassSurface

export interface LGCardProps extends React.HTMLAttributes<HTMLDivElement> {
  radius?: number;
  tint?: string;
  elevated?: boolean;
  interactive?: boolean;
  selected?: boolean;
  padding?: number | string;
}

export function LGCard({
  radius,
  tint,
  elevated = false,
  interactive = false,
  selected = false,
  padding = 16,
  className = '',
  style,
  children,
  ...rest
}: LGCardProps) {
  const { config, isDark } = useLGTheme();
  const overrides = useLGOverrides();
  const effectiveRadius =
    radius !== undefined
      ? scaledRadius(radius, config)
      : overrides.cornerRadius !== undefined
        ? overrides.cornerRadius
        : config.customCardRadius ?? scaledRadius(16, config);
  const resolvedTint = tint ?? overrides.tint;
  const cardStyle: React.CSSProperties = {
    borderRadius: effectiveRadius,
    padding,
    ...(resolvedTint
      ? {
          backgroundImage: `linear-gradient(${isDark ? 'rgba(255,255,255,0.06)' : 'rgba(255,255,255,0.42)'}, transparent 52%), linear-gradient(color-mix(in srgb, ${resolvedTint} ${isDark ? 14 : 9}%, transparent), color-mix(in srgb, ${resolvedTint} ${isDark ? 9 : 5}%, transparent))`,
        }
      : undefined),
    ...style,
  };
  return (
    <div
      className={`lg-card ${interactive ? 'lg-card-interactive lg-focusable' : ''} ${className}`}
      data-elevated={elevated ? 'true' : 'false'}
      data-selected={selected ? 'true' : 'false'}
      tabIndex={rest.tabIndex ?? (interactive ? 0 : undefined)}
      style={cardStyle}
      {...rest}
    >
      {children}
    </div>
  );
}

export function LGPanelGlass({
  radius = 14,
  tint,
  padding = 14,
  className = '',
  style,
  children,
}: {
  radius?: number;
  tint?: string;
  padding?: number | string;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  const { config, isDark } = useLGTheme();
  const r = scaledRadius(radius, config);
  return (
    <div
      className={`lg-panel-glass ${className}`}
      style={{
        borderRadius: r,
        padding,
        ...(tint ? { backgroundColor: `color-mix(in srgb, ${tint} ${isDark ? 16 : 10}%, transparent)` } : undefined),
        ...style,
      }}
    >
      {children}
    </div>
  );
}

export function LGSubtleFill({
  radius = 8,
  padding = 10,
  className = '',
  style,
  children,
}: {
  radius?: number;
  padding?: number | string;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  const { config } = useLGTheme();
  return (
    <div
      className={`lg-subtle-fill ${className}`}
      style={{ borderRadius: scaledRadius(radius, config), padding, ...style }}
    >
      {children}
    </div>
  );
}

export type LGGlassVariant = 'regular' | 'clear' | 'tinted';

export function LGGlassSurface({
  variant = 'regular',
  tint,
  dimsBackdrop = false,
  cornerRadius = 16,
  interactive = false,
  padding = 16,
  className = '',
  style,
  children,
  onClick,
}: {
  variant?: LGGlassVariant;
  tint?: string;
  dimsBackdrop?: boolean;
  cornerRadius?: number;
  interactive?: boolean;
  padding?: number | string;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
  onClick?: () => void;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const r = resolveCornerRadius(cornerRadius, overrides, 16, config);
  const variantClass =
    variant === 'clear' ? 'lg-glass-clear' : variant === 'tinted' ? 'lg-glass-tinted' : 'lg-glass-regular';
  return (
    <div
      className={`${variantClass} ${interactive ? 'lg-card-interactive lg-focusable' : ''} ${className}`}
      data-dims={dimsBackdrop ? 'true' : 'false'}
      tabIndex={interactive ? 0 : undefined}
      role={interactive && onClick ? 'button' : undefined}
      onClick={onClick}
      onKeyDown={
        interactive && onClick
          ? (e) => {
              if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                onClick();
              }
            }
          : undefined
      }
      style={{
        borderRadius: r,
        padding,
        ...(tint ? ({ '--lg-glass-tint': tint } as React.CSSProperties) : undefined),
        ...style,
      }}
    >
      {children}
    </div>
  );
}

export function LGGlassEffectContainer({
  spacing = 8,
  className = '',
  style,
  children,
}: {
  spacing?: number;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  return (
    <div className={className} style={{ display: 'inline-flex', alignItems: 'center', gap: spacing, ...style }}>
      {children}
    </div>
  );
}

// MARK: - Dividers & Watermark

export function LGSoftDivider({ style }: { style?: React.CSSProperties }) {
  return <div className="lg-soft-divider" style={style} role="separator" />;
}

export function LGSoftVerticalDivider({ style }: { style?: React.CSSProperties }) {
  return <div className="lg-soft-vdivider" style={style} role="separator" aria-orientation="vertical" />;
}

export function LGDivider({
  orientation = 'horizontal',
  label,
  style,
}: {
  orientation?: 'horizontal' | 'vertical';
  label?: string;
  style?: React.CSSProperties;
}) {
  if (orientation === 'vertical') return <LGSoftVerticalDivider style={style} />;
  if (!label) return <LGSoftDivider style={style} />;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10, width: '100%', ...style }} role="separator">
      <div className="lg-soft-divider" style={{ flex: 1 }} />
      <span className="lg-text-caption lg-tone-secondary" style={{ whiteSpace: 'nowrap' }}>{label}</span>
      <div className="lg-soft-divider" style={{ flex: 1 }} />
    </div>
  );
}

export function LGWatermark({ text = 'LiquidGlassUI', opacity = 0.06 }: { text?: string; opacity?: number }) {
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'fixed',
        inset: 0,
        pointerEvents: 'none',
        zIndex: 65,
        overflow: 'hidden',
        opacity,
        display: 'grid',
        gridTemplateColumns: 'repeat(4, 1fr)',
        gap: 64,
        padding: 40,
        transform: 'rotate(-20deg) scale(1.25)',
      }}
    >
      {Array.from({ length: 16 }).map((_, idx) => (
        <span
          key={idx}
          style={{
            fontSize: 18,
            fontWeight: 700,
            letterSpacing: '0.06em',
            whiteSpace: 'nowrap',
            userSelect: 'none',
          }}
        >
          {text}
        </span>
      ))}
    </div>
  );
}

// MARK: - ScrollView with pull-to-refresh header

export function LGScrollView({
  refreshTitle = '下拉或点击刷新',
  onRefresh,
  onScrollOffsetChange,
  className = '',
  style,
  children,
}: {
  refreshTitle?: string;
  onRefresh?: () => Promise<void> | void;
  onScrollOffsetChange?: (offset: number) => void;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  const [refreshing, setRefreshing] = useState(false);
  const ref = useRef<HTMLDivElement | null>(null);
  const onOffsetRef = useRef(onScrollOffsetChange);
  onOffsetRef.current = onScrollOffsetChange;
  const pendingOffsetRef = useRef<number | null>(null);
  const scrollRafRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (scrollRafRef.current !== null) {
        window.cancelAnimationFrame(scrollRafRef.current);
        scrollRafRef.current = null;
      }
    };
  }, []);

  const handleScroll = (e: React.UIEvent<HTMLDivElement>) => {
    if (!onOffsetRef.current) return;
    pendingOffsetRef.current = e.currentTarget.scrollTop;
    if (scrollRafRef.current === null) {
      scrollRafRef.current = window.requestAnimationFrame(() => {
        scrollRafRef.current = null;
        if (pendingOffsetRef.current !== null) {
          const next = pendingOffsetRef.current;
          pendingOffsetRef.current = null;
          onOffsetRef.current?.(next);
        }
      });
    }
  };

  const triggerRefresh = async () => {
    if (!onRefresh || refreshing) return;
    setRefreshing(true);
    try {
      await onRefresh();
    } finally {
      setRefreshing(false);
    }
  };

  return (
    <div
      ref={ref}
      className={`lg-scroll-view ${className}`.trim()}
      style={style}
      onScroll={onScrollOffsetChange ? handleScroll : undefined}
    >
      {onRefresh && (
        <div style={{ display: 'flex', justifyContent: 'center', marginBottom: 10 }}>
          <button
            type="button"
            className="lg-btn lg-btn--plain lg-focusable"
            onClick={triggerRefresh}
            style={{
              height: 26,
              padding: '0 12px',
              borderRadius: 999,
              fontSize: 11.5,
              color: 'var(--lg-fg-muted)',
              background: 'rgba(var(--lg-window-base-rgb), 0.42)',
              border: '0.5px solid color-mix(in srgb, var(--lg-border) 60%, transparent)',
            }}
          >
            <LGIcon
              name="refresh"
              size={12}
              style={refreshing ? { animation: 'lg-spin 0.8s linear infinite' } : undefined}
            />
            <span>{refreshing ? '正在刷新…' : refreshTitle}</span>
          </button>
        </div>
      )}
      {children}
    </div>
  );
}

// MARK: - Resizable Splitter (uses global pointer coords so dragging never jitters)

export function LGSplitter({
  axis = 'horizontal',
  defaultRatio = 0.5,
  minRatio = 0.2,
  maxRatio = 0.8,
  height = 180,
  first,
  second,
}: {
  axis?: 'horizontal' | 'vertical';
  defaultRatio?: number;
  minRatio?: number;
  maxRatio?: number;
  height?: number;
  first: React.ReactNode;
  second: React.ReactNode;
}) {
  const [ratio, setRatio] = useState(defaultRatio);
  const [dragging, setDragging] = useState(false);
  const containerRef = useRef<HTMLDivElement | null>(null);
  const startRef = useRef<{ pos: number; ratio: number; total: number } | null>(null);
  const pendingPosRef = useRef<number | null>(null);
  const rafRef = useRef<number | null>(null);
  const lastRatioRef = useRef(defaultRatio);
  lastRatioRef.current = ratio;

  useEffect(() => {
    if (!dragging) return;
    const flushMove = () => {
      rafRef.current = null;
      const start = startRef.current;
      const cur = pendingPosRef.current;
      if (!start || cur === null) return;
      const raw = start.ratio + (cur - start.pos) / Math.max(1, start.total);
      const clamped = Math.round(Math.min(maxRatio, Math.max(minRatio, raw)) * 1000) / 1000;
      if (clamped !== lastRatioRef.current) {
        lastRatioRef.current = clamped;
        setRatio(clamped);
      }
    };
    const onMove = (e: PointerEvent) => {
      pendingPosRef.current = axis === 'horizontal' ? e.clientX : e.clientY;
      if (rafRef.current === null) {
        rafRef.current = window.requestAnimationFrame(flushMove);
      }
    };
    const onUp = () => {
      if (rafRef.current !== null) {
        window.cancelAnimationFrame(rafRef.current);
        rafRef.current = null;
      }
      pendingPosRef.current = null;
      setDragging(false);
      startRef.current = null;
    };
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
    window.addEventListener('pointercancel', onUp);
    return () => {
      if (rafRef.current !== null) {
        window.cancelAnimationFrame(rafRef.current);
        rafRef.current = null;
      }
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
      window.removeEventListener('pointercancel', onUp);
    };
  }, [dragging, axis, minRatio, maxRatio]);

  return (
    <div
      ref={containerRef}
      style={{
        display: 'flex',
        flexDirection: axis === 'horizontal' ? 'row' : 'column',
        width: '100%',
        height,
        borderRadius: 12,
        overflow: 'hidden',
        border: '0.6px solid color-mix(in srgb, var(--lg-border) 68%, transparent)',
      }}
    >
      <div style={{ flex: `0 0 ${ratio * 100}%`, minWidth: 0, minHeight: 0, overflow: 'auto', padding: 12 }}>
        {first}
      </div>
      <div
        role="separator"
        tabIndex={0}
        className="lg-splitter-handle lg-focusable"
        data-dragging={dragging ? 'true' : 'false'}
        aria-orientation={axis === 'horizontal' ? 'vertical' : 'horizontal'}
        aria-label="调整分栏比例"
        aria-valuemin={Math.round(minRatio * 100)}
        aria-valuemax={Math.round(maxRatio * 100)}
        aria-valuenow={Math.round(ratio * 100)}
        onDoubleClick={() => setRatio(0.5)}
        onKeyDown={(e) => {
          const decKey = axis === 'horizontal' ? 'ArrowLeft' : 'ArrowUp';
          const incKey = axis === 'horizontal' ? 'ArrowRight' : 'ArrowDown';
          if (e.key === decKey) {
            e.preventDefault();
            setRatio((r) => Math.max(minRatio, Math.round((r - 0.05) * 1000) / 1000));
          } else if (e.key === incKey) {
            e.preventDefault();
            setRatio((r) => Math.min(maxRatio, Math.round((r + 0.05) * 1000) / 1000));
          }
        }}
        onPointerDown={(e) => {
          const rect = containerRef.current?.getBoundingClientRect();
          if (!rect) return;
          startRef.current = {
            pos: axis === 'horizontal' ? e.clientX : e.clientY,
            ratio,
            total: axis === 'horizontal' ? rect.width : rect.height,
          };
          setDragging(true);
        }}
        style={{
          flex: '0 0 12px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          cursor: axis === 'horizontal' ? 'col-resize' : 'row-resize',
          userSelect: 'none',
          touchAction: 'none',
        }}
      >
        <div
          className="lg-splitter-pill"
          style={{
            borderRadius: 999,
            background: dragging ? 'var(--lg-accent)' : 'var(--lg-border)',
            width: axis === 'horizontal' ? (dragging ? 3.5 : 2.5) : 32,
            height: axis === 'horizontal' ? 32 : (dragging ? 3.5 : 2.5),
            transition: 'all 120ms ease',
          }}
        />
      </div>
      <div style={{ flex: 1, minWidth: 0, minHeight: 0, overflow: 'auto', padding: 12 }}>
        {second}
      </div>
    </div>
  );
}

// MARK: - 3D Flip Card

export function LGFlipCard({
  isFlipped,
  front,
  back,
  onToggle,
  className = '',
  style,
}: {
  isFlipped: boolean;
  front: React.ReactNode;
  back: React.ReactNode;
  onToggle?: () => void;
  className?: string;
  style?: React.CSSProperties;
}) {
  return (
    <div
      className={`lg-flip-perspective ${onToggle ? 'lg-focusable' : ''} ${className}`}
      data-interactive={onToggle ? 'true' : 'false'}
      tabIndex={onToggle ? 0 : undefined}
      role={onToggle ? 'button' : undefined}
      aria-pressed={onToggle ? isFlipped : undefined}
      onClick={onToggle}
      onKeyDown={
        onToggle
          ? (e) => {
              if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                onToggle();
              }
            }
          : undefined
      }
      style={style}
    >
      <div className="lg-flip-inner" data-flipped={isFlipped ? 'true' : 'false'}>
        <div
          className="lg-flip-face"
          aria-hidden={isFlipped ? 'true' : undefined}
          style={{ pointerEvents: isFlipped ? 'none' : 'auto' }}
        >
          {front}
        </div>
        <div
          className="lg-flip-face lg-flip-back"
          aria-hidden={!isFlipped ? 'true' : undefined}
          style={{ pointerEvents: !isFlipped ? 'none' : 'auto' }}
        >
          {back}
        </div>
      </div>
    </div>
  );
}
