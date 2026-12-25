import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { clamp01, hexToRGBTriplet, parseHex } from './color.ts';
import { ensureScrollActivityTracker } from './hooks.ts';
import {
  LG_DEFAULT_PALETTE_ID,
  LG_PALETTES,
  resolvePaletteColors,
  type LGAppearanceOverrides,
  type LGColorMap,
} from './palettes.ts';
import {
  fontFamilyForDesign,
  LG_DEFAULT_CONFIG,
  mergeOverrides,
  resolveChartStyle,
  type LGAppearanceMode,
  type LGChartStyle,
  type LGComponentConfig,
  type LGComponentOverrides,
} from './spec.ts';

export interface LGAppearancePreferences {
  paletteID: string;
  mode: LGAppearanceMode;
  dynamicGlass: boolean;
  backgroundMotion: boolean;
  backgroundIntensity: number;
  backgroundTransparency: number;
  cardTransparency: number;
  colorSoftness: number;
  backgroundGlow: number;
  overrides: LGAppearanceOverrides;
}

export const LG_DEFAULT_PREFERENCES: LGAppearancePreferences = {
  paletteID: LG_PALETTES.some((p) => p.id === 'suwu') ? 'suwu' : LG_DEFAULT_PALETTE_ID,
  mode: 'light',
  dynamicGlass: true,
  backgroundMotion: true,
  backgroundIntensity: 0.58,
  backgroundTransparency: 0.45,
  cardTransparency: 0.42,
  colorSoftness: 0.5,
  backgroundGlow: 0.55,
  overrides: {},
};

const STORAGE_KEY = 'liquid-glass-ui.web.preferences.v2';

export function sanitizePreferences(raw: Partial<LGAppearancePreferences> | null | undefined): LGAppearancePreferences {
  if (!raw || typeof raw !== 'object') return LG_DEFAULT_PREFERENCES;
  const paletteExists = typeof raw.paletteID === 'string' && LG_PALETTES.some((p) => p.id === raw.paletteID);
  const mode: LGAppearanceMode =
    raw.mode === 'light' || raw.mode === 'dark' || raw.mode === 'system' ? raw.mode : LG_DEFAULT_PREFERENCES.mode;
  const safeNum = (v: unknown, fallback: number, min = 0, max = 1) =>
    typeof v === 'number' && Number.isFinite(v) ? Math.min(max, Math.max(min, v)) : fallback;
  const safeOverrides: LGAppearanceOverrides = {};
  if (raw.overrides && typeof raw.overrides === 'object') {
    for (const [palID, entry] of Object.entries(raw.overrides)) {
      if (!entry || typeof entry !== 'object') continue;
      const cleanMode = (m: unknown): Partial<LGColorMap> | undefined => {
        if (!m || typeof m !== 'object') return undefined;
        const out: Partial<LGColorMap> = {};
        for (const [k, hex] of Object.entries(m as Record<string, unknown>)) {
          if (typeof hex === 'string' && parseHex(hex)) out[k as keyof LGColorMap] = hex;
        }
        return Object.keys(out).length > 0 ? out : undefined;
      };
      const light = cleanMode((entry as { light?: unknown }).light);
      const dark = cleanMode((entry as { dark?: unknown }).dark);
      if (light || dark) safeOverrides[palID] = { ...(light ? { light } : {}), ...(dark ? { dark } : {}) };
    }
  }
  return {
    paletteID: paletteExists ? raw.paletteID! : LG_DEFAULT_PREFERENCES.paletteID,
    mode,
    dynamicGlass: typeof raw.dynamicGlass === 'boolean' ? raw.dynamicGlass : LG_DEFAULT_PREFERENCES.dynamicGlass,
    backgroundMotion: typeof raw.backgroundMotion === 'boolean' ? raw.backgroundMotion : LG_DEFAULT_PREFERENCES.backgroundMotion,
    backgroundIntensity: safeNum(raw.backgroundIntensity, LG_DEFAULT_PREFERENCES.backgroundIntensity),
    backgroundTransparency: safeNum(raw.backgroundTransparency, LG_DEFAULT_PREFERENCES.backgroundTransparency),
    cardTransparency: safeNum(raw.cardTransparency, LG_DEFAULT_PREFERENCES.cardTransparency),
    colorSoftness: safeNum(raw.colorSoftness, LG_DEFAULT_PREFERENCES.colorSoftness),
    backgroundGlow: safeNum(raw.backgroundGlow, LG_DEFAULT_PREFERENCES.backgroundGlow, 0.2, 1),
    overrides: safeOverrides,
  };
}

