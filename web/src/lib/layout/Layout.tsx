import React from 'react';
import { LGIcon } from '../core/icons.tsx';
import { useLGTheme } from '../core/theme.tsx';

export function LGContainer({ maxWidth = 1160, padding = 0, children, style }: { maxWidth?: number; padding?: number; children: React.ReactNode; style?: React.CSSProperties }) {
  return <div style={{ width: '100%', maxWidth, margin: '0 auto', padding, ...style }}>{children}</div>;
}

export function LGSimpleGrid({ cols = 2, minItemWidth, gap = 14, children, style }: { cols?: number; minItemWidth?: number; gap?: number; children: React.ReactNode; style?: React.CSSProperties }) {
  const { config } = useLGTheme();
  return (
    <div
      style={{
        display: 'grid',
        gridTemplateColumns: minItemWidth ? `repeat(auto-fill, minmax(min(100%, ${minItemWidth}px), 1fr))` : `repeat(${cols}, minmax(0, 1fr))`,
        gap: gap * config.spaceScale,
        ...style,
      }}
    >
      {children}
    </div>
  );
}

export function LGCenter({ children, style }: { children: React.ReactNode; style?: React.CSSProperties }) {
  return <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', ...style }}>{children}</div>;
}

export function LGStack({ gap = 12, align = 'stretch', children, style }: { gap?: number; align?: React.CSSProperties['alignItems']; children: React.ReactNode; style?: React.CSSProperties }) {
  return <div style={{ display: 'flex', flexDirection: 'column', gap, alignItems: align, ...style }}>{children}</div>;
}

export function LGGroup({ gap = 10, wrap = true, align = 'center', justify = 'flex-start', children, style }: { gap?: number; wrap?: boolean; align?: React.CSSProperties['alignItems']; justify?: React.CSSProperties['justifyContent']; children: React.ReactNode; style?: React.CSSProperties }) {
  return <div style={{ display: 'flex', flexWrap: wrap ? 'wrap' : 'nowrap', gap, alignItems: align, justifyContent: justify, ...style }}>{children}</div>;
}

export function LGSpacer() {
  return <div style={{ flex: '1 1 auto' }} />;
}

export function LGFlowLayout({ gap = 8, children, style }: { gap?: number; children: React.ReactNode; style?: React.CSSProperties }) {
  return <div style={{ display: 'flex', flexWrap: 'wrap', gap, alignItems: 'center', ...style }}>{children}</div>;
}

export function LGAppShell({
  sidebar,
  content,
  inspector,
  height = 180,
}: {
  sidebar: React.ReactNode;
  content: React.ReactNode;
  inspector?: React.ReactNode;
  height?: number;
}) {
  return (
    <div
      style={{
        display: 'flex',
        width: '100%',
        height,
        borderRadius: 14,
        overflow: 'hidden',
        border: '0.6px solid color-mix(in srgb, var(--lg-border) 68%, transparent)',
        background: 'rgba(var(--lg-window-base-rgb), 0.34)',
      }}
    >
      <div style={{ width: 140, flexShrink: 0, padding: 10, borderRight: '0.5px solid color-mix(in srgb, var(--lg-fg) 8%, transparent)' }}>
        {sidebar}
      </div>
      <div style={{ flex: 1, minWidth: 0, padding: 12, overflow: 'auto' }}>{content}</div>
      {inspector && (
        <div style={{ width: 168, flexShrink: 0, padding: 10, borderLeft: '0.5px solid color-mix(in srgb, var(--lg-fg) 8%, transparent)' }}>
          {inspector}
        </div>
      )}
    </div>
  );
}

export function LGTrailingPanel({
  isOpen,
  width = 280,
  children,
}: {
  isOpen: boolean;
  width?: number;
  children: React.ReactNode;
}) {
  if (!isOpen) return null;
  return (
    <div
      className="lg-popover-glass"
      style={{ width, flexShrink: 0, height: '100%', padding: 16, overflowY: 'auto', borderRadius: 0, borderRight: 'none', borderTop: 'none', borderBottom: 'none' }}
    >
      {children}
    </div>
  );
}

export type LGTextStyle = 'largeTitle' | 'title' | 'headline' | 'body' | 'callout' | 'caption' | 'micro' | 'metric' | 'code';
export type LGTextTone = 'primary' | 'secondary' | 'tertiary' | 'accent' | 'info' | 'success' | 'warning' | 'danger';

export function LGText({
  variant = 'body',
  tone = 'primary',
  children,
  style,
}: {
  variant?: LGTextStyle;
  tone?: LGTextTone;
  children: React.ReactNode;
  style?: React.CSSProperties;
}) {
  return <span className={`lg-text-${variant} lg-tone-${tone}`} style={style}>{children}</span>;
}

export function LGLink({
  href = '#',
  children,
  external = false,
  onClick,
}: {
  href?: string;
  children: React.ReactNode;
  external?: boolean;
  onClick?: (e: React.MouseEvent<HTMLAnchorElement>) => void;
}) {
  return (
    <a
      className="lg-link lg-focusable"
      href={href}
      target={external ? '_blank' : undefined}
      rel={external ? 'noreferrer noopener' : undefined}
      onClick={onClick}
    >
      <span>{children}</span>
      {external && <LGIcon name="externalLink" size={12} />}
    </a>
  );
}
