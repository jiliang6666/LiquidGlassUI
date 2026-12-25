import React, { useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { useClickOutsideAndEscape, usePresence } from '../core/hooks.ts';
import { LGIcon } from '../core/icons.tsx';
import { LGFuzzy } from '../core/math.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGGlassSurface } from '../surfaces/Surfaces.tsx';
import { LGSheetTopBar } from '../navigation/Navigation.tsx';
import { LGButton, LGIconButton } from '../controls/Buttons.tsx';

// MARK: - LGDialog & LGDrawer & LGConfirmationDialog

export function LGDialog({
  isOpen,
  onClose,
  title,
  size = 'medium',
  footer,
  children,
}: {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  size?: 'small' | 'medium' | 'large';
  footer?: React.ReactNode;
  children: React.ReactNode;
}) {
  const presence = usePresence(isOpen, 180);

  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, onClose]);

  if (!presence.mounted || typeof document === 'undefined') return null;
  const maxW = size === 'small' ? 380 : size === 'large' ? 760 : 540;
  return createPortal(
    <div className="lg-modal-backdrop" data-state={presence.state} onClick={onClose}>
      <div
        className="lg-popover-glass lg-dialog-panel"
        data-state={presence.state}
        onClick={(e) => e.stopPropagation()}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        style={{
          width: '100%',
          maxWidth: maxW,
          borderRadius: 22,
          overflow: 'hidden',
        }}
      >
        <LGSheetTopBar title={title} onClose={onClose} />
        <div style={{ padding: 18, maxHeight: '65vh', overflowY: 'auto' }}>{children}</div>
        {footer && (
          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, padding: '12px 18px', borderTop: '0.5px solid color-mix(in srgb, var(--lg-fg) 9%, transparent)' }}>
            {footer}
          </div>
        )}
      </div>
    </div>,
    document.body
  );
}

export function LGDrawer({
  isOpen,
  onClose,
  title,
  edge = 'right',
  width = 340,
  children,
}: {
  isOpen: boolean;
  onClose: () => void;
  title?: string;
  edge?: 'left' | 'right';
  width?: number;
  children: React.ReactNode;
}) {
  const presence = usePresence(isOpen, 220);

  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, onClose]);

  if (!presence.mounted || typeof document === 'undefined') return null;
  return createPortal(
    <div
      className="lg-modal-backdrop"
      data-state={presence.state}
      onClick={onClose}
      style={{ justifyContent: edge === 'right' ? 'flex-end' : 'flex-start', padding: 10 }}
    >
      <div
        className="lg-popover-glass lg-drawer-panel"
        data-edge={edge}
        data-state={presence.state}
        role="dialog"
        aria-modal="true"
        aria-label={title ?? '侧边抽屉'}
        onClick={(e) => e.stopPropagation()}
        style={{
          width: Math.min(width, window.innerWidth - 20),
          height: '100%',
          borderRadius: 22,
          overflow: 'hidden',
          display: 'flex',
          flexDirection: 'column',
        }}
      >
        {title && <LGSheetTopBar title={title} onClose={onClose} />}
        <div style={{ flex: 1, overflowY: 'auto', padding: 18 }}>{children}</div>
      </div>
    </div>,
    document.body
  );
}

export function LGConfirmationDialog({
  isOpen,
  onClose,
  title,
  message,
  confirmLabel = '确认',
  cancelLabel = '取消',
  destructive = false,
  onConfirm,
}: {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  message: string;
  confirmLabel?: string;
  cancelLabel?: string;
  destructive?: boolean;
  onConfirm: () => void;
}) {
  const { colors } = useLGTheme();
  return (
    <LGDialog
      isOpen={isOpen}
      onClose={onClose}
      title={title}
      size="small"
      footer={
        <>
          <LGButton onClick={onClose}>{cancelLabel}</LGButton>
          <LGButton
            kind="prominent"
            tint={destructive ? colors.danger : undefined}
            onClick={() => {
              onConfirm();
              onClose();
            }}
          >
            {confirmLabel}
          </LGButton>
        </>
      }
    >
      <p style={{ margin: 0, color: 'var(--lg-fg-muted)', lineHeight: 1.6 }}>{message}</p>
    </LGDialog>
  );
}

// MARK: - LGPopconfirm & LGPopover

