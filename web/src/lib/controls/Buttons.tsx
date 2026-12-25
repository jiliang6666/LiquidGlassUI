import React, { useEffect, useRef, useState } from 'react';
import { prominentFallbackForeground } from '../core/color.ts';
import { LGIcon } from '../core/icons.tsx';
import { LGSlideToConfirmMath } from '../core/math.ts';
import {
  LGControlMetrics,
  resolveControlHeight,
  resolveCornerRadius,
  scaledRadius,
  type LGControlSize,
} from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGTooltip } from '../tooltips/Tooltip.tsx';
import { LGGlassSurface, type LGGlassVariant } from '../surfaces/Surfaces.tsx';

export type LGButtonKind = 'bordered' | 'prominent' | 'plain' | 'borderless';

export interface LGButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  kind?: LGButtonKind;
  size?: LGControlSize;
  tint?: string;
  cornerRadius?: number;
  height?: number;
  leadingIcon?: string;
  trailingIcon?: string;
}

export function LGButton({
  kind = 'bordered',
  size,
  tint,
  cornerRadius,
  height,
  leadingIcon,
  trailingIcon,
  className = '',
  style,
  children,
  ...rest
}: LGButtonProps) {
  const { config, colors, reduceTransparency } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const metrics = LGControlMetrics[resolvedSize];
  const resolvedTint = tint ?? overrides.tint;
  const resolvedHeight = resolveControlHeight(height, overrides, metrics.height);
  const resolvedRadius = resolveCornerRadius(cornerRadius, overrides, 8, config);
  const fallbackFg = prominentFallbackForeground(resolvedTint ?? colors.accent, colors.windowBase, reduceTransparency);

  const btnStyle: React.CSSProperties = {
    height: resolvedHeight,
    padding: kind === 'plain' || kind === 'borderless' ? `0 ${metrics.padX - 2}px` : `0 ${metrics.padX}px`,
    borderRadius: resolvedRadius,
    fontSize: metrics.fontSize * config.fontScale,
    ...(resolvedTint ? ({ '--lg-btn-tint': resolvedTint } as React.CSSProperties) : undefined),
    '--lg-btn-fallback-fg': fallbackFg,
    ...style,
  } as React.CSSProperties;

  return (
    <button
      type={rest.type ?? 'button'}
      className={`lg-btn lg-btn--${kind} lg-focusable ${className}`}
      style={btnStyle}
      {...rest}
    >
      {leadingIcon && <LGIcon name={leadingIcon} size={metrics.iconSize} />}
      {children}
      {trailingIcon && <LGIcon name={trailingIcon} size={metrics.iconSize} />}
    </button>
  );
}

export type LGPillTone = 'neutral' | 'accent' | 'danger' | 'success' | 'warning';

