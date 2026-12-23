import React, { useEffect, useState } from 'react';
import { LGIcon } from '../core/icons.tsx';
import { LGActivityRingMath, LGAvatarGroupMath, LGBadgeMath, LGGaugeMath } from '../core/math.ts';
import { scaledRadius } from '../core/spec.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGCard, LGPanelGlass } from '../surfaces/Surfaces.tsx';
import { LGCopyButton, LGIconButton } from '../controls/Buttons.tsx';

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

export function LGIconBadge({ icon, tint, size = 34 }: { icon: string; tint?: string; size?: number }) {
  const { colors } = useLGTheme();
  const c = tint ?? colors.accent;
  return (
    <span
      style={{
        width: size,
        height: size,
        borderRadius: Math.round(size * 0.3),
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: `color-mix(in srgb, ${c} 18%, transparent)`,
        color: c,
        border: `0.6px solid color-mix(in srgb, ${c} 28%, transparent)`,
      }}
    >
      <LGIcon name={icon} size={Math.round(size * 0.5)} />
    </span>
  );
}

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

export function LGMetricTile({ title, value, delta, icon, positive }: { title: string; value: string; delta?: string; icon?: string; positive?: boolean }) {
  const { colors } = useLGTheme();
  return (
    <LGPanelGlass radius={14} padding={14}>
      <div className="lg-row" style={{ justifyContent: 'space-between', marginBottom: 6 }}>
        <span className="lg-text-caption lg-muted">{title}</span>
        {icon && <LGIcon name={icon} size={14} style={{ color: colors.accent }} />}
      </div>
      <div className="lg-text-metric lg-tabular">{value}</div>
      {delta && (
        <div className="lg-text-caption lg-tabular" style={{ marginTop: 4, color: positive === false ? colors.danger : colors.success, fontWeight: 600 }}>
          {delta}
        </div>
      )}
    </LGPanelGlass>
  );
}