export function LGPopconfirm({
  title,
  trigger,
  onConfirm,
}: {
  title: string;
  trigger: React.ReactNode;
  onConfirm: () => void;
}) {
  const { colors } = useLGTheme();
  const [open, setOpen] = useState(false);
  const presence = usePresence(open, 140);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  return (
    <div ref={wrapRef} style={{ position: 'relative', display: 'inline-block' }}>
      <div onClick={() => setOpen((o) => !o)} style={{ display: 'inline-flex' }}>{trigger}</div>
      {presence.mounted && (
        <div
          style={{
            position: 'absolute',
            bottom: 'calc(100% + 8px)',
            left: '50%',
            transform: 'translateX(-50%)',
            zIndex: 90,
          }}
        >
          <div
            className="lg-popover-glass lg-popover-animated"
            data-state={presence.state}
            data-placement="top"
            style={{ width: 220, borderRadius: 14, padding: 12 }}
          >
            <div className="lg-row" style={{ gap: 6, marginBottom: 10 }}>
              <LGIcon name="warning" size={14} style={{ color: colors.warning }} />
              <span style={{ fontSize: 12.5 }}>{title}</span>
            </div>
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 6 }}>
              <LGButton size="small" onClick={() => setOpen(false)}>取消</LGButton>
              <LGButton size="small" kind="prominent" tint={colors.danger} onClick={() => { onConfirm(); setOpen(false); }}>确定</LGButton>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export function LGPopover({
  trigger,
  content,
  width = 240,
}: {
  trigger: React.ReactNode;
  content: React.ReactNode;
  width?: number;
}) {
  const [open, setOpen] = useState(false);
  const presence = usePresence(open, 140);
  const wrapRef = useRef<HTMLDivElement | null>(null);
  useClickOutsideAndEscape(wrapRef, open, () => setOpen(false));
  return (
    <div ref={wrapRef} style={{ position: 'relative', display: 'inline-block' }}>
      <div onClick={() => setOpen((o) => !o)} style={{ display: 'inline-flex' }}>{trigger}</div>
      {presence.mounted && (
        <div
          className="lg-popover-glass lg-popover-animated"
          data-state={presence.state}
          style={{ position: 'absolute', top: 'calc(100% + 8px)', left: 0, zIndex: 80, width, borderRadius: 14, padding: 12 }}
        >
          {content}
        </div>
      )}
    </div>
  );
}

// MARK: - LGTourOverlay

export interface LGTourStep {
  id: string;
  title: string;
  description: string;
}

export function LGTourOverlay({
  isOpen,
  steps,
  onClose,
}: {
  isOpen: boolean;
  steps: readonly LGTourStep[];
  onClose: () => void;
}) {
  const [index, setIndex] = useState(0);
  if (!isOpen || steps.length === 0) return null;
  const step = steps[index] ?? steps[0];
  return (
    <LGDialog
      isOpen={isOpen}
      onClose={onClose}
      title={`引导 ${index + 1} / ${steps.length} · ${step.title}`}
      size="small"
      footer={
        <>
          <LGButton disabled={index <= 0} onClick={() => setIndex((i) => Math.max(0, i - 1))}>上一步</LGButton>
          {index < steps.length - 1 ? (
            <LGButton kind="prominent" onClick={() => setIndex((i) => i + 1)}>下一步</LGButton>
          ) : (
            <LGButton kind="prominent" onClick={() => { setIndex(0); onClose(); }}>完成漫游</LGButton>
          )}
        </>
      }
    >
      <p style={{ margin: 0, lineHeight: 1.65, color: 'var(--lg-fg-muted)' }}>{step.description}</p>
    </LGDialog>
  );
}

// MARK: - LGCommandPalette (⌘K fuzzy search + keyboard navigation)

export interface LGCommandItem {
  id: string;
  title: string;
  subtitle?: string;
  category: string;
  icon: string;
  shortcut?: string;
  keywords?: string[];
  action: () => void;
}

export function LGCommandPalette({
  isOpen,
  onClose,
  items,
  placeholder = '搜索组件、导航或指令…',
}: {
  isOpen: boolean;
  onClose: () => void;
  items: readonly LGCommandItem[];
  placeholder?: string;
}) {
  const { colors } = useLGTheme();
  const [query, setQuery] = useState('');
  const [activeIndex, setActiveIndex] = useState(0);

  const ranked = useMemo(() => {
    const q = query.trim();
    if (!q) return items.map((item) => ({ item, score: 0, indices: [] as number[] }));
    return items
      .map((item) => {
        const titleM = LGFuzzy.match(q, item.title);
        const subM = item.subtitle ? LGFuzzy.match(q, item.subtitle) : null;
        const kwHit = (item.keywords ?? []).some((k) => k.toLowerCase().includes(q.toLowerCase()));
        if (!titleM && !subM && !kwHit) return null;
        return {
          item,
          score: (titleM?.score ?? 0) + (subM?.score ?? 0) * 0.4 + (kwHit ? 18 : 0),
          indices: titleM?.matchedIndices ?? [],
        };
      })
      .filter((x): x is NonNullable<typeof x> => x !== null)
      .sort((a, b) => b.score - a.score);
  }, [query, items]);

  const presence = usePresence(isOpen, 160);

  useEffect(() => {
    setActiveIndex(0);
  }, [query, isOpen]);

  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
      else if (e.key === 'ArrowDown') {
        e.preventDefault();
        setActiveIndex((i) => Math.min(ranked.length - 1, i + 1));
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        setActiveIndex((i) => Math.max(0, i - 1));
      } else if (e.key === 'Enter' && ranked[activeIndex]) {
        e.preventDefault();
        ranked[activeIndex].item.action();
        onClose();
        setQuery('');
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, ranked, activeIndex, onClose]);

  if (!presence.mounted || typeof document === 'undefined') return null;
  return createPortal(
    <div className="lg-modal-backdrop" data-state={presence.state} onClick={onClose} style={{ alignItems: 'flex-start', paddingTop: '14vh' }}>
      <div className="lg-dialog-panel" data-state={presence.state} style={{ width: '100%', maxWidth: 560 }}>
        <LGGlassSurface
          variant="regular"
          cornerRadius={20}
          padding={0}
          onClick={undefined}
          style={{ width: '100%', overflow: 'hidden' }}
        >
          <div role="dialog" aria-modal="true" aria-label="命令面板" onClick={(e) => e.stopPropagation()}>
            <div className="lg-row" style={{ padding: '12px 16px', gap: 10, borderBottom: '0.5px solid color-mix(in srgb, var(--lg-fg) 10%, transparent)' }}>
              <LGIcon name="search" size={16} style={{ color: 'var(--lg-fg-muted)' }} />
              <input
                autoFocus
                className="lg-input-el"
                value={query}
                placeholder={placeholder}
                onChange={(e) => setQuery(e.target.value)}
                style={{ fontSize: 15 }}
              />
              <span className="lg-text-caption lg-subtle" style={{ padding: '2px 6px', borderRadius: 6, background: 'color-mix(in srgb, var(--lg-fg) 7%, transparent)' }}>ESC</span>
            </div>
            <div style={{ maxHeight: 340, overflowY: 'auto', padding: 8 }}>
              {ranked.length === 0 ? (
                <div className="lg-subtle" style={{ padding: 28, textAlign: 'center', fontSize: 13 }}>未找到匹配指令</div>
              ) : (
                ranked.map((row, idx) => {
                  const selected = idx === activeIndex;
                  return (
                    <button
                      key={row.item.id}
                      type="button"
                      className="lg-sidebar-item lg-focusable"
                      data-selected={selected ? 'true' : 'false'}
                      onPointerMove={() => setActiveIndex(idx)}
                      onClick={() => {
                        row.item.action();
                        onClose();
                        setQuery('');
                      }}
                      style={{ padding: '9px 12px', gap: 10 }}
                    >
                      <LGIcon name={row.item.icon} size={15} style={{ color: selected ? colors.accent : undefined }} />
                      <div style={{ flex: 1, minWidth: 0, textAlign: 'left' }}>
                        <div style={{ fontWeight: 600 }}>
                          {row.indices.length > 0
                            ? [...row.item.title].map((ch, ci) =>
                                row.indices.includes(ci) ? (
                                  <mark key={ci} style={{ background: 'transparent', color: colors.accent, fontWeight: 800, textDecoration: 'underline' }}>{ch}</mark>
                                ) : (
                                  <span key={ci}>{ch}</span>
                                )
                              )
                            : row.item.title}
                        </div>
                        {row.item.subtitle && <div className="lg-text-caption lg-muted">{row.item.subtitle}</div>}
                      </div>
                      <span className="lg-text-caption lg-subtle">{row.item.shortcut ?? row.item.category}</span>
                    </button>
                  );
                })
              )}
            </div>
            <div className="lg-row" style={{ padding: '8px 14px', fontSize: 11, color: 'var(--lg-fg-subtle)', borderTop: '0.5px solid color-mix(in srgb, var(--lg-fg) 8%, transparent)' }}>
              <span>↑↓ 选择</span>
              <span>↵ 执行</span>
              <span>Esc 关闭</span>
              <div className="lg-spacer" />
              <span className="lg-tabular">{ranked.length} 项</span>
            </div>
          </div>
        </LGGlassSurface>
      </div>
    </div>,
    document.body
  );
}

// MARK: - LGTip (dismissible contextual hint) & LGImageLightbox

export function LGTip({
  title,
  message,
  icon = 'sparkles',
  presentation = 'inline',
  onDismiss,
}: {
  title: string;
  message: string;
  icon?: string;
  presentation?: 'inline' | 'floating';
  onDismiss?: () => void;
}) {
  const { colors } = useLGTheme();
  const body = (
    <div style={{ display: 'flex', alignItems: 'flex-start', gap: 10 }}>
      <LGIcon name={icon} size={16} style={{ color: colors.accent, marginTop: 2 }} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 13, fontWeight: 600 }}>{title}</div>
        <div className="lg-text-callout lg-muted" style={{ marginTop: 2 }}>{message}</div>
      </div>
      {onDismiss && <LGIconButton icon="close" label="不再提示" tooltip="" size={22} onClick={onDismiss} />}
    </div>
  );
  if (presentation === 'floating') {
    return <LGGlassSurface variant="regular" cornerRadius={14} padding={12}>{body}</LGGlassSurface>;
  }
  return (
    <div
      className="lg-subtle-fill"
      style={{
        padding: '10px 14px',
        borderRadius: 12,
        borderLeft: `3px solid ${colors.accent}`,
      }}
    >
      {body}
    </div>
  );
}

