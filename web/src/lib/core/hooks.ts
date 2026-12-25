import { useEffect, useState, type RefObject } from 'react';

// MARK: - Zero-Allocation Passive Scroll Activity Gate

let scrollTrackerAttached = false;
let lastScrollTs = -Infinity;
let scrollIdleTimer: number | undefined;
let isScrollAttrActive = false;

const SCROLL_CLEAR_DELAY_MS = 240;

function scheduleScrollClearCheck(): void {
  if (scrollIdleTimer !== undefined || typeof window === 'undefined') return;
  const remaining = Math.max(24, SCROLL_CLEAR_DELAY_MS - (performance.now() - lastScrollTs));
  scrollIdleTimer = window.setTimeout(() => {
    scrollIdleTimer = undefined;
    const elapsed = performance.now() - lastScrollTs;
    if (elapsed >= SCROLL_CLEAR_DELAY_MS) {
      if (isScrollAttrActive && typeof document !== 'undefined') {
        isScrollAttrActive = false;
        document.documentElement.removeAttribute('data-lg-scrolling');
      }
    } else {
      scheduleScrollClearCheck();
    }
  }, remaining);
}

/**
 * Lazily attaches a single passive capture scroll listener on `window` that tracks
 * scroll timestamps with zero per-tick timer churn and sets `data-lg-scrolling="true"`
 * on `<html>` while actively scrolling.
 */
export function ensureScrollActivityTracker(): void {
  if (scrollTrackerAttached || typeof window === 'undefined') return;
  scrollTrackerAttached = true;
  window.addEventListener(
    'scroll',
    () => {
      lastScrollTs = performance.now();
      if (!isScrollAttrActive && typeof document !== 'undefined') {
        isScrollAttrActive = true;
        document.documentElement.setAttribute('data-lg-scrolling', 'true');
      }
      if (scrollIdleTimer === undefined) {
        scheduleScrollClearCheck();
      }
    },
    { capture: true, passive: true }
  );
}

/**
 * Returns true if any scroll event occurred within `windowMs` milliseconds.
 * Used to skip scroll-induced synthetic hover thrashing without blocking clicks/drags.
 */
export function isActivelyScrolling(windowMs = 130): boolean {
  if (typeof performance === 'undefined') return false;
  return performance.now() - lastScrollTs < windowMs;
}

/**
 * Closes popovers, selects, pickers, and menus on outside pointerdown or Escape.
 */
export function useClickOutsideAndEscape(
  ref: RefObject<HTMLElement | null>,
  open: boolean,
  onClose: () => void
) {
  useEffect(() => {
    if (!open) return;
    const onPointerDown = (e: PointerEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) {
        onClose();
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        onClose();
      }
    };
    window.addEventListener('pointerdown', onPointerDown, true);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      window.removeEventListener('pointerdown', onPointerDown, true);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [ref, open, onClose]);
}

/**
 * Keeps an element mounted through its CSS exit animation before unmounting.
 */
export function usePresence(
  open: boolean,
  durationMs = 180
): { mounted: boolean; state: 'open' | 'closed' } {
  const [mounted, setMounted] = useState(open);

  useEffect(() => {
    if (open) {
      setMounted(true);
      return;
    }
    if (!mounted) return;
    const isInstant =
      typeof document !== 'undefined' &&
      (document.documentElement.getAttribute('data-lg-motion') === 'instant' ||
        (typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches));
    const effectiveMs = isInstant ? 0 : durationMs;
    if (effectiveMs <= 0) {
      setMounted(false);
      return;
    }
    const timer = window.setTimeout(() => setMounted(false), effectiveMs);
    return () => window.clearTimeout(timer);
  }, [open, mounted, durationMs]);

  return {
    mounted: open || mounted,
    state: open ? 'open' : 'closed',
  };
}
