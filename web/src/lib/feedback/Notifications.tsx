import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { LGIcon } from '../core/icons.tsx';
import { useLGTheme } from '../core/theme.tsx';
import { LGGlassSurface } from '../surfaces/Surfaces.tsx';
import { LGIconButton, LGPillButton } from '../controls/Buttons.tsx';

export type LGTone = 'info' | 'success' | 'warning' | 'danger';
export type LGToastPlacement = 'topLeading' | 'topCenter' | 'topTrailing' | 'bottomLeading' | 'bottomCenter' | 'bottomTrailing';

export interface LGToastEntry {
  id: string;
  title: string;
  message?: string;
  tone: LGTone;
  placement: LGToastPlacement;
  repeatCount: number;
  actionTitle?: string;
  onAction?: () => void;
  durationMs: number;
  closing?: boolean;
}

interface ToastCtx {
  push: (opts: Omit<LGToastEntry, 'id' | 'repeatCount' | 'placement' | 'durationMs' | 'closing'> & { placement?: LGToastPlacement; durationMs?: number }) => void;
  dismiss: (id: string) => void;
  dismissAll: () => void;
}

type ToastListener = (entries: LGToastEntry[]) => void;

class ToastStore {
  private entries: LGToastEntry[] = [];
  private listeners = new Set<ToastListener>();
  private timers = new Map<string, number>();
  private exitTimers = new Map<string, number>();
  private hovered = new Set<string>();

  subscribe(fn: ToastListener): () => void {
    this.listeners.add(fn);
    return () => this.listeners.delete(fn);
  }

  private emit() {
    for (const fn of this.listeners) fn(this.entries);
  }

  private removeNow(id: string) {
    const et = this.exitTimers.get(id);
    if (et) window.clearTimeout(et);
    this.exitTimers.delete(id);
    this.entries = this.entries.filter((e) => e.id !== id);
    this.emit();
  }

  dismiss(id: string) {
    const t = this.timers.get(id);
    if (t) window.clearTimeout(t);
    this.timers.delete(id);
    this.hovered.delete(id);

    const existing = this.entries.find((e) => e.id === id);
    if (!existing || existing.closing) return;

    const isInstant =
      typeof document !== 'undefined' &&
      (document.documentElement.getAttribute('data-lg-motion') === 'instant' ||
        (typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches));

    if (isInstant || typeof window === 'undefined') {
      this.removeNow(id);
      return;
    }

    this.entries = this.entries.map((e) => (e.id === id ? { ...e, closing: true } : e));
    this.emit();
    const et = window.setTimeout(() => this.removeNow(id), 180);
    this.exitTimers.set(id, et);
  }

  scheduleDismiss(id: string, ms: number) {
    const existing = this.timers.get(id);
    if (existing) window.clearTimeout(existing);
    if (ms <= 0 || typeof window === 'undefined') return;
    const t = window.setTimeout(() => {
      if (!this.hovered.has(id)) this.dismiss(id);
    }, ms);
    this.timers.set(id, t);
  }

  setHovered(id: string, hovering: boolean) {
    if (hovering) {
      this.hovered.add(id);
      const t = this.timers.get(id);
      if (t) window.clearTimeout(t);
    } else {
      this.hovered.delete(id);
      this.scheduleDismiss(id, 1400);
    }
  }

