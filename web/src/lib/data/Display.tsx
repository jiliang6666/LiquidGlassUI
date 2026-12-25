import React, { useEffect, useId, useMemo, useRef, useState } from 'react';
import { mixLinear, parseHex, toHex } from '../core/color.ts';
import { LGIcon } from '../core/icons.tsx';
import { LGActivityRingMath, LGAvatarGroupMath, LGBadgeMath, LGGaugeMath, LGTaskProgressMath } from '../core/math.ts';
import { resolveCornerRadius, scaledRadius } from '../core/spec.ts';
import { useLGOverrides, useLGTheme } from '../core/theme.tsx';
import { LGCard, LGPanelGlass } from '../surfaces/Surfaces.tsx';
import { LGCopyButton, LGIconButton } from '../controls/Buttons.tsx';
import { LGGradientProgressBar } from '../feedback/ProgressAndEmpty.tsx';
import { LGSparkline } from '../charts/TrendCharts.tsx';

// MARK: - Internal Motion & Formatting Helpers

function prefersReducedMotion(): boolean {
  return typeof window !== 'undefined' && typeof window.matchMedia === 'function'
    ? window.matchMedia('(prefers-reduced-motion: reduce)').matches
    : false;
}

const numberFormatCache = new Map<string, Intl.NumberFormat>();

function getNumberFormatter(useGrouping: boolean, decimals: number): Intl.NumberFormat {
  const key = `${useGrouping ? 1 : 0}:${decimals}`;
  let fmt = numberFormatCache.get(key);
  if (!fmt) {
    fmt = new Intl.NumberFormat('en-US', {
      useGrouping,
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    });
    numberFormatCache.set(key, fmt);
  }
  return fmt;
}

function quantizeValue(value: number, decimals: number | undefined): number {
  if (decimals === undefined || !Number.isFinite(value)) return value;
  const factor = Math.pow(10, decimals);
  return Math.round(value * factor) / factor;
}

function useAnimatedNumber(
  target: number,
  options: { duration?: number; animateOnMount?: boolean; instant?: boolean; decimals?: number } = {}
): number {
  const { duration = 650, animateOnMount = false, instant = false, decimals } = options;
  const shouldSnap = instant || duration <= 0 || !Number.isFinite(target) || prefersReducedMotion();
  const initialVal = shouldSnap || !animateOnMount ? target : 0;
  const [display, setDisplay] = useState<number>(() => quantizeValue(initialVal, decimals));
  const displayRef = useRef<number>(initialVal);
  const committedRef = useRef<number>(quantizeValue(initialVal, decimals));

  useEffect(() => {
    if (shouldSnap) {
      displayRef.current = target;
      const committed = quantizeValue(target, decimals);
      if (committed !== committedRef.current) {
        committedRef.current = committed;
        setDisplay(committed);
      }
      return;
    }
    const from = displayRef.current;
    if (Math.abs(target - from) < 1e-9) {
      displayRef.current = target;
      const committed = quantizeValue(target, decimals);
      if (committed !== committedRef.current) {
        committedRef.current = committed;
        setDisplay(committed);
      }
      return;
    }
    let rafId = 0;
    const start = performance.now();
    const tick = (now: number) => {
      const elapsed = now - start;
      const t = Math.min(1, elapsed / duration);
      const eased = 1 - Math.pow(1 - t, 3);
      const next = t >= 1 ? target : from + (target - from) * eased;
      displayRef.current = next;
      const committed = quantizeValue(next, decimals);
      if (committed !== committedRef.current) {
        committedRef.current = committed;
        setDisplay(committed);
      }
      if (t < 1) {
        rafId = requestAnimationFrame(tick);
      }
    };
    rafId = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(rafId);
  }, [target, duration, shouldSnap, decimals]);

  return display;
}

function useAnimatedNumbers(
  targets: readonly number[],
  options: { duration?: number; animateOnMount?: boolean; instant?: boolean } = {}
): number[] {
  const { duration = 700, animateOnMount = false, instant = false } = options;
  const shouldSnap = instant || duration <= 0 || prefersReducedMotion();
  const targetsKey = targets.map((v) => (Number.isFinite(v) ? v : 0)).join(',');

  const [values, setValues] = useState<number[]>(() =>
    targets.map((v) => (shouldSnap || !animateOnMount ? (Number.isFinite(v) ? v : 0) : 0))
  );
  const currentRef = useRef<number[]>(values);

  useEffect(() => {
    const safeTargets = targets.map((v) => (Number.isFinite(v) ? v : 0));
    if (shouldSnap) {
      const same =
        currentRef.current.length === safeTargets.length &&
        safeTargets.every((v, i) => Math.abs(v - currentRef.current[i]) < 1e-9);
      if (!same) {
        currentRef.current = safeTargets;
        setValues(safeTargets);
      }
      return;
    }
    const from = safeTargets.map((_, i) => currentRef.current[i] ?? 0);
    const unchanged =
      currentRef.current.length === safeTargets.length &&
      safeTargets.every((v, i) => Math.abs(v - from[i]) < 1e-9);
    if (unchanged) {
      return;
    }
    let rafId = 0;
    const start = performance.now();
    const tick = (now: number) => {
      const t = Math.min(1, (now - start) / duration);
      const eased = 1 - Math.pow(1 - t, 3);
      const next = safeTargets.map((to, i) => (t >= 1 ? to : from[i] + (to - from[i]) * eased));
      currentRef.current = next;
      setValues(next);
      if (t < 1) rafId = requestAnimationFrame(tick);
    };
    rafId = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(rafId);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [targetsKey, duration, shouldSnap]);

  return values;
}

interface ParsedMetricValue {
  num: number;
  leading: string;
  trailing: string;
  decimals: number;
  useGrouping: boolean;
}

function parseAnimatableValue(value: string | number | undefined): ParsedMetricValue | null {
  if (typeof value === 'number') {
    if (!Number.isFinite(value)) return null;
    const frac = String(value).split('.')[1];
    return {
      num: value,
      leading: '',
      trailing: '',
      decimals: frac ? Math.min(4, frac.length) : 0,
      useGrouping: Math.abs(value) >= 1000,
    };
  }
  if (typeof value !== 'string') return null;
  const trimmed = value.trim();
  const match = trimmed.match(/^([^0-9+-]*?)([+-]?\d{1,3}(?:,\d{3})*(?:\.\d+)?|[+-]?\d+(?:\.\d+)?)(.*)$/);
  if (!match) return null;
  const [, leading, rawNum, trailing] = match;
  // Do not animate compound numeric strings like "2026-04-01", "v1.2.0", or "12 / 24"
  if (/\d/.test(trailing)) return null;
  const cleaned = rawNum.replace(/,/g, '');
  const num = Number(cleaned);
  if (!Number.isFinite(num)) return null;
  const decPart = cleaned.split('.')[1];
  return {
    num,
    leading,
    trailing,
    decimals: decPart ? decPart.length : 0,
    useGrouping: rawNum.includes(','),
  };
}

function resolveTrendDirection(
  trend?: string,
  explicit?: 'up' | 'down' | 'flat'
): 'up' | 'down' | 'flat' {
  if (explicit) return explicit;
  if (!trend) return 'flat';
  const t = trend.trim();
  if (!t || t === '—' || t === '-' || t === '0' || t === '持平' || t === '无变化') return 'flat';
  const numMatch = t.match(/([+-]?\d+(?:\.\d+)?)/);
  if (numMatch && Number.parseFloat(numMatch[1]) === 0) return 'flat';
  if (t.startsWith('-') || t.startsWith('↓') || t.startsWith('↘')) return 'down';
  if (t.startsWith('+') || t.startsWith('↑') || t.startsWith('↗')) return 'up';
  return 'flat';
}

// MARK: - LGRollingNumber / LGCountUp

export interface LGRollingNumberProps {
  value: number;
  duration?: number;
  decimals?: number;
  useGrouping?: boolean;
  prefix?: string;
  suffix?: string;
  formatter?: (value: number) => string;
  animateOnMount?: boolean;
  className?: string;
  style?: React.CSSProperties;
}

export const LGRollingNumber = React.memo(function LGRollingNumber({
  value,
  duration = 650,
  decimals,
  useGrouping = true,
  prefix = '',
  suffix = '',
  formatter,
  animateOnMount = false,
  className = '',
  style,
}: LGRollingNumberProps) {
  const { config } = useLGTheme();
  const resolvedDecimals = useMemo(() => {
    if (decimals !== undefined) return Math.max(0, Math.floor(decimals));
    if (!Number.isFinite(value) || Number.isInteger(value)) return 0;
    const part = String(value).split('.')[1];
    return part ? Math.min(4, part.length) : 0;
  }, [decimals, value]);

  const display = useAnimatedNumber(value, {
    duration,
    animateOnMount,
    instant: config.motion === 'instant',
    decimals: formatter ? decimals : resolvedDecimals,
  });

  const formatted = formatter
    ? formatter(display)
    : Number.isFinite(display)
      ? getNumberFormatter(useGrouping, resolvedDecimals).format(display)
      : '—';

  return (
    <span className={`lg-tabular ${className}`.trim()} style={style}>
      {prefix}
      {formatted}
      {suffix}
    </span>
  );
});

export const LGCountUp = LGRollingNumber;

// MARK: - SectionHeader & KeyValueRow

export function LGSectionHeader({
  title,
  subtitle,
  icon,
  trailing,
}: {
  title: string;
  subtitle?: string;
  icon?: string;
  trailing?: React.ReactNode;
}) {
  const { colors } = useLGTheme();
  return (
    <div style={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 8, width: '100%', marginBottom: 10 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, flex: '1 1 180px', minWidth: 0 }}>
        {icon && <LGIcon name={icon} size={15} style={{ color: colors.accent }} />}
        <div style={{ flex: 1, minWidth: 0 }}>
          <h2 style={{ margin: 0, fontSize: 14, fontWeight: 650, letterSpacing: '-0.01em' }}>{title}</h2>
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
      </div>
      {trailing && <div style={{ flexShrink: 0, maxWidth: '100%' }}>{trailing}</div>}
    </div>
  );
}

