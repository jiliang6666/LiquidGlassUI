/**
 * Pure sRGB / linear-light / WCAG 2.x color math matching `LiquidGlassCore.LGColor`.
 */

export interface LGColorRGBA {
  readonly r: number; // 0..1
  readonly g: number; // 0..1
  readonly b: number; // 0..1
  readonly a: number; // 0..1
}

export function clamp01(value: number): number {
  if (!Number.isFinite(value)) return 0;
  return Math.min(1, Math.max(0, value));
}

export function decodeSRGB(c: number): number {
  const v = clamp01(c);
  return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

export function encodeSRGB(c: number): number {
  const v = clamp01(c);
  return v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055;
}

export function parseHex(raw: string): LGColorRGBA | null {
  const trimmed = raw.trim().replace(/^#/, '');
  if (!/^[0-9a-fA-F]+$/.test(trimmed)) return null;
  if (trimmed.length === 3 || trimmed.length === 4) {
    const r = parseInt(trimmed[0] + trimmed[0], 16) / 255;
    const g = parseInt(trimmed[1] + trimmed[1], 16) / 255;
    const b = parseInt(trimmed[2] + trimmed[2], 16) / 255;
    const a = trimmed.length === 4 ? parseInt(trimmed[3] + trimmed[3], 16) / 255 : 1;
    return { r, g, b, a };
  }
  if (trimmed.length === 6 || trimmed.length === 8) {
    const r = parseInt(trimmed.slice(0, 2), 16) / 255;
    const g = parseInt(trimmed.slice(2, 4), 16) / 255;
    const b = parseInt(trimmed.slice(4, 6), 16) / 255;
    const a = trimmed.length === 8 ? parseInt(trimmed.slice(6, 8), 16) / 255 : 1;
    return { r, g, b, a };
  }
  return null;
}

export function toHex(color: LGColorRGBA): string {
  const h = (v: number) => Math.round(clamp01(v) * 255).toString(16).toUpperCase().padStart(2, '0');
  return `#${h(color.r)}${h(color.g)}${h(color.b)}`;
}

export function toRGBTriplet(color: LGColorRGBA): string {
  return `${Math.round(clamp01(color.r) * 255)}, ${Math.round(clamp01(color.g) * 255)}, ${Math.round(clamp01(color.b) * 255)}`;
}

export function hexToRGBTriplet(hex: string): string {
  const parsed = parseHex(hex);
  return parsed ? toRGBTriplet(parsed) : '0, 0, 0';
}

export function mixLinear(a: LGColorRGBA, b: LGColorRGBA, amount: number): LGColorRGBA {
  const t = clamp01(amount);
  const ch = (x: number, y: number) => encodeSRGB(decodeSRGB(x) * (1 - t) + decodeSRGB(y) * t);
  return {
    r: ch(a.r, b.r),
    g: ch(a.g, b.g),
    b: ch(a.b, b.b),
    a: a.a + (b.a - a.a) * t,
  };
}

export function relativeLuminance(color: LGColorRGBA): number {
  return 0.2126 * decodeSRGB(color.r) + 0.7152 * decodeSRGB(color.g) + 0.0722 * decodeSRGB(color.b);
}

export function contrastRatio(a: LGColorRGBA, b: LGColorRGBA): number {
  const la = relativeLuminance(a);
  const lb = relativeLuminance(b);
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

export function adjustedForContrast(
  color: LGColorRGBA,
  background: LGColorRGBA,
  minimum: number,
  target?: LGColorRGBA
): LGColorRGBA {
  const resolvedTarget = target ?? (relativeLuminance(background) > 0.45
    ? { r: 0, g: 0, b: 0, a: 1 }
    : { r: 1, g: 1, b: 1, a: 1 });
  if (contrastRatio(color, background) >= minimum) return color;
  const lBg = relativeLuminance(background);
  const lSelf = relativeLuminance(color);
  const lTarget = relativeLuminance(resolvedTarget);
  if (Math.abs(lTarget - lSelf) < 1e-9) return color;

  const needLighter = lTarget > lBg;
  const neededLum = needLighter
    ? Math.min(1, minimum * (lBg + 0.05) - 0.05)
    : Math.max(0, (lBg + 0.05) / minimum - 0.05);
  const t = clamp01((neededLum - lSelf) / (lTarget - lSelf));
  return mixLinear(color, resolvedTarget, t);
}

/**
 * Hue-preserving linear sRGB brightness lift for dark-mode accents and status colors.
 */
export function adjustedForDarkContrast(
  color: LGColorRGBA,
  background: LGColorRGBA,
  minimum: number
): LGColorRGBA {
  if (contrastRatio(color, background) >= minimum) return color;
  const rLin = decodeSRGB(color.r);
  const gLin = decodeSRGB(color.g);
  const bLin = decodeSRGB(color.b);
  const peak = Math.max(rLin, gLin, bLin);
  const white: LGColorRGBA = { r: 1, g: 1, b: 1, a: 1 };
  if (peak <= 1e-6) {
    return adjustedForContrast(color, background, minimum, white);
  }
  const lBg = relativeLuminance(background);
  const lSelf = relativeLuminance(color);
  const neededLum = Math.min(1, minimum * (lBg + 0.05) - 0.05);
  const peakColor: LGColorRGBA = {
    r: encodeSRGB(rLin / peak),
    g: encodeSRGB(gLin / peak),
    b: encodeSRGB(bLin / peak),
    a: color.a,
  };
  if (relativeLuminance(peakColor) >= neededLum) {
    const scale = neededLum / Math.max(lSelf, 1e-9);
    return {
      r: encodeSRGB(rLin * scale),
      g: encodeSRGB(gLin * scale),
      b: encodeSRGB(bLin * scale),
      a: color.a,
    };
  }
  return adjustedForContrast(peakColor, background, minimum, white);
}

/**
 * Picks white or deep ink (`#0D0F17`) for `.prominent` fallback buttons matching Swift `LGButtonGlassSurface`.
 */
export function prominentFallbackForeground(
  accentHex: string,
  windowBaseHex: string,
  reduceTransparency: boolean
): string {
  const accent = parseHex(accentHex) ?? { r: 0.18, g: 0.33, b: 0.52, a: 1 };
  const base = parseHex(windowBaseHex) ?? { r: 0.96, g: 0.97, b: 0.98, a: 1 };
  const backdrop = mixLinear(accent, base, reduceTransparency ? 0 : 0.06);
  const white: LGColorRGBA = { r: 1, g: 1, b: 1, a: 1 };
  const darkInk: LGColorRGBA = { r: 0.05, g: 0.06, b: 0.09, a: 1 };
  return contrastRatio(white, backdrop) >= contrastRatio(darkInk, backdrop)
    ? '#FFFFFF'
    : toHex(darkInk);
}

export function glassBaseAlpha(backgroundTransparency: number, isDark: boolean): number {
  const clamped = Number.isFinite(backgroundTransparency)
    ? clamp01(backgroundTransparency)
    : 0.5;
  return isDark ? 0.9 - 0.3 * clamped : 0.46 - 0.4 * clamped;
}