export function LGPillButton({
  children,
  tone = 'neutral',
  leadingIcon,
  size = 'small',
  tint,
  cornerRadius,
  onClick,
  disabled,
  className = '',
  style,
}: {
  children: React.ReactNode;
  tone?: LGPillTone;
  leadingIcon?: string;
  size?: LGControlSize;
  tint?: string;
  cornerRadius?: number;
  onClick?: () => void;
  disabled?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const toneColor =
    tint ??
    overrides.tint ??
    (tone === 'accent'
      ? colors.accent
      : tone === 'danger'
        ? colors.danger
        : tone === 'success'
          ? colors.success
          : tone === 'warning'
            ? colors.warning
            : undefined);
  return (
    <LGButton
      kind={tone === 'neutral' ? 'bordered' : 'prominent'}
      size={size}
      tint={toneColor}
      cornerRadius={cornerRadius ?? 999}
      leadingIcon={leadingIcon}
      onClick={onClick}
      disabled={disabled}
      className={className}
      style={style}
    >
      {children}
    </LGButton>
  );
}

export function LGIconButton({
  icon,
  label,
  tooltip,
  size = 28,
  tint,
  cornerRadius,
  active = false,
  onClick,
  disabled,
  className = '',
  style,
}: {
  icon: string;
  label: string;
  tooltip?: string;
  size?: number;
  tint?: string;
  cornerRadius?: number;
  active?: boolean;
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => void;
  disabled?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint;
  const r = cornerRadius ?? (overrides.cornerRadius !== undefined ? overrides.cornerRadius : scaledRadius(8, config));
  const btn = (
    <button
      type="button"
      className={`lg-icon-btn lg-focusable ${className}`}
      data-active={active ? 'true' : 'false'}
      aria-label={label}
      disabled={disabled}
      onClick={onClick}
      style={{
        width: size,
        height: size,
        borderRadius: r,
        ...(resolvedTint ? ({ '--lg-icon-tint': resolvedTint } as React.CSSProperties) : undefined),
        ...style,
      }}
    >
      <LGIcon name={icon} size={Math.round(size * 0.52)} />
    </button>
  );
  return tooltip === '' ? btn : <LGTooltip text={tooltip ?? label}>{btn}</LGTooltip>;
}

export function LGFloatingActionButton({
  icon,
  label,
  size = 44,
  tone = 'chrome',
  tint,
  onClick,
  className = '',
  style,
}: {
  icon: string;
  label: string;
  size?: number;
  tone?: 'chrome' | 'adaptive' | 'darkOverlay';
  tint?: string;
  onClick?: () => void;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const effectiveTint = tint ?? overrides.tint;
  return (
    <LGTooltip text={label}>
      <button
        type="button"
        onClick={onClick}
        aria-label={label}
        className={`lg-floating-glass lg-fab lg-focusable ${className}`}
        data-tone={tone}
        style={{
          width: size,
          height: size,
          borderRadius: overrides.cornerRadius ?? 999,
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          cursor: 'pointer',
          color: tone === 'darkOverlay' ? '#FFFFFF' : effectiveTint ?? colors.accent,
          ...({ '--lg-fab-tint': effectiveTint ?? colors.accent } as React.CSSProperties),
          ...style,
        }}
      >
        <LGIcon name={icon} size={Math.round(size * 0.44)} strokeWidth={2} />
      </button>
    </LGTooltip>
  );
}

export function LGCopyButton({ value, label = '复制' }: { value: string; label?: string }) {
  const [copied, setCopied] = useState(false);
  const timerRef = useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(timerRef.current), []);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(value);
    } catch {
      // Fallback ignored in restricted clipboard contexts
    }
    setCopied(true);
    window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(() => setCopied(false), 1600);
  };

  return (
    <LGIconButton
      icon={copied ? 'check' : 'copy'}
      label={copied ? '已复制' : label}
      tooltip={copied ? '已复制' : label}
      size={24}
      active={copied}
      onClick={handleCopy}
    />
  );
}

// MARK: - Async Action Button (double-tap guard + status transitions)

export function LGActionButton({
  title,
  pendingTitle = '处理中…',
  successTitle = '已完成',
  failureTitle = '操作失败',
  icon = 'arrowRight',
  tint,
  size,
  variant = 'tinted',
  onAction,
  className = '',
  style,
}: {
  title: string;
  pendingTitle?: string;
  successTitle?: string;
  failureTitle?: string;
  icon?: string;
  tint?: string;
  size?: LGControlSize;
  variant?: LGGlassVariant;
  onAction: () => Promise<void> | void;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config, isDark } = useLGTheme();
  const overrides = useLGOverrides();
  const [phase, setPhase] = useState<'idle' | 'pending' | 'success' | 'failure'>('idle');
  const timerRef = useRef<number | undefined>(undefined);
  const mountedRef = useRef(true);
  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
      window.clearTimeout(timerRef.current);
    };
  }, []);

  const resolvedSize = size ?? overrides.controlSize ?? 'regular';
  const activeTint =
    phase === 'success'
      ? colors.success
      : phase === 'failure'
        ? colors.danger
        : tint ?? overrides.tint ?? colors.accent;
  const resolvedVariant: LGGlassVariant = phase === 'success' || phase === 'failure' ? 'tinted' : variant;
  const baseH = resolvedSize === 'small' ? 32 : resolvedSize === 'large' ? 44 : 38;
  const h = resolveControlHeight(undefined, overrides, baseH);
  const label = phase === 'pending' ? pendingTitle : phase === 'success' ? successTitle : phase === 'failure' ? failureTitle : title;
  const r = resolveCornerRadius(undefined, overrides, h / 2, config);

  const run = async () => {
    if (phase === 'pending') return;
    window.clearTimeout(timerRef.current);
    setPhase('pending');
    try {
      await onAction();
      if (!mountedRef.current) return;
      setPhase('success');
    } catch {
      if (!mountedRef.current) return;
      setPhase('failure');
    }
    timerRef.current = window.setTimeout(() => {
      if (mountedRef.current) setPhase('idle');
    }, 1800);
  };

  return (
    <LGGlassSurface
      variant={resolvedVariant}
      tint={activeTint}
      cornerRadius={r}
      padding={0}
      className={`${phase !== 'pending' ? 'lg-action-btn-surface' : ''} ${className}`}
      style={{ display: 'inline-flex', borderRadius: r, ...style }}
    >
      <button
        type="button"
        onClick={run}
        disabled={phase === 'pending'}
        className="lg-action-btn lg-focusable"
        style={{
          display: 'inline-flex',
          alignItems: 'center',
          gap: 7,
          height: h,
          padding: '0 16px',
          border: 'none',
          background: 'transparent',
          cursor: phase === 'pending' ? 'wait' : 'pointer',
          borderRadius: r,
          fontSize: LGControlMetrics[resolvedSize].fontSize * config.fontScale,
          fontWeight: 600,
          color:
            phase === 'success'
              ? colors.success
              : phase === 'failure'
                ? colors.danger
                : isDark
                  ? '#FFFFFF'
                  : activeTint,
        }}
      >
        {phase === 'pending' ? (
          <LGIcon name="refresh" size={14} style={{ animation: 'lg-spin 0.8s linear infinite' }} />
        ) : (
          <LGIcon name={phase === 'success' ? 'check' : phase === 'failure' ? 'error' : icon} size={14} />
        )}
        <span>{label}</span>
      </button>
    </LGGlassSurface>
  );
}