export function LGKeyValueRow({
  label,
  value,
  copyable = false,
}: {
  label: string;
  value: string;
  copyable?: boolean;
}) {
  return (
    <div className="lg-row" style={{ justifyContent: 'space-between', padding: '5px 0', gap: 12 }}>
      <span className="lg-text-callout lg-muted">{label}</span>
      <span className="lg-row" style={{ gap: 4 }}>
        <span className="lg-text-callout lg-tabular" style={{ fontWeight: 550 }}>{value}</span>
        {copyable && <LGCopyButton value={value} label={`复制 ${label}`} />}
      </span>
    </div>
  );
}

// MARK: - Avatar, AvatarGroup, Badge, IconBadge

export function LGAvatar({
  name,
  src,
  size = 34,
  tint,
  status,
}: {
  name: string;
  src?: string;
  size?: number;
  tint?: string;
  status?: 'online' | 'busy' | 'offline';
}) {
  const { colors } = useLGTheme();
  const c = tint ?? colors.accent;
  const initials = name.trim().slice(0, 2).toUpperCase();
  const isCJK = /[\u4e00-\u9fff]/.test(initials);
  const statusColor = status === 'online' ? colors.success : status === 'busy' ? colors.warning : 'var(--lg-fg-subtle)';
  return (
    <span style={{ position: 'relative', display: 'inline-flex', width: size, height: size, flexShrink: 0 }}>
      {src ? (
        <img
          src={src}
          alt={name}
          style={{ width: size, height: size, borderRadius: '50%', objectFit: 'cover', border: '1.5px solid rgba(255,255,255,0.65)' }}
        />
      ) : (
        <span
          style={{
            width: size,
            height: size,
            borderRadius: '50%',
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: Math.round(size * (isCJK && initials.length > 1 ? 0.31 : 0.36)),
            fontWeight: 650,
            letterSpacing: isCJK ? '-0.02em' : undefined,
            color: '#FFFFFF',
            background: `linear-gradient(135deg, ${c}, color-mix(in srgb, ${c} 68%, #101318))`,
            border: '1.5px solid rgba(255,255,255,0.65)',
          }}
        >
          {initials}
        </span>
      )}
      {status && (
        <span
          style={{
            position: 'absolute',
            right: 0,
            bottom: 0,
            width: Math.max(8, Math.round(size * 0.28)),
            height: Math.max(8, Math.round(size * 0.28)),
            borderRadius: '50%',
            background: statusColor,
            border: '1.5px solid var(--lg-window-base)',
          }}
        />
      )}
    </span>
  );
}

export function LGAvatarGroup({
  members,
  maxVisible = 4,
  size = 32,
}: {
  members: ReadonlyArray<{ id: string; name: string; tint?: string }>;
  maxVisible?: number;
  size?: number;
}) {
  const { visible, overflow } = LGAvatarGroupMath.split(members, maxVisible);
  return (
    <div style={{ display: 'inline-flex', alignItems: 'center' }}>
      {visible.map((m, i) => (
        <span key={m.id} style={{ marginLeft: i === 0 ? 0 : -Math.round(size * 0.28) }}>
          <LGAvatar name={m.name} size={size} tint={m.tint} />
        </span>
      ))}
      {overflow > 0 && (
        <span
          className="lg-tabular"
          style={{
            marginLeft: -Math.round(size * 0.28),
            width: size,
            height: size,
            borderRadius: '50%',
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: 11,
            fontWeight: 700,
            background: 'var(--lg-selection-fill)',
            border: '1.5px solid var(--lg-window-base)',
          }}
        >
          +{overflow}
        </span>
      )}
    </div>
  );
}

export function LGBadge({ count, maxCount = 99, tint, soft = false }: { count: number; maxCount?: number; tint?: string; soft?: boolean }) {
  const { colors, isDark } = useLGTheme();
  const c = tint ?? colors.danger;
  return (
    <span
      className="lg-tabular"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        minWidth: 19,
        height: 18,
        padding: '0 6px',
        borderRadius: 999,
        fontSize: 11,
        fontWeight: 700,
        background: soft ? `color-mix(in srgb, ${c} ${isDark ? 26 : 16}%, transparent)` : c,
        color: soft ? c : '#FFFFFF',
      }}
    >
      {LGBadgeMath.formatCount(count, maxCount)}
    </span>
  );
}

