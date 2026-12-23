import React, { useEffect, useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { scaledRadius } from '../core/spec.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGButton } from '../controls/Buttons.tsx';

export function LGGradientProgressBar({
  progress,
  height = 8,
  tint,
}: {
  progress: number;
  height?: number;
  tint?: string;
}) {
  const { colors } = useLGTheme();
  const pct = Math.min(100, Math.max(0, progress * 100));
  const c = tint ?? colors.accent;
  return (
    <div style={{ width: '100%', height, borderRadius: 999, background: 'color-mix(in srgb, var(--lg-fg) 10%, transparent)', overflow: 'hidden' }}>
      <div
        style={{
          height: '100%',
          width: `${pct}%`,
          borderRadius: 999,
          background: `linear-gradient(90deg, ${c}, ${colors.accentSecondary})`,
          transition: 'width 260ms var(--lg-motion-ease)',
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
}: {
  progress: number;
  status?: 'normal' | 'success' | 'warning' | 'danger';
  label?: string;
  showsPercent?: boolean;
}) {
  const { colors } = useLGTheme();
  const c = status === 'success' ? colors.success : status === 'warning' ? colors.warning : status === 'danger' ? colors.danger : colors.accent;
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 5, width: '100%' }}>
      {(label || showsPercent) && (
        <div className="lg-row" style={{ justifyContent: 'space-between', fontSize: 12 }}>
          <span className="lg-muted">{label ?? ''}</span>
          {showsPercent && <span className="lg-tabular" style={{ fontWeight: 600, color: c }}>{Math.round(progress * 100)}%</span>}
        </div>
      )}
      <LGGradientProgressBar progress={progress} tint={c} />
    </div>
  );
}

export function LGProgressRing({
  progress,
  size = 42,
  lineWidth = 4,
  tint,
  label,
}: {
  progress: number | null;
  size?: number;
  lineWidth?: number;
  tint?: string;
  label?: string;
}) {
  const { colors } = useLGTheme();
  const c = tint ?? colors.accent;
  const r = (size - lineWidth) / 2;
  const circ = 2 * Math.PI * r;
  const frac = progress === null ? 0.28 : Math.min(1, Math.max(0, progress));
  return (
    <div style={{ display: 'inline-flex', alignItems: 'center', gap: 8 }} aria-label={label}>
      <svg
        width={size}
        height={size}
        style={progress === null ? { animation: 'lg-spin 1s linear infinite' } : undefined}
      >
        <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="color-mix(in srgb, var(--lg-fg) 12%, transparent)" strokeWidth={lineWidth} />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke={c}
          strokeWidth={lineWidth}
          strokeLinecap="round"
          strokeDasharray={circ}
          strokeDashoffset={circ * (1 - frac)}
          transform={`rotate(-90 ${size / 2} ${size / 2})`}
          style={{ transition: 'stroke-dashoffset 280ms var(--lg-motion-ease)' }}
        />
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
