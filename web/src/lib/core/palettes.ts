import rawTokens from '../../styles/generated/tokens.json' with { type: 'json' };
import {
  adjustedForContrast,
  adjustedForDarkContrast,
  clamp01,
  mixLinear,
  parseHex,
  toHex,
  type LGColorRGBA,
} from './color.ts';

export type LGThemeRole =
  | 'windowBase'
  | 'pigmentPrimary'
  | 'pigmentSecondary'
  | 'pigmentCompanion'
  | 'cardTint'
  | 'accent'
  | 'accentSecondary'
  | 'highlight'
  | 'chartTertiary'
  | 'chartQuaternary'
  | 'selectionFill'
  | 'selectionStroke'
  | 'icon'
  | 'border'
  | 'focusRing'
  | 'info'
  | 'success'
  | 'warning'
  | 'danger';

export type LGColorMap = Record<LGThemeRole, string>;

export interface LGPaletteDefinition {
  readonly id: string;
  readonly name: string;
  readonly subtitle: string;
  readonly light: LGColorMap;
  readonly dark: LGColorMap;
}

export interface LGTokenExport {
  readonly schemaVersion: number;
  readonly defaultPalette: string;
  readonly space: Record<string, number>;
  readonly radius: Record<string, number>;
  readonly motionSeconds: Record<string, number>;
  readonly palettes: readonly LGPaletteDefinition[];
}

export const LG_TOKENS: LGTokenExport = rawTokens as unknown as LGTokenExport;
export const LG_PALETTES: readonly LGPaletteDefinition[] = LG_TOKENS.palettes;
export const LG_DEFAULT_PALETTE_ID = LG_TOKENS.defaultPalette;

export const LG_PALETTE_GROUPS = [
  {
    title: '典雅矿彩',
    subtitle: '低饱和东方纸墨与矿石基调',
    ids: ['bixiu', 'zhexia', 'yunshan', 'qinglan', 'qiuya', 'jiangxue', 'yanluo', 'songfeng'],
  },
  {
    title: '现代撞色',
    subtitle: '高辨识度互补撞色，适合看板与创意界面',
    ids: ['canglan', 'feicui', 'muxiao', 'moyu', 'liuli', 'shanhu'],
  },
  {
    title: '淡雅浅色',
    subtitle: '极简留白与低饱和柔雾基调，长时间阅读更清爽',
    ids: ['suwu', 'ruanmi'],
  },
] as const;

export const LG_CORE_ROLE_KEYS: readonly LGThemeRole[] = [
  'accent',
  'pigmentPrimary',
  'pigmentSecondary',
  'windowBase',
  'cardTint',
  'highlight',
] as const;

export const LG_ROLE_GROUPS: ReadonlyArray<{
  readonly title: string;
  readonly keys: readonly LGThemeRole[];
}> = [
  {
    title: '画布与光晕',
    keys: ['windowBase', 'cardTint', 'pigmentPrimary', 'pigmentSecondary', 'pigmentCompanion'],
  },
  {
    title: '交互与描边',
    keys: ['accent', 'accentSecondary', 'highlight', 'selectionFill', 'selectionStroke', 'icon', 'border', 'focusRing'],
  },
  {
    title: '图表与状态',
    keys: ['chartTertiary', 'chartQuaternary', 'info', 'success', 'warning', 'danger'],
  },
] as const;

export const LG_ROLE_METADATA: ReadonlyArray<{ key: LGThemeRole; label: string; scope: string }> = [
  { key: 'pigmentPrimary', label: '主色素', scope: '背景主光晕与品牌基底' },
  { key: 'pigmentSecondary', label: '次色素', scope: '背景辅助流动光斑与渐变尾端' },
  { key: 'pigmentCompanion', label: '伴生色', scope: '画布底部第三光晕' },
  { key: 'windowBase', label: '画布底色', scope: '窗口背景与经典回退底面' },
  { key: 'cardTint', label: '卡片基底', scope: '光学玻璃卡片与面板底色' },
  { key: 'accent', label: '主强调', scope: '主按钮、开关开启态、滑块、选中态' },
  { key: 'accentSecondary', label: '次强调', scope: '渐变副色、第二图表系列' },
  { key: 'highlight', label: '高光点缀', scope: '评分星标、强调徽章与重点标注' },
  { key: 'chartTertiary', label: '图表第三色', scope: '多系列图表第 3 条序列' },
  { key: 'chartQuaternary', label: '图表第四色', scope: '多系列图表第 4 条序列' },
  { key: 'selectionFill', label: '选中底色', scope: '菜单/表格/导航悬停与选中填充' },
  { key: 'selectionStroke', label: '选中描边', scope: '选中态边框与分隔描边' },
  { key: 'icon', label: '图标色', scope: '导航图标与次级强调图形' },
  { key: 'border', label: '分割描边', scope: '卡片细边、输入框与表格线' },
  { key: 'focusRing', label: '焦点环', scope: '键盘导航与输入框聚焦外框' },
  { key: 'info', label: '信息', scope: '信息通知、状态徽章与提示' },
  { key: 'success', label: '成功', scope: '完成态、确认按钮与正向趋势' },
  { key: 'warning', label: '警告', scope: '警告横幅、待处理提示' },
  { key: 'danger', label: '危险', scope: '破坏性操作、错误校验与告警' },
];