export const LGIconBadge = React.memo(function LGIconBadge({
  icon = 'cube',
  imageSrc,
  imageAlt = '',
  tint,
  size = 34,
}: {
  icon?: string;
  imageSrc?: string;
  imageAlt?: string;
  tint?: string;
  size?: number;
}) {
  const { colors } = useLGTheme();
  const [failedSrc, setFailedSrc] = useState<string | null>(null);
  const c = tint ?? colors.accent;
  const showImg = Boolean(imageSrc) && failedSrc !== imageSrc;
  return (
    <span
      style={{
        width: size,
        height: size,
        flexShrink: 0,
        borderRadius: Math.round(size * 0.28),
        overflow: 'hidden',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: `color-mix(in srgb, ${c} 16%, transparent)`,
        color: c,
        border: `0.6px solid color-mix(in srgb, ${c} 28%, transparent)`,
      }}
    >
      {showImg ? (
        <img
          src={imageSrc}
          alt={imageAlt}
          loading="lazy"
          decoding="async"
          onError={() => setFailedSrc(imageSrc ?? null)}
          style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }}
        />
      ) : (
        <LGIcon name={icon} size={Math.round(size * 0.5)} />
      )}
    </span>
  );
});

// MARK: - Metrics, Statistic, Countdown

export function LGStatPill({ label, value, tint }: { label: string; value: string; tint?: string }) {
  const { colors } = useLGTheme();
  const c = tint ?? colors.accent;
  return (
    <div className="lg-subtle-fill lg-row" style={{ display: 'inline-flex', gap: 6, padding: '4px 10px', borderRadius: 999 }}>
      <span className="lg-text-caption lg-muted">{label}</span>
      <span className="lg-tabular" style={{ fontSize: 12, fontWeight: 700, color: c }}>{value}</span>
    </div>
  );
}

export function LGMetricTile({
  title,
  value,
  numericValue,
  decimals,
  formatter,
  animate = true,
  animateOnMount = false,
  delta,
  icon,
  positive,
  tint,
  className = '',
  style,
}: {
  title: string;
  value?: string | number;
  numericValue?: number;
  decimals?: number;
  formatter?: (v: number) => string;
  animate?: boolean;
  animateOnMount?: boolean;
  delta?: string;
  icon?: string;
  positive?: boolean | 'neutral';
  tint?: string;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const parsed = useMemo(() => (numericValue === undefined ? parseAnimatableValue(value) : null), [numericValue, value]);

  const deltaColor =
    positive === false ? colors.danger : positive === 'neutral' ? 'var(--lg-fg-muted)' : colors.success;

  return (
    <LGPanelGlass radius={14} padding={14} className={className} style={style}>
      <div className="lg-row" style={{ justifyContent: 'space-between', marginBottom: 6 }}>
        <span className="lg-text-caption lg-muted">{title}</span>
        {icon && <LGIcon name={icon} size={14} style={{ color: resolvedTint }} />}
      </div>
      <div className="lg-text-metric lg-tabular">
        {numericValue !== undefined ? (
          <LGRollingNumber
            value={numericValue}
            decimals={decimals}
            formatter={formatter}
            animateOnMount={animate && animateOnMount}
            duration={animate ? 650 : 0}
          />
        ) : animate && parsed ? (
          <LGRollingNumber
            value={parsed.num}
            decimals={decimals ?? parsed.decimals}
            useGrouping={parsed.useGrouping}
            prefix={parsed.leading}
            suffix={parsed.trailing}
            formatter={formatter}
            animateOnMount={animate && animateOnMount}
            duration={animate ? 650 : 0}
          />
        ) : (
          value ?? '—'
        )}
      </div>
      {delta && (
        <div className="lg-text-caption lg-tabular" style={{ marginTop: 4, color: deltaColor, fontWeight: 600 }}>
          {delta}
        </div>
      )}
    </LGPanelGlass>
  );
}

export function LGStatisticCard({
  title,
  value,
  numericValue,
  decimals,
  formatter,
  animate = true,
  animateOnMount = false,
  prefix,
  unit,
  trend,
  trendDirection,
  trendLabel,
  icon,
  tint,
  sparkline,
  className = '',
  style,
}: {
  title: string;
  value?: string | number;
  numericValue?: number;
  decimals?: number;
  formatter?: (v: number) => string;
  animate?: boolean;
  animateOnMount?: boolean;
  prefix?: React.ReactNode;
  unit?: string;
  trend?: string;
  trendDirection?: 'up' | 'down' | 'flat';
  trendLabel?: string;
  icon?: string;
  tint?: string;
  sparkline?: readonly number[];
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, isDark } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint;

  const parsed = useMemo(() => (numericValue === undefined ? parseAnimatableValue(value) : null), [numericValue, value]);
  const direction = resolveTrendDirection(trend, trendDirection);
  const trendColor =
    direction === 'up' ? colors.success : direction === 'down' ? colors.danger : 'var(--lg-fg-muted)';
  const trendBg =
    direction === 'flat'
      ? `color-mix(in srgb, var(--lg-fg) ${isDark ? 10 : 6}%, transparent)`
      : `color-mix(in srgb, ${trendColor} ${isDark ? 20 : 12}%, transparent)`;
  const trendBorder =
    direction === 'flat'
      ? '0.6px solid color-mix(in srgb, var(--lg-fg) 14%, transparent)'
      : `0.6px solid color-mix(in srgb, ${trendColor} 28%, transparent)`;
  const glyph = direction === 'up' ? '↗' : direction === 'down' ? '↘' : '—';
  const trimmedTrend = trend?.trim() ?? '';
  const hasLeadingGlyph =
    trimmedTrend.startsWith('↗') ||
    trimmedTrend.startsWith('↘') ||
    trimmedTrend.startsWith('↑') ||
    trimmedTrend.startsWith('↓') ||
    trimmedTrend === '—';

  const sparkColor =
    resolvedTint ?? (direction === 'up' ? colors.success : direction === 'down' ? colors.danger : colors.accent);

  return (
    <LGCard
      padding={16}
      elevated={false}
      tint={resolvedTint}
      className={`lg-stat-card ${className}`.trim()}
      style={style}
    >
      <div className="lg-row" style={{ justifyContent: 'space-between', marginBottom: 8, gap: 8 }}>
        <span className="lg-text-callout lg-muted" style={{ fontWeight: 550 }}>{title}</span>
        {icon && <LGIconBadge icon={icon} size={28} tint={resolvedTint} />}
      </div>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 5, flexWrap: 'wrap' }}>
        {prefix !== undefined && (
          <span style={{ fontSize: 15, fontWeight: 600, color: 'var(--lg-fg-muted)' }}>{prefix}</span>
        )}
        <span className="lg-text-metric lg-tabular">
          {numericValue !== undefined ? (
            <LGRollingNumber
              value={numericValue}
              decimals={decimals}
              formatter={formatter}
              animateOnMount={animate && animateOnMount}
              duration={animate ? 650 : 0}
            />
          ) : animate && parsed ? (
            <LGRollingNumber
              value={parsed.num}
              decimals={decimals ?? parsed.decimals}
              useGrouping={parsed.useGrouping}
              prefix={parsed.leading}
              suffix={parsed.trailing}
              formatter={formatter}
              animateOnMount={animate && animateOnMount}
              duration={animate ? 650 : 0}
            />
          ) : (
            value ?? '—'
          )}
        </span>
        {unit && (
          <span
            style={{
              fontSize: 12.5,
              fontWeight: 550,
              color: 'var(--lg-fg-muted)',
              letterSpacing: '0.01em',
            }}
          >
            {unit}
          </span>
        )}
      </div>
      {sparkline && sparkline.length > 1 && (
        <div style={{ marginTop: 10 }}>
          <LGSparkline values={sparkline} width="100%" height={32} color={sparkColor} highlightsLast />
        </div>
      )}
      {trend && (
        <div className="lg-row" style={{ marginTop: 10, gap: 6, flexWrap: 'wrap' }}>
          <span
            className="lg-tabular"
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 3,
              padding: '2px 7px',
              borderRadius: 999,
              fontSize: 11,
              fontWeight: 650,
              lineHeight: 1.35,
              color: trendColor,
              background: trendBg,
              border: trendBorder,
            }}
          >
            {!hasLeadingGlyph && <span aria-hidden="true">{glyph}</span>}
            <span>{trimmedTrend}</span>
          </span>
          {trendLabel && <span className="lg-text-caption lg-muted">{trendLabel}</span>}
        </div>
      )}
    </LGCard>
  );
}