export interface LGThemeContextValue {
  preferences: LGAppearancePreferences;
  setPreferences: React.Dispatch<React.SetStateAction<LGAppearancePreferences>>;
  updatePreferences: (patch: Partial<LGAppearancePreferences>) => void;
  setScopedOverride: (paletteID: string, mode: 'light' | 'dark', role: keyof LGColorMap, hex: string | null) => void;
  clearScopedOverrides: (paletteID: string, mode: 'light' | 'dark') => void;
  resetPreferences: () => void;
  isDark: boolean;
  reduceMotion: boolean;
  reduceTransparency: boolean;
  increaseContrast: boolean;
  usesDynamicGlass: boolean;
  colors: LGColorMap;
  config: LGComponentConfig;
  setConfig: React.Dispatch<React.SetStateAction<LGComponentConfig>>;
  updateConfig: (patch: Partial<LGComponentConfig>) => void;
  chartStyle: LGChartStyle;
  effectiveChartStyle: LGChartStyle;
  setChartStyle: (style: LGChartStyle) => void;
}

const ThemeContext = createContext<LGThemeContextValue | null>(null);
const OverridesContext = createContext<LGComponentOverrides>({});
const ChartStyleContext = createContext<LGChartStyle | null>(null);

function loadStoredPreferences(): LGAppearancePreferences {
  if (typeof window === 'undefined') return LG_DEFAULT_PREFERENCES;
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return LG_DEFAULT_PREFERENCES;
    return sanitizePreferences(JSON.parse(raw) as Partial<LGAppearancePreferences>);
  } catch {
    return LG_DEFAULT_PREFERENCES;
  }
}

function useMediaQuery(query: string): boolean {
  const [matches, setMatches] = useState<boolean>(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false;
    return window.matchMedia(query).matches;
  });
  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia(query);
    const handler = (e: MediaQueryListEvent) => setMatches(e.matches);
    setMatches(mq.matches);
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, [query]);
  return matches;
}

export interface LGThemeProviderProps {
  children: React.ReactNode;
  initialPreferences?: Partial<LGAppearancePreferences>;
  initialConfig?: Partial<LGComponentConfig>;
  initialChartStyle?: LGChartStyle;
  persist?: boolean;
}

