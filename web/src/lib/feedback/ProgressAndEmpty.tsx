import React, { useEffect, useId, useState } from 'react';
import { mixLinear, parseHex, toHex } from '../core/color.ts';
import { LGIcon } from '../core/icons.tsx';
import { scaledRadius } from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGButton } from '../controls/Buttons.tsx';

function auroraGradientStart(color: string, secondary: string): string {
  const parsedColor = parseHex(color);
  const parsedSecondary = parseHex(secondary);
  if (parsedColor && parsedSecondary) {
    return toHex(mixLinear(parsedColor, parsedSecondary, 0.22));
  }
  return `color-mix(in srgb, ${color} 78%, ${secondary})`;
}

export function LGGradientProgressBar({
  progress,
  height = 8,
  tint,
  glow = true,
  className = '',
  style,
}: {
  progress: number;
  height?: number;
  tint?: string;
  glow?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark, usesDynamicGlass, config } = useLGTheme();
  const overrides = useLGOverrides();
  const safeProgress = Number.isFinite(progress) ? progress : 0;
  const pct = Math.min(100, Math.max(0, safeProgress * 100));
  const c = tint ?? overrides.tint ?? colors.accent;
  const isDefaultAccent = c === colors.accent;
  const fillGradient = isDefaultAccent
    ? `linear-gradient(90deg, ${colors.accentSecondary}, ${c})`
    : `linear-gradient(90deg, color-mix(in srgb, ${c} 78%, ${colors.accentSecondary}), ${c})`;
  const haloAlpha = Math.min(100, Math.max(0, Math.round(42 * config.shadowIntensity)));
  const topHairline = `inset 0 0.6px 0 rgba(255, 255, 255, ${isDark ? 0.28 : 0.45})`;
  const instant = config.motion === 'instant';

  const trackStyle: React.CSSProperties = usesDynamicGlass
    ? {
        background: isDark
          ? 'rgba(255, 255, 255, 0.11)'
          : 'color-mix(in srgb, var(--lg-fg) 7.5%, rgba(255, 255, 255, 0.32))',
        border: `0.5px solid ${isDark ? 'rgba(255, 255, 255, 0.14)' : 'rgba(255, 255, 255, 0.52)'}`,
        boxShadow: 'none',
      }
    : {
        background: `color-mix(in srgb, var(--lg-fg) ${isDark ? 16 : 11}%, transparent)`,
        border: 'none',
        boxShadow: 'none',
      };

  const fillStyle: React.CSSProperties = usesDynamicGlass
    ? {
        backgroundColor: 'transparent',
        backgroundImage: fillGradient,
        boxShadow:
          pct <= 0
            ? 'none'
            : glow && haloAlpha > 0
              ? `${topHairline}, 0 2px 9px color-mix(in srgb, ${c} ${haloAlpha}%, transparent)`
              : topHairline,
      }
    : {
        backgroundColor: c,
        backgroundImage: 'none',
        boxShadow: 'none',
      };

  return (
    <div
      className={`lg-progress-track ${className}`.trim()}
      data-glass={usesDynamicGlass ? 'true' : 'false'}
      style={{
        width: '100%',
        height,
        borderRadius: 999,
        ...trackStyle,
        ...style,
      }}
    >
      <div
        className="lg-progress-fill"
        data-glass={usesDynamicGlass ? 'true' : 'false'}
        style={{
          height: '100%',
          width: `${pct}%`,
          borderRadius: 999,
          transition: instant ? 'none' : 'width 260ms var(--lg-motion-ease)',
          ...fillStyle,
        }}
      />
    </div>
  );
}