// MARK: - Slide To Confirm (stationary track + pointer capture; works identically with glass ON or OFF)

export function LGSlideToConfirm({
  title = '滑动以确认',
  pendingTitle = '正在确认…',
  confirmedTitle = '已确认',
  icon = 'chevronRight',
  tint,
  size = 'regular',
  resetAfterMs = 2000,
  onConfirm,
}: {
  title?: string;
  pendingTitle?: string;
  confirmedTitle?: string;
  icon?: string;
  tint?: string;
  size?: LGControlSize;
  resetAfterMs?: number | null;
  onConfirm: () => Promise<void> | void;
}) {
  const { colors, config, isDark } = useLGTheme();
  const [phase, setPhase] = useState<'idle' | 'dragging' | 'confirming' | 'confirmed'>('idle');
  const [dragOffset, setDragOffset] = useState(0);
  const trackRef = useRef<HTMLDivElement | null>(null);
  const dragOriginRef = useRef<{ startX: number; maxTravel: number; lastX: number; lastT: number; velocity: number } | null>(null);
  const dragOffsetRef = useRef(0);
  const timerRef = useRef<number | undefined>(undefined);
  const mountedRef = useRef(true);

  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
      window.clearTimeout(timerRef.current);
    };
  }, []);

  const trackHeight = size === 'small' ? 40 : size === 'large' ? 54 : 46;
  const thumbInset = 4;
  const thumbDiameter = trackHeight - thumbInset * 2;
  const resolvedTint = phase === 'confirmed' ? colors.success : tint ?? colors.accent;
  const trackRadius = scaledRadius(trackHeight / 2, config);
  const label = phase === 'confirming' ? pendingTitle : phase === 'confirmed' ? confirmedTitle : title;

  const commit = async (maxTravel: number) => {
    dragOffsetRef.current = maxTravel;
    setDragOffset(maxTravel);
    setPhase('confirming');
    try {
      await onConfirm();
      if (!mountedRef.current) return;
      setPhase('confirmed');
      if (resetAfterMs !== null) {
        timerRef.current = window.setTimeout(() => {
          if (!mountedRef.current) return;
          dragOffsetRef.current = 0;
          setDragOffset(0);
          setPhase('idle');
        }, resetAfterMs);
      }
    } catch {
      if (!mountedRef.current) return;
      dragOffsetRef.current = 0;
      setDragOffset(0);
      setPhase('idle');
    }
  };

  const onPointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (phase !== 'idle') return;
    const rect = trackRef.current?.getBoundingClientRect();
    if (!rect) return;
    const localX = e.clientX - rect.left;
    if (!LGSlideToConfirmMath.isThumbHit(localX, thumbInset, thumbDiameter, 10)) return;
    const maxTravel = Math.max(1, rect.width - thumbDiameter - thumbInset * 2);
    dragOriginRef.current = { startX: e.clientX, maxTravel, lastX: e.clientX, lastT: performance.now(), velocity: 0 };
    dragOffsetRef.current = 0;
    e.currentTarget.setPointerCapture(e.pointerId);
    setPhase('dragging');
  };

  const onPointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (phase !== 'dragging' || !dragOriginRef.current) return;
    const origin = dragOriginRef.current;
    const now = performance.now();
    const dt = Math.max(1, now - origin.lastT);
    origin.velocity = ((e.clientX - origin.lastX) / dt) * 1000;
    origin.lastX = e.clientX;
    origin.lastT = now;
    const next = LGSlideToConfirmMath.constrainedOffset(e.clientX - origin.startX, origin.maxTravel);
    dragOffsetRef.current = next;
    setDragOffset(next);
  };

  const onPointerUp = (e: React.PointerEvent<HTMLDivElement>) => {
    if (phase !== 'dragging' || !dragOriginRef.current) return;
    const { maxTravel, velocity } = dragOriginRef.current;
    const liveOffset = dragOffsetRef.current;
    dragOriginRef.current = null;
    try {
      e.currentTarget.releasePointerCapture(e.pointerId);
    } catch {
      // ignore if already released
    }
    if (LGSlideToConfirmMath.shouldComplete(liveOffset, maxTravel, velocity)) {
      void commit(maxTravel);
    } else {
      dragOffsetRef.current = 0;
      setDragOffset(0);
      setPhase('idle');
    }
  };

  const maxTravelEstimate =
    dragOriginRef.current?.maxTravel ??
    Math.max(1, (trackRef.current?.clientWidth ?? 260) - thumbDiameter - thumbInset * 2);
  const progress = Math.min(1, Math.max(0, dragOffset / maxTravelEstimate));

  return (
    <LGGlassSurface
      variant="regular"
      cornerRadius={trackRadius}
      padding={0}
      style={{ borderRadius: trackRadius, width: '100%' }}
    >
      <div
        ref={trackRef}
        role="button"
        tabIndex={0}
        aria-label={`${title}（回车键可直接确认）`}
        className="lg-focusable"
        onKeyDown={(e) => {
          if ((e.key === 'Enter' || e.key === ' ') && phase === 'idle') {
            e.preventDefault();
            void commit(maxTravelEstimate);
          }
        }}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerUp}
        style={{
          position: 'relative',
          height: trackHeight,
          borderRadius: trackRadius,
          overflow: 'hidden',
          userSelect: 'none',
          touchAction: 'pan-y',
          cursor: phase === 'dragging' ? 'grabbing' : phase === 'idle' ? 'grab' : 'default',
          display: 'flex',
          alignItems: 'center',
        }}
      >
        {/* Dedicated thumb hit-zone restricts touch-action: none to the thumb while letting empty track pan vertically */}
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 0,
            top: 0,
            bottom: 0,
            width: thumbDiameter + thumbInset * 2 + 12,
            touchAction: 'none',
            pointerEvents: phase === 'idle' ? 'auto' : 'none',
            zIndex: 2,
          }}
        />
        {/* Progress fill matches track corner radius */}
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 0,
            top: 0,
            bottom: 0,
            width: Math.max(trackHeight, dragOffset + thumbDiameter + thumbInset * 2),
            maxWidth: '100%',
            borderRadius: trackRadius,
            background: `color-mix(in srgb, ${resolvedTint} ${phase === 'confirmed' ? 26 : Math.round(14 + progress * 16)}%, transparent)`,
            pointerEvents: 'none',
            transition: phase === 'dragging' ? 'none' : 'width 260ms var(--lg-spring-ease), background 200ms ease',
          }}
        />
        <span
          style={{
            position: 'relative',
            flex: 1,
            textAlign: 'center',
            paddingLeft: thumbDiameter + 8,
            paddingRight: 16,
            fontSize: LGControlMetrics[size].fontSize * config.fontScale,
            fontWeight: 600,
            color: phase === 'confirmed' ? colors.success : 'var(--lg-fg)',
            opacity: phase === 'dragging' ? Math.max(0.25, 1 - progress * 0.9) : 1,
            pointerEvents: 'none',
          }}
        >
          {label}
        </span>
        {/* Stationary gesture ownership: thumb is purely visual */}
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: thumbInset,
            top: thumbInset,
            width: thumbDiameter,
            height: thumbDiameter,
            borderRadius: '50%',
            transform: `translate3d(${dragOffset}px, 0, 0)`,
            transition: phase === 'dragging' ? 'none' : 'transform 280ms var(--lg-spring-ease)',
            pointerEvents: 'none',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            background: isDark
              ? `linear-gradient(to bottom, ${resolvedTint}, color-mix(in srgb, ${resolvedTint} 78%, #000))`
              : `linear-gradient(to bottom, #ffffff, color-mix(in srgb, ${resolvedTint} 18%, #ffffff))`,
            border: '1px solid rgba(255, 255, 255, 0.78)',
            boxShadow: `0 2px 8px color-mix(in srgb, ${resolvedTint} 34%, transparent)`,
            color: isDark ? '#FFFFFF' : resolvedTint,
          }}
        >
          {phase === 'confirming' ? (
            <LGIcon name="refresh" size={16} style={{ animation: 'lg-spin 0.8s linear infinite' }} />
          ) : (
            <LGIcon name={phase === 'confirmed' ? 'check' : icon} size={17} strokeWidth={2.2} />
          )}
        </div>
      </div>
    </LGGlassSurface>
  );
}