export function LGCountdown({ targetTimestampMs, label = '距离发布还有' }: { targetTimestampMs: number; label?: string }) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const t = window.setInterval(() => setNow(Date.now()), 1000);
    return () => window.clearInterval(t);
  }, []);
  const rem = Math.max(0, Math.ceil((targetTimestampMs - now) / 1000));
  const h = Math.floor(rem / 3600);
  const m = Math.floor((rem % 3600) / 60);
  const s = rem % 60;
  const pad = (n: number) => String(n).padStart(2, '0');
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
      <span className="lg-text-caption lg-muted">{label}</span>
      <span className="lg-text-title lg-tabular" style={{ fontSize: 22 }}>
        {pad(h)}:{pad(m)}:{pad(s)}
      </span>
    </div>
  );
}

// MARK: - LGGauge & LGActivityRings

function auroraGradientStart(color: string, secondary: string): string {
  const parsedColor = parseHex(color);
  const parsedSecondary = parseHex(secondary);
  if (parsedColor && parsedSecondary) {
    return toHex(mixLinear(parsedColor, parsedSecondary, 0.22));
  }
  return `color-mix(in srgb, ${color} 78%, ${secondary})`;
}

function liftRingColor(color: string, isDark: boolean): string {
  const parsed = parseHex(color);
  if (parsed) {
    return toHex(mixLinear(parsed, { r: 1, g: 1, b: 1, a: 1 }, isDark ? 0.20 : 0.24));
  }
  return `color-mix(in srgb, ${color} 78%, #FFFFFF)`;
}