export function LGProgress({
  progress,
  status = 'normal',
  label,
  showsPercent = true,
  variant = 'line',
  size,
  lineWidth,
  tint,
  glow = true,
  className = '',
  style,
}: {
  progress: number;
  status?: 'normal' | 'success' | 'warning' | 'danger';
  label?: string;
  showsPercent?: boolean;
  variant?: 'line' | 'circle' | 'dashboard';
  size?: number;
  lineWidth?: number;
  tint?: string;
  glow?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const { colors, isDark, usesDynamicGlass, config } = useLGTheme();
  const overrides = useLGOverrides();
  const safeProgress = Number.isFinite(progress) ? Math.min(1, Math.max(0, progress)) : 0;
  const pct = Math.round(safeProgress * 100);
  const c =
    status === 'success'
      ? colors.success
      : status === 'warning'
        ? colors.warning
        : status === 'danger'
          ? colors.danger
          : (tint ?? overrides.tint ?? colors.accent);

  if (variant === 'line') {
    return (
      <div
        role="progressbar"
        aria-label={label ?? '进度'}
        aria-valuenow={pct}
        aria-valuemin={0}
        aria-valuemax={100}
        className={`lg-progress ${className}`.trim()}
        data-glass={usesDynamicGlass ? 'true' : 'false'}
        style={{ display: 'flex', flexDirection: 'column', gap: 5, width: '100%', ...style }}
      >
        {(label || showsPercent) && (
          <div className="lg-row" style={{ justifyContent: 'space-between', fontSize: 12 }}>
            <span className="lg-muted">{label ?? ''}</span>
            {showsPercent && <span className="lg-tabular" style={{ fontWeight: 600, color: c }}>{pct}%</span>}
          </div>
        )}
        <LGGradientProgressBar progress={safeProgress} height={lineWidth ?? 8} tint={c} glow={glow} />
      </div>
    );
  }

  const isDashboard = variant === 'dashboard';
  const resolvedSize = size ?? (isDashboard ? 108 : 96);
  const stroke = lineWidth ?? 8;
  const cx = resolvedSize / 2;
  const cy = resolvedSize / 2;
  const r = Math.max(2, (resolvedSize - stroke) / 2);
  const sweep = isDashboard ? 0.75 : 1;
  const startDeg = isDashboard ? 135 : -90;
  const circ = 2 * Math.PI * r;
  const trackLen = circ * sweep;
  const activeLen = trackLen * safeProgress;
  const gradId = `lg-progress-arc-${uid}`;
  const gradStart = c === colors.accent ? colors.accentSecondary : auroraGradientStart(c, colors.accentSecondary);
  const haloAlpha = Math.min(100, Math.max(0, Math.round(36 * config.shadowIntensity)));
  const dashTransition = config.motion === 'instant' ? 'none' : 'stroke-dasharray 280ms var(--lg-motion-ease)';
  const showActive = safeProgress > 0.002;

  return (
    <div
      role="progressbar"
      aria-label={label ?? '进度'}
      aria-valuenow={pct}
      aria-valuemin={0}
      aria-valuemax={100}
      className={`lg-progress lg-progress--${variant} ${className}`.trim()}
      data-glass={usesDynamicGlass ? 'true' : 'false'}
      style={{ display: 'inline-flex', flexDirection: 'column', alignItems: 'center', gap: 4, ...style }}
    >
      <div style={{ position: 'relative', width: resolvedSize, height: resolvedSize }}>
        <svg
          width={resolvedSize}
          height={resolvedSize}
          viewBox={`0 0 ${resolvedSize} ${resolvedSize}`}
          style={{ overflow: 'visible', display: 'block' }}
        >
          {usesDynamicGlass && (
            <defs>
              <linearGradient id={gradId} x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stopColor={gradStart} />
                <stop offset="100%" stopColor={c} />
              </linearGradient>
            </defs>
          )}

          {/* Track */}
          <circle
            cx={cx}
            cy={cy}
            r={r}
            fill="none"
            stroke={
              usesDynamicGlass
                ? `color-mix(in srgb, var(--lg-fg) ${isDark ? 13 : 8}%, transparent)`
                : `color-mix(in srgb, var(--lg-fg) ${isDark ? 16 : 11}%, transparent)`
            }
            strokeWidth={stroke}
            strokeLinecap="round"
            strokeDasharray={isDashboard ? `${trackLen} ${circ}` : undefined}
            transform={`rotate(${startDeg} ${cx} ${cy})`}
          />

          {/* Active Arc */}
          {showActive && (
            <g>
              {usesDynamicGlass && glow && haloAlpha > 0 && (
                <circle
                  cx={cx}
                  cy={cy}
                  r={r}
                  fill="none"
                  stroke={c}
                  strokeWidth={stroke + 5}
                  strokeLinecap="round"
                  strokeDasharray={`${activeLen} ${circ}`}
                  transform={`rotate(${startDeg} ${cx} ${cy})`}
                  opacity={(haloAlpha / 100) * 0.34}
                  style={{ transition: dashTransition }}
                />
              )}
              <circle
                cx={cx}
                cy={cy}
                r={r}
                fill="none"
                stroke={usesDynamicGlass ? `url(#${gradId})` : c}
                strokeWidth={stroke}
                strokeLinecap="round"
                strokeDasharray={`${activeLen} ${circ}`}
                transform={`rotate(${startDeg} ${cx} ${cy})`}
                style={{ transition: dashTransition }}
              />
            </g>
          )}
        </svg>

        {(showsPercent || label) && (
          <div
            style={{
              position: 'absolute',
              inset: 0,
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              justifyContent: 'center',
              paddingTop: isDashboard ? Math.round(resolvedSize * 0.08) : 0,
              pointerEvents: 'none',
            }}
          >
            {showsPercent && (
              <span
                className="lg-tabular"
                style={{
                  fontSize: Math.max(12, Math.round(resolvedSize * 0.2)),
                  fontWeight: 680,
                  lineHeight: 1.1,
                  color: status === 'normal' ? 'var(--lg-fg)' : c,
                }}
              >
                {pct}%
              </span>
            )}
            {label && (
              <span
                className="lg-text-caption lg-muted"
                style={{
                  marginTop: 2,
                  maxWidth: resolvedSize - stroke * 2 - 10,
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  whiteSpace: 'nowrap',
                }}
              >
                {label}
              </span>
            )}
          </div>
        )}
      </div>
    </div>
  );
}

export function LGProgressRing({
  progress,
  size = 42,
  lineWidth = 4,
  tint,
  label,
  glow = true,
  className = '',
  style,
}: {
  progress: number | null;
  size?: number;
  lineWidth?: number;
  tint?: string;
  label?: string;
  glow?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const { colors, isDark, usesDynamicGlass, config } = useLGTheme();
  const overrides = useLGOverrides();
  const c = tint ?? overrides.tint ?? colors.accent;
  const cx = size / 2;
  const cy = size / 2;
  const r = Math.max(1.5, (size - lineWidth) / 2);
  const circ = 2 * Math.PI * r;
  const frac =
    progress === null
      ? 0.28
      : Math.min(1, Math.max(0, Number.isFinite(progress) ? progress : 0));
  const gradId = `lg-ring-grad-${uid}`;
  const gradStart = c === colors.accent ? colors.accentSecondary : auroraGradientStart(c, colors.accentSecondary);
  const haloAlpha = Math.min(100, Math.max(0, Math.round(36 * config.shadowIntensity)));
  const instant = config.motion === 'instant';
  const dashTransition = instant ? 'none' : 'stroke-dashoffset 280ms var(--lg-motion-ease)';
  const showActive = frac > 0.001;

  return (
    <div
      className={`lg-progress-ring ${className}`.trim()}
      data-glass={usesDynamicGlass ? 'true' : 'false'}
      style={{ display: 'inline-flex', alignItems: 'center', gap: 8, ...style }}
      aria-label={label}
    >
      <svg
        width={size}
        height={size}
        viewBox={`0 0 ${size} ${size}`}
        style={{
          overflow: 'visible',
          flexShrink: 0,
          animation: progress === null && !instant ? 'lg-spin 1s linear infinite' : undefined,
          willChange: progress === null && !instant ? 'transform' : undefined,
        }}
      >
        {usesDynamicGlass && (
          <defs>
            <linearGradient id={gradId} x1="0%" y1="0%" x2="100%" y2="100%">
              <stop offset="0%" stopColor={gradStart} />
              <stop offset="100%" stopColor={c} />
            </linearGradient>
          </defs>
        )}

        {/* Track */}
        <circle
          cx={cx}
          cy={cy}
          r={r}
          fill="none"
          stroke={
            usesDynamicGlass
              ? `color-mix(in srgb, var(--lg-fg) ${isDark ? 13 : 8}%, transparent)`
              : `color-mix(in srgb, var(--lg-fg) ${isDark ? 16 : 11}%, transparent)`
          }
          strokeWidth={lineWidth}
        />

        {/* Active Arc */}
        {showActive && (
          <g>
            {usesDynamicGlass && glow && haloAlpha > 0 && (
              <circle
                cx={cx}
                cy={cy}
                r={r}
                fill="none"
                stroke={c}
                strokeWidth={lineWidth + 5}
                strokeLinecap="round"
                strokeDasharray={circ}
                strokeDashoffset={circ * (1 - frac)}
                transform={`rotate(-90 ${cx} ${cy})`}
                opacity={(haloAlpha / 100) * 0.34}
                style={{ transition: dashTransition }}
              />
            )}
            <circle
              cx={cx}
              cy={cy}
              r={r}
              fill="none"
              stroke={usesDynamicGlass ? `url(#${gradId})` : c}
              strokeWidth={lineWidth}
              strokeLinecap="round"
              strokeDasharray={circ}
              strokeDashoffset={circ * (1 - frac)}
              transform={`rotate(-90 ${cx} ${cy})`}
              style={{ transition: dashTransition }}
            />
          </g>
        )}
      </svg>
      {progress !== null && label && <span className="lg-text-caption lg-tabular">{label}</span>}
    </div>
  );
}

export function LGPulsingGlow({ color, size = 10 }: { color?: string; size?: number }) {
  const { colors } = useLGTheme();
  const c = color ?? colors.success;
  return (
    <span
      className="lg-pulse"
      style={{
        width: size,
        height: size,
        borderRadius: '50%',
        background: c,
        boxShadow: `0 0 0 4px color-mix(in srgb, ${c} 28%, transparent)`,
        display: 'inline-block',
        animation: 'lg-pulse-glow 1.8s ease-in-out infinite',
      }}
    />
  );
}

export function LGSkeleton({ width = '100%', height = 14, radius = 6 }: { width?: number | string; height?: number; radius?: number }) {
  const { config } = useLGTheme();
  return <div className="lg-skeleton lg-shimmer" style={{ width, height, borderRadius: scaledRadius(radius, config) }} />;
}

export function LGSkeletonParagraph({ lines = 3 }: { lines?: number }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 9, width: '100%' }}>
      {Array.from({ length: lines }).map((_, idx) => (
        <LGSkeleton key={idx} width={idx === lines - 1 ? '62%' : '100%'} height={13} />
      ))}
    </div>
  );
}