export function LGStatisticCard({
  title,
  value,
  unit,
  trend,
  icon,
}: {
  title: string;
  value: string;
  unit?: string;
  trend?: string;
  icon?: string;
}) {
  const { colors } = useLGTheme();
  const isUp = trend?.startsWith('+');
  return (
    <LGCard padding={16} elevated={false}>
      <div className="lg-row" style={{ justifyContent: 'space-between', marginBottom: 8 }}>
        <span className="lg-text-callout lg-muted">{title}</span>
        {icon && <LGIconBadge icon={icon} size={28} />}
      </div>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 5 }}>
        <span className="lg-text-metric lg-tabular">{value}</span>
        {unit && <span className="lg-text-caption lg-muted">{unit}</span>}
      </div>
      {trend && (
        <div className="lg-text-caption lg-tabular" style={{ marginTop: 6, color: isUp ? colors.success : colors.danger, fontWeight: 600 }}>
          {trend} 较上周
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

export function LGGauge({
  value,
  min = 0,
  max = 100,
  label = '性能指数',
  unit = '%',
  size = 148,
}: {
  value: number;
  min?: number;
  max?: number;
  label?: string;
  unit?: string;
  size?: number;
}) {
  const { colors } = useLGTheme();
  const frac = LGGaugeMath.normalize(value, min, max);
  const startAngle = -125;
  const endAngle = 125;
  const curAngle = startAngle + (endAngle - startAngle) * frac;
  const cx = size / 2;
  const cy = size / 2 + 6;
  const r = size * 0.39;
  const p0 = LGGaugeMath.arcPoint(cx, cy, r, startAngle);
  const p1 = LGGaugeMath.arcPoint(cx, cy, r, endAngle);
  const pc = LGGaugeMath.arcPoint(cx, cy, r, curAngle);
  const bgPath = `M${p0.x},${p0.y} A${r},${r} 0 1 1 ${p1.x},${p1.y}`;
  const fgLarge = curAngle - startAngle > 180 ? 1 : 0;
  const fgPath = `M${p0.x},${p0.y} A${r},${r} 0 ${fgLarge} 1 ${pc.x},${pc.y}`;
  return (
    <div style={{ display: 'inline-flex', flexDirection: 'column', alignItems: 'center' }}>
      <svg width={size} height={size * 0.84} viewBox={`0 0 ${size} ${size * 0.84}`}>
        <defs>
          <linearGradient id="lg-gauge-grad" x1="0%" y1="0%" x2="100%" y2="0%">
            <stop offset="0%" stopColor={colors.accent} />
            <stop offset="65%" stopColor={colors.accentSecondary} />
            <stop offset="100%" stopColor={colors.highlight} />
          </linearGradient>
        </defs>
        <path d={bgPath} fill="none" stroke="color-mix(in srgb, var(--lg-fg) 12%, transparent)" strokeWidth={10} strokeLinecap="round" />
        <path d={fgPath} fill="none" stroke="url(#lg-gauge-grad)" strokeWidth={10} strokeLinecap="round" />
        <circle cx={pc.x} cy={pc.y} r={5} fill="#FFFFFF" stroke={colors.accent} strokeWidth={2.5} />
        <text x={cx} y={cy + 2} textAnchor="middle" fill="var(--lg-fg)" fontSize={size * 0.16} fontWeight={700} className="lg-tabular">
          {Math.round(value)}{unit}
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
}: {
  items: ReadonlyArray<{ id: string; label: string; progress: number; color: string }>;
  size?: number;
}) {
  const stroke = 9;
  const gap = 4;
  return (
    <div style={{ display: 'inline-flex', alignItems: 'center', gap: 16 }}>
      <svg width={size} height={size}>
        {items.map((item, idx) => {
          const r = size / 2 - stroke / 2 - idx * (stroke + gap) - 2;
          const circ = 2 * Math.PI * r;
          const { remainder } = LGActivityRingMath.laps(item.progress);
          return (
            <g key={item.id}>
              <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke={item.color} strokeOpacity={0.18} strokeWidth={stroke} />
              <circle
                cx={size / 2}
                cy={size / 2}
                r={r}
                fill="none"
                stroke={item.color}
                strokeWidth={stroke}
                strokeLinecap="round"
                strokeDasharray={circ}
                strokeDashoffset={circ * (1 - remainder)}
                transform={`rotate(-90 ${size / 2} ${size / 2})`}
                style={{ transition: 'stroke-dashoffset 320ms var(--lg-motion-ease)' }}
              />
            </g>
          );
        })}
      </svg>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
        {items.map((item) => (
          <div key={item.id} className="lg-row" style={{ gap: 7, fontSize: 12 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: item.color }} />
            <span className="lg-muted">{item.label}</span>
            <span className="lg-tabular" style={{ fontWeight: 700 }}>{Math.round(item.progress * 100)}%</span>
          </div>
        ))}
      </div>
    </div>
  );
}

// MARK: - LGCarousel (global drag coordinates, zero offset feedback)

export function LGCarousel<T extends { id: string }>({
  items,
  height = 150,
  renderItem,
}: {
  items: readonly T[];
  height?: number;
  renderItem: (item: T) => React.ReactNode;
}) {
  const { colors, config } = useLGTheme();
  const [index, setIndex] = useState(0);
  const [dragX, setDragX] = useState(0);
  const dragXRef = React.useRef(0);
  const startX = React.useRef<number | null>(null);
  const widthRef = React.useRef(400);

  if (items.length === 0) return null;
  const safeIndex = ((index % items.length) + items.length) % items.length;

  const step = (delta: number) => {
    setIndex((i) => (i + delta + items.length) % items.length);
  };

  const endSwipe = (el: HTMLDivElement, pointerId: number) => {
    if (startX.current === null) return;
    startX.current = null;
    try { el.releasePointerCapture(pointerId); } catch { /* ignore */ }
    if (dragXRef.current < -widthRef.current * 0.18) step(1);
    else if (dragXRef.current > widthRef.current * 0.18) step(-1);
    dragXRef.current = 0;
    setDragX(0);
  };

  return (
    <div
      style={{
        position: 'relative',
        width: '100%',
        height,
        borderRadius: scaledRadius(14, config),
        overflow: 'hidden',
        userSelect: 'none',
        touchAction: 'none',
      }}
      onPointerDown={(e) => {
        if ((e.target as HTMLElement).closest('button')) return;
        widthRef.current = e.currentTarget.clientWidth || 400;
        startX.current = e.clientX;
        dragXRef.current = 0;
        e.currentTarget.setPointerCapture(e.pointerId);
      }}
      onPointerMove={(e) => {
        if (startX.current === null) return;
        const dx = e.clientX - startX.current;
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
          transition: startX.current !== null ? 'none' : 'transform 320ms var(--lg-motion-ease)',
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
                  width: i === index ? 18 : 6,
                  borderRadius: 999,
                  background: i === index ? colors.accent : 'rgba(255,255,255,0.55)',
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

export function LGCollapse({ items }: { items: ReadonlyArray<{ id: string; title: string; content: React.ReactNode }> }) {
  const [openID, setOpenID] = useState<string | null>(items[0]?.id ?? null);
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
      {items.map((it) => {
        const open = openID === it.id;
        return (
          <LGPanelGlass key={it.id} radius={12} padding={0}>
            <button
              type="button"
              onClick={() => setOpenID(open ? null : it.id)}
              style={{
                width: '100%',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                padding: '10px 14px',
                border: 'none',
                background: 'transparent',
                cursor: 'pointer',
                fontSize: 13,
                fontWeight: 600,
              }}
            >
              <span>{it.title}</span>
              <LGIcon name={open ? 'chevronDown' : 'chevronRight'} size={14} style={{ color: 'var(--lg-fg-muted)' }} />
            </button>
            {open && <div style={{ padding: '0 14px 12px', color: 'var(--lg-fg-muted)', fontSize: 12.5 }}>{it.content}</div>}
          </LGPanelGlass>
        );
      })}
    </div>
  );
}

export function LGDisclosureCard({
  title,
  subtitle,
  defaultOpen = false,
  children,
}: {
  title: string;
  subtitle?: string;
  defaultOpen?: boolean;
  children: React.ReactNode;
}) {
  const [open, setOpen] = useState(defaultOpen);
  return (
    <LGCard padding={0}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ width: '100%', display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '12px 16px', border: 'none', background: 'none', cursor: 'pointer', textAlign: 'left' }}
      >
        <div>
          <div style={{ fontSize: 13.5, fontWeight: 650 }}>{title}</div>
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
        <LGIcon name={open ? 'chevronDown' : 'chevronRight'} size={14} />
      </button>
      {open && <div style={{ padding: '0 16px 14px' }}>{children}</div>}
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