export function LGGauge({
  value,
  min = 0,
  max = 100,
  label = '性能指数',
  unit = '%',
  size = 148,
  tint,
  animateOnMount = false,
  className = '',
  style,
}: {
  value: number;
  min?: number;
  max?: number;
  label?: string;
  unit?: string;
  size?: number;
  tint?: string;
  animateOnMount?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const gradId = `lg-gauge-grad-${uid}`;
  const { colors, isDark, usesDynamicGlass, config } = useLGTheme();
  const overrides = useLGOverrides();
  const accentEnd = tint ?? overrides.tint ?? colors.accent;
  const gradStart =
    accentEnd === colors.accent ? colors.accentSecondary : auroraGradientStart(accentEnd, colors.accentSecondary);

  const animatedVal = useAnimatedNumber(value, {
    duration: 720,
    animateOnMount,
    instant: config.motion === 'instant',
  });

  const frac = LGGaugeMath.normalize(animatedVal, min, max);
  const startAngle = -125;
  const endAngle = 125;
  const curAngle = startAngle + (endAngle - startAngle) * frac;
  const cx = size / 2;
  const cy = size / 2 + 6;
  const r = size * 0.39;
  const strokeWidth = 10;
  const p0 = LGGaugeMath.arcPoint(cx, cy, r, startAngle);
  const p1 = LGGaugeMath.arcPoint(cx, cy, r, endAngle);
  const pc = LGGaugeMath.arcPoint(cx, cy, r, curAngle);
  const bgPath = `M${p0.x},${p0.y} A${r},${r} 0 1 1 ${p1.x},${p1.y}`;
  const fgLarge = curAngle - startAngle > 180 ? 1 : 0;
  const fgPath = `M${p0.x},${p0.y} A${r},${r} 0 ${fgLarge} 1 ${pc.x},${pc.y}`;
  const showActiveArc = frac > 0.001;
  const haloAlpha = Math.min(100, Math.max(0, Math.round(36 * config.shadowIntensity)));

  return (
    <div
      role="meter"
      aria-label={label}
      aria-valuemin={min}
      aria-valuemax={max}
      aria-valuenow={Math.round(value)}
      className={`lg-gauge ${className}`.trim()}
      data-glass={usesDynamicGlass ? 'true' : 'false'}
      style={{ display: 'inline-flex', flexDirection: 'column', alignItems: 'center', ...style }}
    >
      <svg width={size} height={size * 0.84} viewBox={`0 0 ${size} ${size * 0.84}`} style={{ overflow: 'visible' }}>
        {usesDynamicGlass && (
          <defs>
            <linearGradient id={gradId} x1="0%" y1="0%" x2="100%" y2="0%">
              <stop offset="0%" stopColor={gradStart} />
              <stop offset="100%" stopColor={accentEnd} />
            </linearGradient>
          </defs>
        )}

        {/* Track */}
        <path
          d={bgPath}
          fill="none"
          stroke={
            usesDynamicGlass
              ? `color-mix(in srgb, var(--lg-fg) ${isDark ? 13 : 8}%, transparent)`
              : `color-mix(in srgb, var(--lg-fg) ${isDark ? 16 : 11}%, transparent)`
          }
          strokeWidth={strokeWidth}
          strokeLinecap="round"
        />

        {/* Active Arc */}
        {showActiveArc && (
          <>
            <g>
              {usesDynamicGlass && haloAlpha > 0 && (
                <path
                  d={fgPath}
                  fill="none"
                  stroke={accentEnd}
                  strokeWidth={strokeWidth + 5}
                  strokeLinecap="round"
                  opacity={(haloAlpha / 100) * 0.34}
                />
              )}
              <path
                d={fgPath}
                fill="none"
                stroke={usesDynamicGlass ? `url(#${gradId})` : accentEnd}
                strokeWidth={strokeWidth}
                strokeLinecap="round"
              />
            </g>
            {usesDynamicGlass ? (
              <g>
                {haloAlpha > 0 && (
                  <circle
                    cx={pc.x}
                    cy={pc.y + 1}
                    r={5.9}
                    fill={`rgba(0, 0, 0, ${isDark ? 0.26 : 0.14})`}
                  />
                )}
                <circle
                  cx={pc.x}
                  cy={pc.y}
                  r={4.8}
                  fill="#FFFFFF"
                  stroke={accentEnd}
                  strokeWidth={2.2}
                />
              </g>
            ) : (
              <circle
                cx={pc.x}
                cy={pc.y}
                r={4.8}
                fill="var(--lg-window-base)"
                stroke={accentEnd}
                strokeWidth={2.2}
              />
            )}
          </>
        )}

        <text x={cx} y={cy + 2} textAnchor="middle" fill="var(--lg-fg)" fontSize={size * 0.16} fontWeight={700} className="lg-tabular">
          {Math.round(animatedVal)}{unit}
        </text>
        <text x={cx} y={cy + 20} textAnchor="middle" fill="var(--lg-fg-muted)" fontSize={11}>
          {label}
        </text>
      </svg>
    </div>
  );
}

export function LGActivityRings({
  items,
  size = 132,
  animateOnMount = false,
  className = '',
  style,
}: {
  items: ReadonlyArray<{ id: string; label: string; progress: number; color: string }>;
  size?: number;
  animateOnMount?: boolean;
  className?: string;
  style?: React.CSSProperties;
}) {
  const uid = useId().replace(/:/g, '');
  const gradPrefix = `lg-activity-grad-${uid}`;
  const { isDark, usesDynamicGlass, config } = useLGTheme();
  const stroke = 9;
  const gap = 4;
  const targets = useMemo(() => items.map((it) => it.progress), [items]);
  const animated = useAnimatedNumbers(targets, {
    duration: 780,
    animateOnMount,
    instant: config.motion === 'instant',
  });
  const cx = size / 2;
  const cy = size / 2;
  const haloAlpha = Math.min(100, Math.max(0, Math.round(36 * config.shadowIntensity)));
  const haloOpacity = (haloAlpha / 100) * 0.34;

  return (
    <div
      className={`lg-activity-rings ${className}`.trim()}
      data-glass={usesDynamicGlass ? 'true' : 'false'}
      style={{ display: 'inline-flex', alignItems: 'center', gap: 16, ...style }}
    >
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} style={{ overflow: 'visible' }}>
        {usesDynamicGlass && (
          <defs>
            {items.map((item, idx) => (
              <linearGradient key={item.id} id={`${gradPrefix}-${idx}`} x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stopColor={liftRingColor(item.color, isDark)} />
                <stop offset="100%" stopColor={item.color} />
              </linearGradient>
            ))}
          </defs>
        )}
        {items.map((item, idx) => {
          const r = size / 2 - stroke / 2 - idx * (stroke + gap) - 2;
          if (r <= 2) return null;
          const circ = 2 * Math.PI * r;
          const animProg = Math.max(0, animated[idx] ?? 0);
          const { completedLaps, remainder } = LGActivityRingMath.laps(animProg);
          const hasOverflowLap = completedLaps >= 1 && animProg > 1.001;
          const lapFraction = hasOverflowLap ? (animProg - Math.floor(animProg) || 1) : 0;
          const tipAngleRad = (lapFraction * 2 * Math.PI) - Math.PI / 2;
          const tipX = cx + r * Math.cos(tipAngleRad);
          const tipY = cy + r * Math.sin(tipAngleRad);
          const activeStroke = usesDynamicGlass ? `url(#${gradPrefix}-${idx})` : item.color;
          const showHalo = usesDynamicGlass && haloAlpha > 0;

          return (
            <g key={item.id}>
              {/* Track */}
              <circle
                cx={cx}
                cy={cy}
                r={r}
                fill="none"
                stroke={
                  usesDynamicGlass
                    ? item.color
                    : `color-mix(in srgb, var(--lg-fg) ${isDark ? 16 : 11}%, transparent)`
                }
                strokeOpacity={usesDynamicGlass ? 0.15 : 1}
                strokeWidth={stroke}
              />

              {/* Active Ring */}
              <g>
                {completedLaps >= 1 ? (
                  <>
                    {/* GPU-fast vector halo underlay for completed ring */}
                    {showHalo && (
                      <circle
                        cx={cx}
                        cy={cy}
                        r={r}
                        fill="none"
                        stroke={item.color}
                        strokeWidth={stroke + 5}
                        opacity={haloOpacity}
                      />
                    )}
                    {/* Keep the full 100% ring lit for completed laps */}
                    <circle cx={cx} cy={cy} r={r} fill="none" stroke={activeStroke} strokeWidth={stroke} />
                    {/* Overlapping lap arc */}
                    {hasOverflowLap && (
                      <g>
                        {usesDynamicGlass && (
                          <circle cx={tipX} cy={tipY} r={stroke / 2 + 1.2} fill="rgba(0, 0, 0, 0.22)" />
                        )}
                        <circle
                          cx={cx}
                          cy={cy}
                          r={r}
                          fill="none"
                          stroke={activeStroke}
                          strokeWidth={stroke}
                          strokeLinecap="round"
                          strokeDasharray={circ}
                          strokeDashoffset={circ * (1 - lapFraction)}
                          transform={`rotate(-90 ${cx} ${cy})`}
                        />
                        {!usesDynamicGlass && (
                          <circle
                            cx={tipX}
                            cy={tipY}
                            r={stroke * 0.44}
                            fill={item.color}
                            stroke="var(--lg-window-base)"
                            strokeWidth={1.5}
                          />
                        )}
                      </g>
                    )}
                  </>
                ) : (
                  animProg > 0.001 && (
                    <>
                      {showHalo && (
                        <circle
                          cx={cx}
                          cy={cy}
                          r={r}
                          fill="none"
                          stroke={item.color}
                          strokeWidth={stroke + 5}
                          strokeLinecap="round"
                          strokeDasharray={circ}
                          strokeDashoffset={circ * (1 - remainder)}
                          transform={`rotate(-90 ${cx} ${cy})`}
                          opacity={haloOpacity}
                        />
                      )}
                      <circle
                        cx={cx}
                        cy={cy}
                        r={r}
                        fill="none"
                        stroke={activeStroke}
                        strokeWidth={stroke}
                        strokeLinecap="round"
                        strokeDasharray={circ}
                        strokeDashoffset={circ * (1 - remainder)}
                        transform={`rotate(-90 ${cx} ${cy})`}
                      />
                    </>
                  )
                )}
              </g>
            </g>
          );
        })}
      </svg>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
        {items.map((item, idx) => (
          <div key={item.id} className="lg-row" style={{ gap: 7, fontSize: 12 }}>
            <span
              style={{
                width: 8,
                height: 8,
                borderRadius: '50%',
                backgroundColor: usesDynamicGlass ? 'transparent' : item.color,
                backgroundImage: usesDynamicGlass
                  ? `linear-gradient(135deg, ${liftRingColor(item.color, isDark)}, ${item.color})`
                  : 'none',
                boxShadow:
                  usesDynamicGlass && haloAlpha > 0
                    ? `0 1px 4px color-mix(in srgb, ${item.color} ${haloAlpha}%, transparent)`
                    : 'none',
              }}
            />
            <span className="lg-muted">{item.label}</span>
            <span className="lg-tabular" style={{ fontWeight: 700 }}>{Math.round((animated[idx] ?? item.progress) * 100)}%</span>
          </div>
        ))}
      </div>
    </div>
  );
}

// MARK: - LGCarousel (global drag coordinates, vertical-scroll friendly)