export function LGImageLightbox({
  isOpen,
  src,
  alt = '预览图片',
  onClose,
}: {
  isOpen: boolean;
  src: string;
  alt?: string;
  onClose: () => void;
}) {
  const presence = usePresence(isOpen, 180);
  const [scale, setScale] = useState(1);
  const [pan, setPan] = useState({ x: 0, y: 0 });
  const [dragging, setDragging] = useState(false);
  const startRef = useRef<{ x: number; y: number; ox: number; oy: number } | null>(null);

  useEffect(() => {
    if (!presence.mounted) {
      setScale(1);
      setPan({ x: 0, y: 0 });
      setDragging(false);
    }
  }, [presence.mounted]);

  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, onClose]);

  if (!presence.mounted || typeof document === 'undefined') return null;
  return createPortal(
    <div
      className="lg-modal-backdrop"
      data-state={presence.state}
      role="dialog"
      aria-modal="true"
      aria-label={alt}
      style={{ background: 'rgba(6, 8, 14, 0.82)', cursor: dragging ? 'grabbing' : 'zoom-out' }}
      onClick={onClose}
    >
      <div className="lg-dialog-panel" data-state={presence.state} style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <img
          src={src}
          alt={alt}
          draggable={false}
          onClick={(e) => e.stopPropagation()}
          onDoubleClick={() => {
            setScale((s) => (s > 1.1 ? 1 : 2));
            setPan({ x: 0, y: 0 });
          }}
          onPointerDown={(e) => {
            e.stopPropagation();
            e.currentTarget.setPointerCapture(e.pointerId);
            setDragging(true);
            startRef.current = { x: e.clientX, y: e.clientY, ox: pan.x, oy: pan.y };
          }}
          onPointerMove={(e) => {
            if (!dragging || !startRef.current) return;
            setPan({
              x: startRef.current.ox + (e.clientX - startRef.current.x),
              y: startRef.current.oy + (e.clientY - startRef.current.y),
            });
          }}
          onPointerUp={(e) => {
            setDragging(false);
            try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
          }}
          onPointerCancel={(e) => {
            setDragging(false);
            try { e.currentTarget.releasePointerCapture(e.pointerId); } catch { /* ignore */ }
          }}
          style={{
            maxWidth: '86vw',
            maxHeight: '82vh',
            borderRadius: 12,
            transform: `translate3d(${pan.x}px, ${pan.y}px, 0) scale(${scale})`,
            transition: dragging ? 'none' : 'transform 220ms var(--lg-motion-ease)',
            cursor: dragging ? 'grabbing' : 'grab',
            userSelect: 'none',
          }}
        />
      </div>
    </div>,
    document.body
  );
}