export function findPalette(id: string): LGPaletteDefinition {
  return LG_PALETTES.find((p) => p.id === id) ?? LG_PALETTES.find((p) => p.id === LG_DEFAULT_PALETTE_ID) ?? LG_PALETTES[0];
}

export interface LGAppearanceOverrides {
  [paletteID: string]: {
    light?: Partial<LGColorMap>;
    dark?: Partial<LGColorMap>;
  };
}

export function resolvePaletteColors(
  paletteID: string,
  isDark: boolean,
  colorSoftness: number,
  increaseContrast: boolean,
  overrides: LGAppearanceOverrides = {}
): LGColorMap {
  const palette = findPalette(paletteID);
  const modeKey = isDark ? 'dark' : 'light';
  const baseMap: LGColorMap = { ...(isDark ? palette.dark : palette.light) };
  const scopedOverrides = overrides[palette.id]?.[modeKey] ?? {};

  const merged: LGColorMap = { ...baseMap };
  const overriddenRoles = new Set<LGThemeRole>();
  for (const [k, v] of Object.entries(scopedOverrides)) {
    if (typeof v === 'string' && parseHex(v)) {
      const role = k as LGThemeRole;
      merged[role] = toHex(parseHex(v)!);
      overriddenRoles.add(role);
    }
  }

  const baseColor = parseHex(merged.windowBase) ?? { r: isDark ? 0.08 : 0.96, g: isDark ? 0.1 : 0.97, b: isDark ? 0.14 : 0.98, a: 1 };
  const softAmount = (clamp01(colorSoftness) - 0.5) * 2;
  const soften = (hex: string): string => {
    if (Math.abs(softAmount) < 0.001) return hex;
    const c = parseHex(hex);
    if (!c) return hex;
    const target: LGColorRGBA = softAmount >= 0
      ? (isDark ? baseColor : { r: 1, g: 1, b: 1, a: 1 })
      : { r: 0, g: 0, b: 0, a: 1 };
    return toHex(mixLinear(c, target, Math.abs(softAmount) * (softAmount >= 0 ? 0.45 : 0.35)));
  };

  merged.pigmentPrimary = soften(merged.pigmentPrimary);
  merged.pigmentSecondary = soften(merged.pigmentSecondary);
  merged.pigmentCompanion = soften(merged.pigmentCompanion);

  if (increaseContrast || overriddenRoles.size > 0) {
    const adjust = (hex: string, min: number) => {
      const c = parseHex(hex);
      if (!c) return hex;
      return toHex(isDark ? adjustedForDarkContrast(c, baseColor, min) : adjustedForContrast(c, baseColor, min));
    };
    const shouldAdjust = (role: LGThemeRole) => increaseContrast || overriddenRoles.has(role);
    if (shouldAdjust('accent')) merged.accent = adjust(merged.accent, isDark ? 5.2 : 4.5);
    if (shouldAdjust('accentSecondary')) merged.accentSecondary = adjust(merged.accentSecondary, isDark ? 5.2 : 4.5);
    if (shouldAdjust('focusRing')) merged.focusRing = adjust(merged.focusRing, isDark ? 5.2 : 4.5);
    if (shouldAdjust('info')) merged.info = adjust(merged.info, increaseContrast ? 4.5 : (isDark ? 4.5 : 3.0));
    if (shouldAdjust('success')) merged.success = adjust(merged.success, increaseContrast ? 4.5 : (isDark ? 4.5 : 3.0));
    if (shouldAdjust('warning')) merged.warning = adjust(merged.warning, increaseContrast ? 4.5 : (isDark ? 4.5 : 3.0));
    if (shouldAdjust('danger')) merged.danger = adjust(merged.danger, increaseContrast ? 4.5 : (isDark ? 4.5 : 3.0));
    if (shouldAdjust('selectionStroke')) merged.selectionStroke = adjust(merged.selectionStroke, increaseContrast ? 4.5 : (isDark ? 4.2 : 3.0));
  }

  return merged;
}

export function chartSeriesColors(theme: LGColorMap): string[] {
  return [
    theme.accent,
    theme.accentSecondary,
    theme.chartTertiary,
    theme.chartQuaternary,
    theme.highlight,
    theme.success,
    theme.info,
    theme.danger,
  ];
}