export function LGCarousel<T extends { id: string }>({
  items,
  height = 150,
  renderItem,
  className = '',
  style,
}: {
  items: readonly T[];
  height?: number;
  renderItem: (item: T) => React.ReactNode;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const [index, setIndex] = useState(0);
  const [dragX, setDragX] = useState(0);
  const [isDragging, setIsDragging] = useState(false);
  const dragXRef = useRef(0);
  const startRef = useRef<{ x: number; y: number } | null>(null);
  const lockRef = useRef<'none' | 'horizontal' | 'vertical'>('none');
  const capturedRef = useRef(false);
  const widthRef = useRef(400);

  if (items.length === 0) return null;
  const safeIndex = ((index % items.length) + items.length) % items.length;

  const step = (delta: number) => {
    setIndex((i) => (i + delta + items.length) % items.length);
  };

  const endSwipe = (el: HTMLDivElement, pointerId: number) => {
    if (startRef.current === null) return;
    const wasHorizontal = lockRef.current === 'horizontal';
    startRef.current = null;
    lockRef.current = 'none';
    if (capturedRef.current) {
      capturedRef.current = false;
      try {
        el.releasePointerCapture(pointerId);
      } catch {
        /* ignore */
      }
    }
    if (wasHorizontal) {
      if (dragXRef.current < -widthRef.current * 0.18) step(1);
      else if (dragXRef.current > widthRef.current * 0.18) step(-1);
    }
    dragXRef.current = 0;
    setDragX(0);
    setIsDragging(false);
  };

  return (
    <div
      className={className}
      style={{
        position: 'relative',
        width: '100%',
        height,
        borderRadius: scaledRadius(14, config),
        overflow: 'hidden',
        userSelect: 'none',
        touchAction: 'pan-y',
        ...style,
      }}
      onPointerDown={(e) => {
        if ((e.target as HTMLElement).closest('button')) return;
        widthRef.current = e.currentTarget.clientWidth || 400;
        startRef.current = { x: e.clientX, y: e.clientY };
        lockRef.current = 'none';
        capturedRef.current = false;
        dragXRef.current = 0;
      }}
      onPointerMove={(e) => {
        if (startRef.current === null) return;
        const dx = e.clientX - startRef.current.x;
        const dy = e.clientY - startRef.current.y;
        if (lockRef.current === 'none') {
          if (Math.abs(dx) > 6 && Math.abs(dx) > Math.abs(dy)) {
            lockRef.current = 'horizontal';
            setIsDragging(true);
            try {
              e.currentTarget.setPointerCapture(e.pointerId);
              capturedRef.current = true;
            } catch {
              /* ignore */
            }
          } else if (Math.abs(dy) > 6 && Math.abs(dy) >= Math.abs(dx)) {
            lockRef.current = 'vertical';
            return;
          } else {
            return;
          }
        }
        if (lockRef.current !== 'horizontal') return;
        dragXRef.current = dx;
        setDragX(dx);
      }}
      onPointerUp={(e) => endSwipe(e.currentTarget, e.pointerId)}
      onPointerCancel={(e) => endSwipe(e.currentTarget, e.pointerId)}
    >
      <div
        style={{
          display: 'flex',
          height: '100%',
          transform: `translate3d(calc(${-safeIndex * 100}% + ${dragX}px), 0, 0)`,
          transition: isDragging || config.motion === 'instant' ? 'none' : 'transform 320ms var(--lg-motion-ease)',
        }}
      >
        {items.map((item) => (
          <div key={item.id} style={{ flex: '0 0 100%', height: '100%' }}>
            {renderItem(item)}
          </div>
        ))}
      </div>
      {items.length > 1 && (
        <>
          <div style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)' }}>
            <LGIconButton icon="chevronLeft" label="上一张" tooltip="" size={28} cornerRadius={999} onClick={() => step(-1)} style={{ background: 'rgba(0,0,0,0.28)', color: '#FFF' }} />
          </div>
          <div style={{ position: 'absolute', right: 10, top: '50%', transform: 'translateY(-50%)' }}>
            <LGIconButton icon="chevronRight" label="下一张" tooltip="" size={28} cornerRadius={999} onClick={() => step(1)} style={{ background: 'rgba(0,0,0,0.28)', color: '#FFF' }} />
          </div>
          <div
            className="lg-floating-glass"
            data-tone="darkOverlay"
            style={{ position: 'absolute', left: '50%', bottom: 10, transform: 'translateX(-50%)', display: 'inline-flex', gap: 6, padding: '5px 10px', borderRadius: 999 }}
          >
            {items.map((_, i) => (
              <button
                key={i}
                type="button"
                aria-label={`第 ${i + 1} 页`}
                onClick={() => setIndex(i)}
                style={{
                  border: 'none',
                  padding: 0,
                  height: 6,
                  width: i === safeIndex ? 18 : 6,
                  borderRadius: 999,
                  background: i === safeIndex ? colors.accent : 'rgba(255,255,255,0.55)',
                  cursor: 'pointer',
                  transition: 'all 180ms ease',
                }}
              />
            ))}
          </div>
        </>
      )}
    </div>
  );
}

// MARK: - Timeline, Descriptions, Collapse, DisclosureCard, EntityRowCard

export function LGTimeline({ items }: { items: ReadonlyArray<{ id: string; time: string; title: string; detail?: string; tone?: string }> }) {
  const { colors } = useLGTheme();
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
      {items.map((it, idx) => (
        <div key={it.id} style={{ display: 'flex', gap: 12 }}>
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
            <span style={{ width: 9, height: 9, borderRadius: '50%', background: it.tone ?? colors.accent, marginTop: 4 }} />
            {idx < items.length - 1 && <span style={{ width: 1, flex: 1, background: 'color-mix(in srgb, var(--lg-fg) 14%, transparent)', marginTop: 4 }} />}
          </div>
          <div style={{ paddingBottom: idx < items.length - 1 ? 4 : 0 }}>
            <div className="lg-text-caption lg-subtle lg-tabular">{it.time}</div>
            <div style={{ fontSize: 13, fontWeight: 600 }}>{it.title}</div>
            {it.detail && <div className="lg-text-callout lg-muted">{it.detail}</div>}
          </div>
        </div>
      ))}
    </div>
  );
}