/** 300ms anti-flash skeleton container matching `LGSkeletonGroup`. */
export function LGSkeletonGroup({
  isLoading,
  delayMs = 300,
  placeholder,
  children,
}: {
  isLoading: boolean;
  delayMs?: number;
  placeholder?: React.ReactNode;
  children: React.ReactNode;
}) {
  const [showSkeleton, setShowSkeleton] = useState(false);
  useEffect(() => {
    if (!isLoading) {
      setShowSkeleton(false);
      return;
    }
    const t = window.setTimeout(() => setShowSkeleton(true), delayMs);
    return () => window.clearTimeout(t);
  }, [isLoading, delayMs]);
  if (isLoading && showSkeleton) return <>{placeholder ?? <LGSkeletonParagraph lines={3} />}</>;
  return <>{children}</>;
}

export function LGEmptyState({
  icon = 'cube',
  title,
  description,
  actionTitle,
  onAction,
}: {
  icon?: string;
  title: string;
  description?: string;
  actionTitle?: string;
  onAction?: () => void;
}) {
  const { colors } = useLGTheme();
  return (
    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: '28px 18px', textAlign: 'center', gap: 8 }}>
      <div
        style={{
          width: 48,
          height: 48,
          borderRadius: 16,
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
          background: `color-mix(in srgb, ${colors.accent} 14%, transparent)`,
          color: colors.accent,
        }}
      >
        <LGIcon name={icon} size={22} />
      </div>
      <div style={{ fontSize: 14, fontWeight: 650 }}>{title}</div>
      {description && <div className="lg-text-callout lg-muted" style={{ maxWidth: 320 }}>{description}</div>}
      {actionTitle && onAction && (
        <LGButton kind="prominent" size="small" onClick={onAction} style={{ marginTop: 6 }}>
          {actionTitle}
        </LGButton>
      )}
    </div>
  );
}

