/**
 * Design specification primitives mirroring `LGSpec.swift`, `LGComponentConfig.swift`, and `LGComponentOverrides.swift`.
 */

export const LGLayer = {
  background: 0,
  content: 10,
  sticky: 20,
  shell: 30,
  floating: 40,
  popover: 60,
  modal: 80,
  toast: 100,
  tooltip: 120,
} as const;

export const LGSurfaceLevel = {
  l0: 0,
  l1: 1,
  l2: 2,
  l3: 3,
} as const;
export type LGSurfaceLevel = (typeof LGSurfaceLevel)[keyof typeof LGSurfaceLevel];

export type LGControlSize = 'small' | 'regular' | 'large';
export type LGCornerPreset = 'sharp' | 'soft' | 'pill';
export type LGMotionPreset = 'spring' | 'smooth' | 'instant';
export type LGFontDesign = 'default' | 'rounded' | 'serif' | 'mono';
export type LGChartStyle = 'liquidGlass' | 'solid' | 'minimal';
export type LGAppearanceMode = 'system' | 'light' | 'dark';

export const LGControlMetrics: Record<LGControlSize, { height: number; fontSize: number; padX: number; iconSize: number }> = {
  small: { height: 26, fontSize: 12, padX: 10, iconSize: 13 },
  regular: { height: 32, fontSize: 13, padX: 13, iconSize: 15 },
  large: { height: 40, fontSize: 14, padX: 17, iconSize: 17 },
};

export const LGConcentric = {
  radius(outer: number, padding: number, minimum = 4): number {
    const safeOuter = Number.isFinite(outer) ? Math.max(0, outer) : 0;
    const safePad = Number.isFinite(padding) ? Math.max(0, padding) : 0;
    const safeMin = Number.isFinite(minimum) ? Math.max(0, minimum) : 0;
    return Math.max(safeMin, safeOuter - safePad);
  },
};

export const LGPhysics = {
  rubberband(overshoot: number, dimension: number, constant = 0.55): number {
    if (!Number.isFinite(overshoot) || !Number.isFinite(dimension) || dimension <= 0) return 0;
    const sign = overshoot < 0 ? -1 : 1;
    const abs = Math.abs(overshoot);
    return sign * (1 - 1 / ((abs * constant) / dimension + 1)) * dimension;
  },

  projectMomentum(velocity: number, decelerationRate = 0.998): number {
    if (!Number.isFinite(velocity) || !Number.isFinite(decelerationRate)) return 0;
    const rate = Math.min(0.9999, Math.max(0.001, decelerationRate));
    return (velocity / 1000) * rate / (1 - rate);
  },

  nearestSnap(value: number, targets: readonly number[]): number {
    if (targets.length === 0) return value;
    let best = targets[0];
    let bestDist = Math.abs(value - best);
    for (let i = 1; i < targets.length; i++) {
      const d = Math.abs(value - targets[i]);
      if (d < bestDist) {
        bestDist = d;
        best = targets[i];
      }
    }
    return best;
  },
};

export interface LGComponentConfig {
  corners: LGCornerPreset;
  radiusScale: number;
  spaceScale: number;
  fontScale: number;
  fontDesign: LGFontDesign;
  borderWidthScale: number;
  shadowIntensity: number;
  motion: LGMotionPreset;
  customCardRadius: number | null;
}

export const LG_DEFAULT_CONFIG: LGComponentConfig = {
  corners: 'soft',
  radiusScale: 1,
  spaceScale: 1,
  fontScale: 1,
  fontDesign: 'default',
  borderWidthScale: 1,
  shadowIntensity: 1,
  motion: 'spring',
  customCardRadius: null,
};

export function scaledRadius(base: number, config: LGComponentConfig): number {
  const safeBase = Number.isFinite(base) ? Math.max(0, base) : 0;
  const scale = Number.isFinite(config.radiusScale) ? Math.min(2, Math.max(0, config.radiusScale)) : 1;
  switch (config.corners) {
    case 'sharp':
      return Math.min(4, safeBase * 0.28) * scale;
    case 'pill':
      return Math.max(safeBase * 1.35, 16) * scale;
    case 'soft':
    default:
      return safeBase * scale;
  }
}

export function scaledSpace(base: number, config: LGComponentConfig): number {
  const scale = Number.isFinite(config.spaceScale) ? Math.min(1.6, Math.max(0.6, config.spaceScale)) : 1;
  return Math.round(base * scale * 10) / 10;
}

export function scaledFont(base: number, config: LGComponentConfig): number {
  const scale = Number.isFinite(config.fontScale) ? Math.min(1.4, Math.max(0.85, config.fontScale)) : 1;
  return Math.round(base * scale * 10) / 10;
}

export function scaledBorderWidth(base: number, config: LGComponentConfig): number {
  const scale = Number.isFinite(config.borderWidthScale) ? Math.min(2.5, Math.max(0.4, config.borderWidthScale)) : 1;
  return base * scale;
}

export function resolveChartStyle(style: LGChartStyle, usesDynamicGlass: boolean): LGChartStyle {
  if (style === 'liquidGlass' && !usesDynamicGlass) return 'solid';
  return style;
}

export interface LGComponentOverrides {
  tint?: string;
  cornerRadius?: number;
  controlHeight?: number;
  controlSize?: LGControlSize;
  animationScale?: number;
  glassElevation?: boolean;
  densityScale?: number;
}

export function mergeOverrides(
  parent: LGComponentOverrides,
  child: LGComponentOverrides
): LGComponentOverrides {
  return {
    tint: child.tint ?? parent.tint,
    cornerRadius: child.cornerRadius ?? parent.cornerRadius,
    controlHeight: child.controlHeight ?? parent.controlHeight,
    controlSize: child.controlSize ?? parent.controlSize,
    animationScale: child.animationScale ?? parent.animationScale,
    glassElevation: child.glassElevation ?? parent.glassElevation,
    densityScale: child.densityScale ?? parent.densityScale,
  };
}

export function resolveControlHeight(
  explicit: number | undefined,
  overrides: LGComponentOverrides,
  fallback: number
): number {
  const raw = explicit ?? overrides.controlHeight ?? fallback;
  return Number.isFinite(raw) ? Math.max(16, raw) : fallback;
}

export function resolveCornerRadius(
  explicit: number | undefined,
  overrides: LGComponentOverrides,
  base: number,
  config: LGComponentConfig
): number {
  if (explicit !== undefined && Number.isFinite(explicit)) return Math.max(0, explicit);
  if (overrides.cornerRadius !== undefined && Number.isFinite(overrides.cornerRadius)) return Math.max(0, overrides.cornerRadius);
  return scaledRadius(base, config);
}

export function fontFamilyForDesign(design: LGFontDesign): string {
  switch (design) {
    case 'rounded':
      return 'ui-rounded, "SF Pro Rounded", "PingFang SC", "Hiragino Sans GB", system-ui, sans-serif';
    case 'serif':
      return '"New York", "Songti SC", "STSong", Georgia, ui-serif, serif';
    case 'mono':
      return 'ui-monospace, "SF Mono", Menlo, Monaco, "Cascadia Code", monospace';
    case 'default':
    default:
      return '-apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", system-ui, sans-serif';
  }
}
