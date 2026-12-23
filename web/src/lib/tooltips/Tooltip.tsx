import React, { createContext, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { LGGlassSurface } from '../surfaces/Surfaces.tsx';

interface TooltipState {
  text: string;
  rect: DOMRect;
  edge: 'top' | 'bottom' | 'left' | 'right';
}

interface TooltipCtx {
  show: (text: string, el: HTMLElement, edge?: 'top' | 'bottom' | 'left' | 'right') => void;
  hide: () => void;
}

type TooltipListener = (state: TooltipState | null) => void;

class TooltipStore {
  private listeners = new Set<TooltipListener>();
  private current: TooltipState | null = null;

  subscribe(fn: TooltipListener): () => void {
    this.listeners.add(fn);
    return () => this.listeners.delete(fn);
  }

  emit(next: TooltipState | null) {
    if (this.current === null && next === null) return;
    this.current = next;
    for (const fn of this.listeners) fn(next);
  }
}

const TooltipContext = createContext<TooltipCtx>({ show: () => {}, hide: () => {} });

/** Isolated leaf portal so hovering tooltips NEVER re-renders the host app tree. */
function LGTooltipPortal({ store }: { store: TooltipStore }) {
  const [state, setState] = useState<TooltipState | null>(null);

  useEffect(() => {
    const unsub = store.subscribe(setState);
    const dismiss = () => store.emit(null);
    window.addEventListener('scroll', dismiss, true);
    window.addEventListener('blur', dismiss);
    window.addEventListener('pointerdown', dismiss, true);
    return () => {
      unsub();
      window.removeEventListener('scroll', dismiss, true);
      window.removeEventListener('blur', dismiss);
      window.removeEventListener('pointerdown', dismiss, true);
    };
  }, [store]);

  if (!state || typeof document === 'undefined') return null;

  const { rect, edge } = state;
  let bubbleStyle: React.CSSProperties;
  if (edge === 'top') {
    bubbleStyle = {
      left: Math.min(window.innerWidth - 16, Math.max(16, rect.left + rect.width / 2)),
      top: Math.max(8, rect.top - 8),
      transform: 'translate(-50%, -100%)',
    };
  } else if (edge === 'bottom') {
    bubbleStyle = {
      left: Math.min(window.innerWidth - 16, Math.max(16, rect.left + rect.width / 2)),
      top: Math.min(window.innerHeight - 16, rect.bottom + 8),
      transform: 'translate(-50%, 0)',
    };
  } else if (edge === 'left') {
    bubbleStyle = {
      left: Math.max(8, rect.left - 8),
      top: rect.top + rect.height / 2,
      transform: 'translate(-100%, -50%)',
    };
  } else {
    bubbleStyle = {
      left: Math.min(window.innerWidth - 8, rect.right + 8),
      top: rect.top + rect.height / 2,
      transform: 'translate(0, -50%)',
    };
  }

  return createPortal(
    <div
      className="lg-tooltip-bubble"
      data-multiline={state.text.length > 26 || state.text.includes('\n') ? 'true' : 'false'}
      style={bubbleStyle}
      role="tooltip"
    >
      {state.text}
    </div>,
    document.body
  );
}

/** Single-instance, zero-delay, non-blocking (`pointer-events: none`) tooltip provider. */
export function LGTooltipProvider({ children }: { children: React.ReactNode }) {
  const storeRef = useRef<TooltipStore | null>(null);
  if (!storeRef.current) storeRef.current = new TooltipStore();
  const store = storeRef.current;

  const ctx = useMemo<TooltipCtx>(
    () => ({
      show: (text, el, edge = 'top') => {
        if (!text) return;
        store.emit({ text, rect: el.getBoundingClientRect(), edge });
      },
      hide: () => store.emit(null),
    }),
    [store]
  );

  return (
    <TooltipContext.Provider value={ctx}>
      {children}
      <LGTooltipPortal store={store} />
    </TooltipContext.Provider>
  );
}

export function useLGTooltip() {
  return useContext(TooltipContext);
}

export function LGTooltip({
  text,
  edge = 'top',
  children,
}: {
  text: string;
  edge?: 'top' | 'bottom' | 'left' | 'right';
  children: React.ReactElement;
}) {
  const { show, hide } = useLGTooltip();
  if (!text) return children;
  return (
    <span
      style={{ display: 'inline-flex' }}
      onPointerEnter={(e) => show(text, e.currentTarget, edge)}
      onPointerLeave={hide}
      onClick={hide}
    >
      {children}
    </span>
  );
}

/** Rich contextual hover card with safe bridge delay so moving into the card keeps it open. */
export function LGHoverCard({
  trigger,
  content,
  edge = 'bottom',
  maxWidth = 280,
}: {
  trigger: React.ReactNode;
  content: React.ReactNode;
  edge?: 'top' | 'bottom';
  maxWidth?: number;
}) {
  const [open, setOpen] = useState(false);
  const timerRef = useRef<number | undefined>(undefined);

  const scheduleOpen = () => {
    window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(() => setOpen(true), 220);
  };
  const scheduleClose = () => {
    window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(() => setOpen(false), 160);
  };

  useEffect(() => () => window.clearTimeout(timerRef.current), []);

  return (
    <span
      style={{ position: 'relative', display: 'inline-flex' }}
      onPointerEnter={scheduleOpen}
      onPointerLeave={scheduleClose}
    >
      {trigger}
      {open && (
        <div
          style={{
            position: 'absolute',
            left: '50%',
            ...(edge === 'bottom' ? { top: '100%', paddingTop: 10 } : { bottom: '100%', paddingBottom: 10 }),
            transform: 'translateX(-50%)',
            zIndex: 70,
            width: maxWidth,
          }}
        >
          <LGGlassSurface
            variant="regular"
            cornerRadius={14}
            padding={14}
            style={{ animation: 'lg-pop-in 150ms var(--lg-motion-ease)' }}
          >
            {content}
          </LGGlassSurface>
        </div>
      )}
    </span>
  );
}