export function LGResult({
  tone = 'success',
  title,
  subtitle,
  actions,
}: {
  tone?: 'info' | 'success' | 'warning' | 'danger';
  title: string;
  subtitle?: string;
  actions?: React.ReactNode;
}) {
  const { colors } = useLGTheme();
  const c = tone === 'success' ? colors.success : tone === 'warning' ? colors.warning : tone === 'danger' ? colors.danger : colors.info;
  const icon = tone === 'success' ? 'success' : tone === 'warning' ? 'warning' : tone === 'danger' ? 'error' : 'info';
  return (
    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', padding: '24px 16px', gap: 8 }}>
      <LGIcon name={icon} size={36} style={{ color: c }} />
      <div style={{ fontSize: 16, fontWeight: 700 }}>{title}</div>
      {subtitle && <div className="lg-text-callout lg-muted">{subtitle}</div>}
      {actions && <div className="lg-row" style={{ marginTop: 8 }}>{actions}</div>}
    </div>
  );
}

export function LGLoadingOverlay({
  isLoading,
  message = '加载中…',
  children,
}: {
  isLoading: boolean;
  message?: string;
  children: React.ReactNode;
}) {
  const { usesDynamicGlass } = useLGTheme();
  return (
    <div style={{ position: 'relative' }}>
      {children}
      {isLoading && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            borderRadius: 12,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 8,
            background: usesDynamicGlass ? 'rgba(var(--lg-window-base-rgb), 0.56)' : 'rgba(var(--lg-window-base-rgb), 0.88)',
            backdropFilter: usesDynamicGlass ? 'blur(12px)' : undefined,
          }}
        >
          <LGProgressRing progress={null} size={30} lineWidth={3} />
          <span className="lg-text-caption lg-muted">{message}</span>
        </div>
      )}
    </div>
  );
}