export function LGThemeProvider({
  children,
  initialPreferences,
  initialConfig,
  initialChartStyle = 'liquidGlass',
  persist = true,
}: LGThemeProviderProps) {
  const [preferences, setPreferences] = useState<LGAppearancePreferences>(() =>
    sanitizePreferences({
      ...(persist ? loadStoredPreferences() : LG_DEFAULT_PREFERENCES),
      ...initialPreferences,
    })
  );
  const [config, setConfig] = useState<LGComponentConfig>(() => ({
    ...LG_DEFAULT_CONFIG,
    ...initialConfig,
  }));
  const [chartStyle, setChartStyle] = useState<LGChartStyle>(initialChartStyle);

  const systemDark = useMediaQuery('(prefers-color-scheme: dark)');
  const reduceMotion = useMediaQuery('(prefers-reduced-motion: reduce)');
  const reduceTransparency = useMediaQuery('(prefers-reduced-transparency: reduce)');
  const increaseContrast = useMediaQuery('(prefers-contrast: more)');

  const isDark = preferences.mode === 'system' ? systemDark : preferences.mode === 'dark';
  const usesDynamicGlass = preferences.dynamicGlass && !reduceTransparency;
  const effectiveChartStyle = resolveChartStyle(chartStyle, usesDynamicGlass);

  const colors = useMemo(
    () =>
      resolvePaletteColors(
        preferences.paletteID,
        isDark,
        preferences.colorSoftness,
        increaseContrast,
        preferences.overrides
      ),
    [preferences.paletteID, isDark, preferences.colorSoftness, increaseContrast, preferences.overrides]
  );

  const persistTimerRef = useRef<number | undefined>(undefined);
  const latestPrefsRef = useRef(preferences);
  const persistDirtyRef = useRef(false);
  latestPrefsRef.current = preferences;

  // Debounce localStorage writes (200ms) so dragging appearance sliders never blocks main thread
  useEffect(() => {
    if (!persist || typeof window === 'undefined') return;
    persistDirtyRef.current = true;
    window.clearTimeout(persistTimerRef.current);
    persistTimerRef.current = window.setTimeout(() => {
      persistDirtyRef.current = false;
      try {
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(latestPrefsRef.current));
      } catch {
        // Ignore storage quota errors
      }
    }, 200);
    return () => {
      window.clearTimeout(persistTimerRef.current);
    };
  }, [preferences, persist]);

  useEffect(() => {
    if (!persist || typeof window === 'undefined') return;
    const flush = () => {
      if (!persistDirtyRef.current) return;
      persistDirtyRef.current = false;
      window.clearTimeout(persistTimerRef.current);
      try {
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify(latestPrefsRef.current));
      } catch {
        // Ignore storage quota errors
      }
    };
    window.addEventListener('pagehide', flush);
    return () => {
      window.removeEventListener('pagehide', flush);
      flush();
    };
  }, [persist]);

  // Track keyboard vs pointer modality directly on <html> attribute — zero React tree re-renders!
  useEffect(() => {
    if (typeof document === 'undefined') return;
    ensureScrollActivityTracker();
    const root = document.documentElement;
    root.setAttribute('data-lg-focus-visible', 'false');
    let current = false;
    const setVisible = (next: boolean) => {
      if (current === next) return;
      current = next;
      root.setAttribute('data-lg-focus-visible', next ? 'true' : 'false');
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Tab' || e.key === 'ArrowUp' || e.key === 'ArrowDown' || e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
        setVisible(true);
      }
    };
    const onPointerDown = () => setVisible(false);
    window.addEventListener('keydown', onKeyDown, true);
    window.addEventListener('pointerdown', onPointerDown, true);
    return () => {
      window.removeEventListener('keydown', onKeyDown, true);
      window.removeEventListener('pointerdown', onPointerDown, true);
    };
  }, []);

  const appliedDomRef = useRef<{
    mounted: boolean;
    attrs: Record<string, string>;
    vars: Record<string, string | null>;
  }>({ mounted: false, attrs: {}, vars: {} });
  const domSyncRafRef = useRef<number | null>(null);

  // Sync design tokens and runtime appearance settings onto <html> with rAF coalescing & diffing
  useEffect(() => {
    if (typeof document === 'undefined') return;

    const nextAttrs: Record<string, string> = {
      'data-lg-theme': preferences.paletteID,
      'data-lg-mode': preferences.mode,
      'data-lg-resolved-mode': isDark ? 'dark' : 'light',
      'data-lg-glass': usesDynamicGlass ? 'true' : 'false',
      'data-lg-reduced-transparency': reduceTransparency ? 'true' : 'false',
      'data-lg-motion': reduceMotion ? 'instant' : config.motion,
      'data-lg-corners': config.corners,
    };

    const roleVarMap: Record<keyof LGColorMap, string> = {
      windowBase: '--lg-window-base',
      pigmentPrimary: '--lg-pigment-primary',
      pigmentSecondary: '--lg-pigment-secondary',
      pigmentCompanion: '--lg-pigment-companion',
      cardTint: '--lg-card-tint',
      accent: '--lg-accent',
      accentSecondary: '--lg-accent-secondary',
      highlight: '--lg-highlight',
      chartTertiary: '--lg-chart-tertiary',
      chartQuaternary: '--lg-chart-quaternary',
      selectionFill: '--lg-selection-fill',
      selectionStroke: '--lg-selection-stroke',
      icon: '--lg-icon',
      border: '--lg-border',
      focusRing: '--lg-focus-ring',
      info: '--lg-info',
      success: '--lg-success',
      warning: '--lg-warning',
      danger: '--lg-danger',
    };

    const nextVars: Record<string, string | null> = {};
    for (const [role, cssVar] of Object.entries(roleVarMap) as Array<[keyof LGColorMap, string]>) {
      const hex = colors[role];
      nextVars[cssVar] = hex;
      nextVars[`${cssVar}-rgb`] = hexToRGBTriplet(hex);
    }

    nextVars['--lg-bg-intensity'] = String(clamp01(preferences.backgroundIntensity));
    nextVars['--lg-bg-transparency'] = String(clamp01(preferences.backgroundTransparency));
    nextVars['--lg-card-transparency'] = String(clamp01(preferences.cardTransparency));
    nextVars['--lg-bg-glow'] = String(Math.min(1, Math.max(0.2, preferences.backgroundGlow)));

    const effectiveRadiusScale =
      config.corners === 'sharp' ? 0.25 * config.radiusScale : config.corners === 'pill' ? 1.35 * config.radiusScale : config.radiusScale;
    nextVars['--lg-radius-scale'] = String(effectiveRadiusScale);
    nextVars['--lg-space-scale'] = String(config.spaceScale);
    nextVars['--lg-font-scale'] = String(config.fontScale);
    nextVars['--lg-border-scale'] = String(config.borderWidthScale);
    nextVars['--lg-shadow-scale'] = String(config.shadowIntensity);
    nextVars['--lg-font-family'] = fontFamilyForDesign(config.fontDesign);
    nextVars['--lg-effective-card-radius'] = config.customCardRadius !== null ? `${config.customCardRadius}px` : null;

    const applyDiff = () => {
      const root = document.documentElement;
      const cache = appliedDomRef.current;
      for (const [attr, val] of Object.entries(nextAttrs)) {
        if (cache.attrs[attr] !== val) {
          root.setAttribute(attr, val);
          cache.attrs[attr] = val;
        }
      }
      for (const [prop, val] of Object.entries(nextVars)) {
        if (cache.vars[prop] !== val) {
          if (val === null) root.style.removeProperty(prop);
          else root.style.setProperty(prop, val);
          cache.vars[prop] = val;
        }
      }
      cache.mounted = true;
    };

    if (!appliedDomRef.current.mounted || typeof window === 'undefined' || typeof window.requestAnimationFrame !== 'function') {
      applyDiff();
      return;
    }

    if (domSyncRafRef.current !== null) {
      window.cancelAnimationFrame(domSyncRafRef.current);
    }
    domSyncRafRef.current = window.requestAnimationFrame(() => {
      domSyncRafRef.current = null;
      applyDiff();
    });
    return () => {
      if (domSyncRafRef.current !== null) {
        window.cancelAnimationFrame(domSyncRafRef.current);
        domSyncRafRef.current = null;
      }
    };
  }, [preferences, isDark, usesDynamicGlass, reduceTransparency, reduceMotion, colors, config]);

  const updatePreferences = useCallback((patch: Partial<LGAppearancePreferences>) => {
    setPreferences((prev) => sanitizePreferences({ ...prev, ...patch }));
  }, []);

  const setScopedOverride = useCallback(
    (paletteID: string, mode: 'light' | 'dark', role: keyof LGColorMap, hex: string | null) => {
      setPreferences((prev) => {
        const pal = { ...(prev.overrides[paletteID] ?? {}) };
        const modeOverrides = { ...(pal[mode] ?? {}) };
        if (hex === null) {
          delete modeOverrides[role];
        } else if (parseHex(hex)) {
          modeOverrides[role] = hex;
        }
        pal[mode] = modeOverrides;
        return { ...prev, overrides: { ...prev.overrides, [paletteID]: pal } };
      });
    },
    []
  );

  const clearScopedOverrides = useCallback((paletteID: string, mode: 'light' | 'dark') => {
    setPreferences((prev) => {
      const existing = prev.overrides[paletteID];
      if (!existing || !existing[mode] || Object.keys(existing[mode]!).length === 0) return prev;
      const nextPal = { ...existing };
      delete nextPal[mode];
      const nextOverrides = { ...prev.overrides };
      if (!nextPal.light && !nextPal.dark) {
        delete nextOverrides[paletteID];
      } else {
        nextOverrides[paletteID] = nextPal;
      }
      return { ...prev, overrides: nextOverrides };
    });
  }, []);

  const resetPreferences = useCallback(() => {
    setPreferences(LG_DEFAULT_PREFERENCES);
    setConfig(LG_DEFAULT_CONFIG);
    setChartStyle('liquidGlass');
  }, []);

  const updateConfig = useCallback((patch: Partial<LGComponentConfig>) => {
    setConfig((prev) => ({ ...prev, ...patch }));
  }, []);

  const value = useMemo<LGThemeContextValue>(
    () => ({
      preferences,
      setPreferences,
      updatePreferences,
      setScopedOverride,
      clearScopedOverrides,
      resetPreferences,
      isDark,
      reduceMotion,
      reduceTransparency,
      increaseContrast,
      usesDynamicGlass,
      colors,
      config,
      setConfig,
      updateConfig,
      chartStyle,
      effectiveChartStyle,
      setChartStyle,
    }),
    [
      preferences,
      updatePreferences,
      setScopedOverride,
      clearScopedOverrides,
      resetPreferences,
      isDark,
      reduceMotion,
      reduceTransparency,
      increaseContrast,
      usesDynamicGlass,
      colors,
      config,
      updateConfig,
      chartStyle,
      effectiveChartStyle,
    ]
  );

  return <ThemeContext.Provider value={value}>{children}</ThemeContext.Provider>;
}