  push(opts: Omit<LGToastEntry, 'id' | 'repeatCount' | 'placement' | 'durationMs' | 'closing'> & { placement?: LGToastPlacement; durationMs?: number }) {
    const placement = opts.placement ?? 'topTrailing';
    const durationMs = opts.durationMs ?? 3600;
    const dup = this.entries.find((e) => e.title === opts.title && e.tone === opts.tone && e.placement === placement);
    if (dup) {
      const et = this.exitTimers.get(dup.id);
      if (et) window.clearTimeout(et);
      this.exitTimers.delete(dup.id);
      this.scheduleDismiss(dup.id, durationMs);
      this.entries = this.entries.map((e) =>
        e.id === dup.id ? { ...e, closing: false, repeatCount: e.repeatCount + 1 } : e
      );
    } else {
      const id = `toast-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
      this.scheduleDismiss(id, durationMs);
      this.entries = [...this.entries.slice(-7), { ...opts, id, placement, durationMs, repeatCount: 1, closing: false }];
    }
    this.emit();
  }

  dismissAll() {
    for (const t of this.timers.values()) window.clearTimeout(t);
    for (const et of this.exitTimers.values()) window.clearTimeout(et);
    this.timers.clear();
    this.exitTimers.clear();
    this.hovered.clear();
    this.entries = [];
    this.emit();
  }

  destroy() {
    for (const t of this.timers.values()) window.clearTimeout(t);
    for (const et of this.exitTimers.values()) window.clearTimeout(et);
    this.timers.clear();
    this.exitTimers.clear();
    this.hovered.clear();
    this.listeners.clear();
  }
}

const ToastContext = createContext<ToastCtx>({ push: () => {}, dismiss: () => {}, dismissAll: () => {} });

/** Isolated portal leaf so toast pushes/dismissals never re-render the host app tree. */
function LGToastViewport({ store }: { store: ToastStore }) {
  const [entries, setEntries] = useState<LGToastEntry[]>([]);
  useEffect(() => store.subscribe(setEntries), [store]);

  if (entries.length === 0 || typeof document === 'undefined') return null;

  const placements: LGToastPlacement[] = ['topLeading', 'topCenter', 'topTrailing', 'bottomLeading', 'bottomCenter', 'bottomTrailing'];
  const posStyle = (p: LGToastPlacement): React.CSSProperties => {
    const base: React.CSSProperties = { position: 'fixed', zIndex: 900, display: 'flex', flexDirection: 'column', gap: 8, pointerEvents: 'none', maxWidth: 'calc(100vw - 24px)' };
    if (p.startsWith('top')) base.top = 18;
    else base.bottom = 18;
    if (p.endsWith('Leading')) base.left = 18;
    else if (p.endsWith('Trailing')) base.right = 18;
    else {
      base.left = '50%';
      base.transform = 'translateX(-50%)';
    }
    return base;
  };

  return createPortal(
    <>
      {placements.map((p) => {
        const list = entries.filter((e) => e.placement === p);
        if (list.length === 0) return null;
        return (
          <div key={p} style={posStyle(p)}>
            {list.map((entry) => (
              <LGToastCard
                key={entry.id}
                entry={entry}
                onDismiss={() => store.dismiss(entry.id)}
                onHover={(h) => store.setHovered(entry.id, h)}
              />
            ))}
          </div>
        );
      })}
    </>,
    document.body
  );
}

export function LGToastProvider({ children }: { children: React.ReactNode }) {
  const storeRef = useRef<ToastStore | null>(null);
  if (!storeRef.current) storeRef.current = new ToastStore();
  const store = storeRef.current;

  useEffect(() => () => store.destroy(), [store]);

  const push = useCallback<ToastCtx['push']>((opts) => store.push(opts), [store]);
  const dismiss = useCallback<ToastCtx['dismiss']>((id) => store.dismiss(id), [store]);
  const dismissAll = useCallback<ToastCtx['dismissAll']>(() => store.dismissAll(), [store]);

  const value = useMemo(() => ({ push, dismiss, dismissAll }), [push, dismiss, dismissAll]);

  return (
    <ToastContext.Provider value={value}>
      {children}
      <LGToastViewport store={store} />
    </ToastContext.Provider>
  );
}

function LGToastCard({
  entry,
  onDismiss,
  onHover,
}: {
  entry: LGToastEntry;
  onDismiss: () => void;
  onHover: (hovering: boolean) => void;
}) {
  const { colors } = useLGTheme();
  const [drag, setDrag] = useState({ x: 0, y: 0 });
  const dragRef = useRef({ x: 0, y: 0 });
  const originRef = useRef<{ x: number; y: number } | null>(null);
  const tint = entry.tone === 'success' ? colors.success : entry.tone === 'warning' ? colors.warning : entry.tone === 'danger' ? colors.danger : colors.info;
  const icon = entry.tone === 'success' ? 'success' : entry.tone === 'warning' ? 'warning' : entry.tone === 'danger' ? 'error' : 'info';

  const endDrag = (el: HTMLDivElement, pointerId: number) => {
    if (!originRef.current) return;
    originRef.current = null;
    try { el.releasePointerCapture(pointerId); } catch { /* ignore */ }
    const shouldClose = Math.abs(dragRef.current.x) > 95 || Math.abs(dragRef.current.y) > 48;
    if (shouldClose) {
      onDismiss();
    } else {
      dragRef.current = { x: 0, y: 0 };
      setDrag({ x: 0, y: 0 });
    }
  };

  const isDragging = drag.x !== 0 || drag.y !== 0;

  return (
    <div
      role={entry.tone === 'danger' ? 'alert' : 'status'}
      aria-live={entry.tone === 'danger' ? 'assertive' : 'polite'}
      className="lg-toast-card"
      data-edge={entry.placement.startsWith('top') ? 'top' : 'bottom'}
      data-state={entry.closing ? 'closed' : 'open'}
      style={{
        pointerEvents: entry.closing ? 'none' : 'auto',
        touchAction: 'pan-y',
      }}
      onPointerEnter={() => onHover(true)}
      onPointerLeave={() => onHover(false)}
      onPointerDown={(e) => {
        if (entry.closing || (e.target as HTMLElement).closest('button')) return;
        e.currentTarget.setPointerCapture(e.pointerId);
        originRef.current = { x: e.clientX, y: e.clientY };
        dragRef.current = { x: 0, y: 0 };
      }}
      onPointerMove={(e) => {
        if (!originRef.current) return;
        const next = { x: e.clientX - originRef.current.x, y: e.clientY - originRef.current.y };
        dragRef.current = next;
        setDrag(next);
      }}
      onPointerUp={(e) => endDrag(e.currentTarget, e.pointerId)}
      onPointerCancel={(e) => endDrag(e.currentTarget, e.pointerId)}
    >
      <div
        style={{
          transform: isDragging ? `translate3d(${drag.x}px, ${drag.y}px, 0)` : undefined,
          opacity: isDragging ? Math.max(0.25, 1 - (Math.abs(drag.x) + Math.abs(drag.y)) / 220) : undefined,
          transition: originRef.current ? 'none' : 'transform 220ms var(--lg-spring-ease), opacity 180ms ease',
        }}
      >
        <LGGlassSurface
          variant="regular"
          cornerRadius={18}
          padding="10px 10px 10px 14px"
          style={{
            minWidth: 248,
            maxWidth: 'min(370px, calc(100vw - 36px))',
            display: 'flex',
            alignItems: 'center',
            gap: 10,
          }}
        >
          <span style={{ width: 3.5, alignSelf: 'stretch', borderRadius: 999, background: tint, flexShrink: 0 }} />
          <LGIcon name={icon} size={17} style={{ color: tint }} />
          <div style={{ flex: 1, minWidth: 0 }}>
            <div className="lg-row" style={{ gap: 6 }}>
              <span style={{ fontSize: 13, fontWeight: 600 }}>{entry.title}</span>
              {entry.repeatCount > 1 && (
                <span
                  className="lg-tabular"
                  style={{
                    fontSize: 10.5,
                    fontWeight: 700,
                    padding: '1px 6px',
                    borderRadius: 999,
                    color: tint,
                    background: `color-mix(in srgb, ${tint} 20%, transparent)`,
                  }}
                >
                  ×{entry.repeatCount}
                </span>
              )}
            </div>
            {entry.message && <div className="lg-text-caption lg-muted" style={{ marginTop: 2 }}>{entry.message}</div>}
          </div>
          {entry.actionTitle && entry.onAction && (
            <LGPillButton
              tone="accent"
              onClick={() => {
                entry.onAction?.();
                onDismiss();
              }}
            >
              {entry.actionTitle}
            </LGPillButton>
          )}
          <LGIconButton icon="close" label="关闭通知" tooltip="" size={22} cornerRadius={999} onClick={onDismiss} />
        </LGGlassSurface>
      </div>
    </div>
  );
}

export function useLGToast() {
  return useContext(ToastContext);
}

// MARK: - Inline Alert / Notice / Callout

export function LGAlert({
  title,
  message,
  tone = 'info',
  onClose,
}: {
  title: string;
  message?: string;
  tone?: LGTone;
  onClose?: () => void;
}) {
  const { colors, isDark } = useLGTheme();
  const c = tone === 'success' ? colors.success : tone === 'warning' ? colors.warning : tone === 'danger' ? colors.danger : colors.info;
  const icon = tone === 'success' ? 'success' : tone === 'warning' ? 'warning' : tone === 'danger' ? 'error' : 'info';
  return (
    <div
      role="alert"
      style={{
        display: 'flex',
        alignItems: 'flex-start',
        gap: 10,
        padding: '10px 14px',
        borderRadius: 12,
        background: `color-mix(in srgb, ${c} ${isDark ? 18 : 11}%, transparent)`,
        border: `0.7px solid color-mix(in srgb, ${c} 32%, transparent)`,
      }}
    >
      <LGIcon name={icon} size={16} style={{ color: c, marginTop: 2 }} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 13, fontWeight: 600, color: c }}>{title}</div>
        {message && <div className="lg-text-callout" style={{ marginTop: 2, color: 'var(--lg-fg-muted)' }}>{message}</div>}
      </div>
      {onClose && <LGIconButton icon="close" label="关闭" tooltip="" size={22} onClick={onClose} />}
    </div>
  );
}

export function LGNotice(props: { text: string; tone?: LGTone }) {
  return <LGAlert title={props.text} tone={props.tone ?? 'info'} />;
}

export function LGCallout({
  title,
  message,
  tone = 'info',
  trailing,
}: {
  title: string;
  message: string;
  tone?: LGTone;
  trailing?: React.ReactNode;
}) {
  const { colors } = useLGTheme();
  const c = tone === 'success' ? colors.success : tone === 'warning' ? colors.warning : tone === 'danger' ? colors.danger : colors.info;
  return (
    <div className="lg-subtle-fill lg-row" style={{ padding: '12px 14px', borderRadius: 12, gap: 12 }}>
      <span style={{ width: 3, alignSelf: 'stretch', borderRadius: 999, background: c, flexShrink: 0 }} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 13, fontWeight: 600 }}>{title}</div>
        <div className="lg-text-callout lg-muted" style={{ marginTop: 2 }}>{message}</div>
      </div>
      {trailing}
    </div>
  );
}