export function LGDescriptions({ items, cols = 2 }: { items: ReadonlyArray<{ label: string; value: string }>; cols?: number }) {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`, gap: '10px 18px' }}>
      {items.map((it) => (
        <div key={it.label} style={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
          <span className="lg-text-caption lg-subtle">{it.label}</span>
          <span className="lg-text-callout" style={{ fontWeight: 550 }}>{it.value}</span>
        </div>
      ))}
    </div>
  );
}

export function LGCollapse({
  items,
  open: controlledOpen,
  defaultOpen,
  onOpenChange,
  className = '',
  style,
}: {
  items: ReadonlyArray<{ id: string; title: string; content: React.ReactNode }>;
  open?: string | null;
  defaultOpen?: string | null;
  onOpenChange?: (id: string | null) => void;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { config } = useLGTheme();
  const [uncontrolledOpen, setUncontrolledOpen] = useState<string | null>(() =>
    defaultOpen !== undefined ? defaultOpen : (items[0]?.id ?? null)
  );
  const isControlled = controlledOpen !== undefined;
  const openID = isControlled ? controlledOpen : uncontrolledOpen;
  const instant = config.motion === 'instant';

  const toggle = (id: string) => {
    const next = openID === id ? null : id;
    if (!isControlled) setUncontrolledOpen(next);
    onOpenChange?.(next);
  };

  return (
    <div className={className} style={{ display: 'flex', flexDirection: 'column', gap: 8, ...style }}>
      {items.map((it) => {
        const isOpen = openID === it.id;
        return (
          <LGPanelGlass key={it.id} radius={12} padding={0} style={{ overflow: 'hidden' }}>
            <button
              type="button"
              className="lg-collapse-trigger lg-focusable"
              aria-expanded={isOpen}
              onClick={() => toggle(it.id)}
              style={{
                padding: '10px 14px',
                fontSize: 13,
                fontWeight: 600,
              }}
            >
              <span>{it.title}</span>
              <LGIcon
                name="chevronRight"
                size={14}
                style={{
                  color: 'var(--lg-fg-muted)',
                  flexShrink: 0,
                  transform: isOpen ? 'rotate(90deg)' : 'rotate(0deg)',
                  transition: instant ? 'none' : 'transform 220ms var(--lg-motion-ease)',
                }}
              />
            </button>
            <div
              style={{
                display: 'grid',
                gridTemplateRows: isOpen ? '1fr' : '0fr',
                opacity: isOpen ? 1 : 0,
                transition: instant ? 'none' : 'grid-template-rows 240ms var(--lg-motion-ease), opacity 200ms ease',
              }}
            >
              <div style={{ overflow: 'hidden' }}>
                <div style={{ padding: '0 14px 12px', color: 'var(--lg-fg-muted)', fontSize: 12.5, lineHeight: 1.55 }}>
                  {it.content}
                </div>
              </div>
            </div>
          </LGPanelGlass>
        );
      })}
    </div>
  );
}

export function LGDisclosureCard({
  title,
  subtitle,
  open: controlledOpen,
  defaultOpen = false,
  onOpenChange,
  className = '',
  style,
  children,
}: {
  title: string;
  subtitle?: string;
  open?: boolean;
  defaultOpen?: boolean;
  onOpenChange?: (open: boolean) => void;
  className?: string;
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  const { config } = useLGTheme();
  const [uncontrolledOpen, setUncontrolledOpen] = useState(defaultOpen);
  const isControlled = controlledOpen !== undefined;
  const isOpen = isControlled ? controlledOpen : uncontrolledOpen;
  const instant = config.motion === 'instant';

  const toggle = () => {
    const next = !isOpen;
    if (!isControlled) setUncontrolledOpen(next);
    onOpenChange?.(next);
  };

  return (
    <LGCard padding={0} className={className} style={{ overflow: 'hidden', ...style }}>
      <button
        type="button"
        className="lg-collapse-trigger lg-focusable"
        aria-expanded={isOpen}
        onClick={toggle}
        style={{
          padding: '12px 16px',
        }}
      >
        <div>
          <div style={{ fontSize: 13.5, fontWeight: 650 }}>{title}</div>
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
        <LGIcon
          name="chevronRight"
          size={14}
          style={{
            color: 'var(--lg-fg-muted)',
            flexShrink: 0,
            transform: isOpen ? 'rotate(90deg)' : 'rotate(0deg)',
            transition: instant ? 'none' : 'transform 220ms var(--lg-motion-ease)',
          }}
        />
      </button>
      <div
        style={{
          display: 'grid',
          gridTemplateRows: isOpen ? '1fr' : '0fr',
          opacity: isOpen ? 1 : 0,
          transition: instant ? 'none' : 'grid-template-rows 240ms var(--lg-motion-ease), opacity 200ms ease',
        }}
      >
        <div style={{ overflow: 'hidden' }}>
          <div style={{ padding: '0 16px 14px' }}>{children}</div>
        </div>
      </div>
    </LGCard>
  );
}

export function LGEntityRowCard({
  title,
  subtitle,
  icon = 'cube',
  badge,
  trailing,
}: {
  title: string;
  subtitle?: string;
  icon?: string;
  badge?: string;
  trailing?: React.ReactNode;
}) {
  return (
    <LGCard interactive padding="10px 14px">
      <div className="lg-row" style={{ gap: 10 }}>
        <LGIconBadge icon={icon} size={34} />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div className="lg-row" style={{ gap: 6 }}>
            <span style={{ fontWeight: 600, fontSize: 13 }}>{title}</span>
            {badge && (
              <span className="lg-text-caption" style={{ padding: '1px 6px', borderRadius: 6, background: 'color-mix(in srgb, var(--lg-accent) 16%, transparent)', color: 'var(--lg-accent)' }}>
                {badge}
              </span>
            )}
          </div>
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
        {trailing}
      </div>
    </LGCard>
  );
}

/** Media poster content skeleton with configurable aspect ratio and zero built-in focus targets. */
export const LGPosterCardContent = React.memo(function LGPosterCardContent({
  title,
  subtitle,
  aspectRatio = 2 / 3,
  cornerRadius,
  stylePreset = 'standard',
  width,
  borderColor,
  artwork,
  posterOverlay,
  metadataTrailing,
}: {
  title: string;
  subtitle: string;
  aspectRatio?: number;
  cornerRadius?: number;
  stylePreset?: 'standard' | 'compact';
  width?: number | string;
  borderColor?: string;
  artwork: React.ReactNode;
  posterOverlay?: React.ReactNode;
  metadataTrailing?: React.ReactNode;
}) {
  const { config, colors, isDark, usesDynamicGlass } = useLGTheme();
  const overrides = useLGOverrides();
  const radius = resolveCornerRadius(cornerRadius, overrides, 14, config);
  const titleSize = stylePreset === 'compact' ? 12 : 13;
  const metaSize = stylePreset === 'compact' ? 10.5 : 11;
  const lineGap = stylePreset === 'compact' ? 3 : 6;
  const safeRatio = Number.isFinite(aspectRatio) && aspectRatio > 0 ? aspectRatio : 2 / 3;
  const defaultBorder = usesDynamicGlass
    ? (isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.62)')
    : `color-mix(in srgb, ${colors.border} 65%, transparent)`;
  return (
    <div style={{ width, display: 'flex', flexDirection: 'column', gap: 7, userSelect: 'none' }}>
      <div
        style={{
          position: 'relative',
          width: '100%',
          aspectRatio: String(safeRatio),
          borderRadius: radius,
          overflow: 'hidden',
          border: `0.75px solid ${borderColor ?? defaultBorder}`,
          background: 'color-mix(in srgb, var(--lg-fg) 6%, transparent)',
        }}
      >
        <div style={{ position: 'absolute', inset: 0 }}>{artwork}</div>
        {posterOverlay && <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none' }}>{posterOverlay}</div>}
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: lineGap }}>
        <div
          title={title}
          style={{
            fontSize: titleSize,
            fontWeight: 600,
            lineHeight: 1.35,
            minHeight: `${titleSize * 1.35 * 2}px`,
            display: '-webkit-box',
            WebkitLineClamp: 2,
            WebkitBoxOrient: 'vertical',
            overflow: 'hidden',
          }}
        >
          {title}
        </div>
        <div
          className="lg-row lg-tabular lg-muted"
          style={{ fontSize: metaSize, justifyContent: 'space-between', gap: 6 }}
        >
          <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{subtitle}</span>
          {metadataTrailing}
        </div>
      </div>
    </div>
  );
});

/** Interactive summary card with icon badge, title, status pill, meta line, tag pill, and trailing chevron. */
export const LGActionCard = React.memo(function LGActionCard({
  title,
  subtitle,
  tagText,
  statusText,
  statusTone,
  statusColor,
  icon = 'cube',
  imageSrc,
  iconSize = 32,
  tint,
  cornerRadius,
  showsChevron = true,
  disabled = false,
  onClick,
  ariaLabel,
}: {
  title: string;
  subtitle?: string;
  tagText?: string;
  statusText?: string;
  statusTone?: 'info' | 'success' | 'warning' | 'danger';
  statusColor?: string;
  icon?: string;
  imageSrc?: string;
  iconSize?: number;
  tint?: string;
  cornerRadius?: number;
  showsChevron?: boolean;
  disabled?: boolean;
  onClick?: () => void;
  ariaLabel?: string;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint;
  const resolvedRadius = resolveCornerRadius(cornerRadius, overrides, 14, config);
  const resolvedStatus =
    statusColor ??
    (statusTone === 'success'
      ? colors.success
      : statusTone === 'warning'
        ? colors.warning
        : statusTone === 'danger'
          ? colors.danger
          : statusTone === 'info'
            ? colors.info
            : (resolvedTint ?? colors.accent));
  const isClickable = Boolean(onClick) && !disabled;

  return (
    <button
      type="button"
      disabled={disabled}
      onClick={disabled ? undefined : onClick}
      aria-label={ariaLabel ?? (statusText ? `${title}，${statusText}` : title)}
      className="lg-focusable"
      style={{
        display: 'block',
        width: '100%',
        padding: 0,
        border: 'none',
        background: 'none',
        color: 'inherit',
        textAlign: 'left',
        cursor: isClickable ? 'pointer' : disabled ? 'not-allowed' : 'default',
        opacity: disabled ? 0.52 : 1,
        borderRadius: resolvedRadius,
      }}
    >
      <LGCard
        interactive={isClickable}
        tabIndex={-1}
        padding={12}
        tint={resolvedTint}
        style={{ borderRadius: resolvedRadius }}
      >
        <div className="lg-row" style={{ gap: 10, alignItems: 'center' }}>
          <LGIconBadge icon={icon} imageSrc={imageSrc} size={iconSize} tint={resolvedTint} />
          <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 4 }}>
            <div className="lg-row" style={{ gap: 6 }}>
              <span
                style={{
                  flex: 1,
                  minWidth: 0,
                  fontSize: 13,
                  fontWeight: 600,
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  whiteSpace: 'nowrap',
                }}
              >
                {title}
              </span>
              {statusText && (
                <span
                  style={{
                    flexShrink: 0,
                    fontSize: 10,
                    fontWeight: 600,
                    padding: '2px 7px',
                    borderRadius: 999,
                    color: resolvedStatus,
                    background: `color-mix(in srgb, ${resolvedStatus} 13%, transparent)`,
                  }}
                >
                  {statusText}
                </span>
              )}
            </div>
            <div className="lg-row" style={{ gap: 6 }}>
              {subtitle && (
                <span className="lg-text-caption lg-tabular lg-subtle" style={{ whiteSpace: 'nowrap' }}>
                  {subtitle}
                </span>
              )}
              {tagText && (
                <span
                  style={{
                    fontSize: 10,
                    fontWeight: 600,
                    padding: '1px 6px',
                    borderRadius: 999,
                    color: 'var(--lg-fg-muted)',
                    background: 'color-mix(in srgb, var(--lg-fg) 7%, transparent)',
                  }}
                >
                  {tagText}
                </span>
              )}
              <span style={{ flex: 1 }} />
              {showsChevron && <LGIcon name="chevronRight" size={12} style={{ color: 'var(--lg-fg-subtle)', flexShrink: 0 }} />}
            </div>
          </div>
        </div>
      </LGCard>
    </button>
  );
});

/** Task status & progress card with tabular percentage, gradient progress bar, active item line, and optional footer. */
export const LGTaskProgressCard = React.memo(function LGTaskProgressCard({
  title,
  icon,
  isActive = false,
  statusText,
  current,
  total,
  activeItemName,
  detail,
  tint,
  cornerRadius,
  footer,
  className = '',
  style,
}: {
  title: string;
  icon?: string;
  isActive?: boolean;
  statusText?: string;
  current: number;
  total: number;
  activeItemName?: string;
  detail?: string;
  tint?: string;
  cornerRadius?: number;
  footer?: React.ReactNode;
  className?: string;
  style?: React.CSSProperties;
}) {
  const { colors, config } = useLGTheme();
  const overrides = useLGOverrides();
  const resolvedTint = tint ?? overrides.tint ?? colors.accent;
  const resolvedRadius = resolveCornerRadius(cornerRadius, overrides, 14, config);
  const fraction = LGTaskProgressMath.fraction(current, total);
  const percentage = LGTaskProgressMath.percentage(current, total);
  const safeCur = Number.isFinite(current) ? Math.max(0, Math.floor(current)) : 0;
  const safeTotal = Number.isFinite(total) ? Math.max(0, Math.floor(total)) : 0;
  const animateMotion = isActive && config.motion !== 'instant' && !prefersReducedMotion();

  return (
    <LGCard
      padding="12px 14px"
      tint={isActive ? resolvedTint : undefined}
      className={className}
      style={{ borderRadius: resolvedRadius, ...style }}
    >
      <div style={{ display: 'flex', flexDirection: 'column', gap: 9 }}>
        <div className="lg-row" style={{ gap: 8, alignItems: 'center', minWidth: 0 }}>
          <LGIcon
            name={icon ?? (isActive ? 'zap' : 'gauge')}
            size={14}
            style={{ color: isActive ? resolvedTint : colors.icon, flexShrink: 0 }}
          />
          <span
            style={{
              fontSize: 12.5,
              fontWeight: 650,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              minWidth: 0,
            }}
          >
            {title}
          </span>
          {statusText && (
            <span
              style={{
                fontSize: 11,
                fontWeight: 550,
                color: isActive ? resolvedTint : 'var(--lg-fg-muted)',
                whiteSpace: 'nowrap',
                flexShrink: 0,
              }}
            >
              {statusText}
            </span>
          )}
          <span style={{ flex: 1 }} />
          <span
            className="lg-tabular"
            style={{ fontSize: 22, fontWeight: 550, lineHeight: 1, letterSpacing: '-0.02em', flexShrink: 0 }}
            aria-label={`${title} ${percentage}%`}
          >
            <LGRollingNumber value={percentage} decimals={0} suffix="%" duration={520} />
          </span>
        </div>

        <div
          role="progressbar"
          aria-label={title}
          aria-valuenow={percentage}
          aria-valuemin={0}
          aria-valuemax={100}
          style={{ position: 'relative', borderRadius: 999 }}
        >
          <LGGradientProgressBar progress={fraction} tint={resolvedTint} />
        </div>

        <div className="lg-row lg-text-caption lg-tabular" style={{ gap: 8, alignItems: 'baseline' }}>
          <span className="lg-muted" style={{ flexShrink: 0 }}>
            <LGRollingNumber value={safeCur} decimals={0} duration={420} /> / {safeTotal}
          </span>
          {activeItemName && (
            <span
              className="lg-subtle"
              title={activeItemName}
              style={{
                flex: 1,
                minWidth: 0,
                textAlign: 'right',
                overflow: 'hidden',
                textOverflow: 'ellipsis',
                whiteSpace: 'nowrap',
              }}
            >
              {activeItemName}
            </span>
          )}
        </div>

        {detail && (
          <div className="lg-row lg-text-caption lg-muted" style={{ gap: 5 }}>
            <LGIcon
              name="refresh"
              size={11}
              style={{
                color: resolvedTint,
                flexShrink: 0,
                animation: animateMotion ? 'lg-spin 2.2s linear infinite' : undefined,
                willChange: animateMotion ? 'transform' : undefined,
              }}
            />
            <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{detail}</span>
          </div>
        )}

        {footer && <div className="lg-row-wrap" style={{ gap: 8 }}>{footer}</div>}
      </div>
    </LGCard>
  );
});