export function useLGTheme(): LGThemeContextValue {
  const ctx = useContext(ThemeContext);
  if (!ctx) throw new Error('useLGTheme must be used inside <LGThemeProvider>.');
  return ctx;
}

export function useLGOverrides(): LGComponentOverrides {
  return useContext(OverridesContext);
}

export function useLGChartStyle(): { chartStyle: LGChartStyle; effectiveChartStyle: LGChartStyle } {
  const ctx = useLGTheme();
  const scoped = useContext(ChartStyleContext);
  const style = scoped ?? ctx.chartStyle;
  return {
    chartStyle: style,
    effectiveChartStyle: resolveChartStyle(style, ctx.usesDynamicGlass),
  };
}

export function LGOverridesProvider({
  overrides,
  children,
}: {
  overrides: LGComponentOverrides;
  children: React.ReactNode;
}) {
  const parent = useContext(OverridesContext);
  const merged = useMemo(() => mergeOverrides(parent, overrides), [parent, overrides]);
  const vars: React.CSSProperties = {};
  if (merged.tint) {
    (vars as Record<string, string>)['--lg-override-tint'] = merged.tint;
  }
  return (
    <OverridesContext.Provider value={merged}>
      <div style={{ display: 'contents', ...vars }}>{children}</div>
    </OverridesContext.Provider>
  );
}

export function LGChartStyleProvider({
  style,
  children,
}: {
  style: LGChartStyle;
  children: React.ReactNode;
}) {
  return <ChartStyleContext.Provider value={style}>{children}</ChartStyleContext.Provider>;
}
