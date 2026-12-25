import React, { useCallback, useMemo, useState } from 'react';
import { prominentFallbackForeground } from '../core/color.ts';
import { LGIcon } from '../core/icons.tsx';
import {
  findPalette,
  LG_CORE_ROLE_KEYS,
  LG_PALETTE_GROUPS,
  LG_ROLE_GROUPS,
  LG_ROLE_METADATA,
  type LGPaletteDefinition,
  type LGThemeRole,
} from '../core/palettes.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGCard, LGSubtleFill } from '../surfaces/Surfaces.tsx';
import { LGTooltip } from '../tooltips/Tooltip.tsx';
import { LGButton } from '../controls/Buttons.tsx';
import { LGSegmentedControl, LGSwitch } from '../controls/Toggles.tsx';
import { LGGlassSlider } from '../controls/SlidersAndPickers.tsx';
import { LGSectionHeader } from '../data/Display.tsx';

const ROLE_META_MAP: Record<LGThemeRole, { key: LGThemeRole; label: string; scope: string }> = Object.fromEntries(
  LG_ROLE_METADATA.map((item) => [item.key, item])
) as Record<LGThemeRole, { key: LGThemeRole; label: string; scope: string }>;

const CORE_ROLE_DISPLAY_LABELS: Partial<Record<LGThemeRole, string>> = {
  accent: '主强调',
  pigmentPrimary: '主光晕',
  pigmentSecondary: '次光晕',
  windowBase: '画布底色',
  cardTint: '卡片基底',
  highlight: '高光点缀',
};

export function LGSettingsSectionCard({ children, style }: { children: React.ReactNode; style?: React.CSSProperties }) {
  const { usesDynamicGlass } = useLGTheme();
  return usesDynamicGlass ? (
    <LGCard padding={16} style={style}>{children}</LGCard>
  ) : (
    <div
      style={{
        padding: 16,
        borderRadius: 16,
        background: 'rgba(var(--lg-window-base-rgb), 0.90)',
        border: '0.6px solid color-mix(in srgb, var(--lg-border) 55%, transparent)',
        ...style,
      }}
    >
      {children}
    </div>
  );
}

export function LGSettingsFormRow({
  label,
  description,
  control,
}: {
  label: string;
  description?: string;
  control: React.ReactNode;
}) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 16, padding: '6px 0', flexWrap: 'wrap' }}>
      <div style={{ flex: '1 1 200px', minWidth: 160 }}>
        <div style={{ fontSize: 13, fontWeight: 550 }}>{label}</div>
        {description && <div className="lg-text-caption lg-muted" style={{ marginTop: 1 }}>{description}</div>}
      </div>
      <div style={{ flexShrink: 0, display: 'flex', alignItems: 'center', gap: 8 }}>{control}</div>
    </div>
  );
}

export function LGSettingsToggleRow({
  label,
  description,
  checked,
  onChange,
}: {
  label: string;
  description?: string;
  checked: boolean;
  onChange: (next: boolean) => void;
}) {
  return <LGSettingsFormRow label={label} description={description} control={<LGSwitch checked={checked} onChange={onChange} label={label} />} />;
}

export function LGSettingsCollapsibleSection({
  title,
  subtitle,
  badge,
  defaultOpen = false,
  children,
}: {
  title: string;
  subtitle?: string;
  badge?: React.ReactNode;
  defaultOpen?: boolean;
  children: React.ReactNode;
}) {
  const [open, setOpen] = useState(defaultOpen);
  return (
    <LGSubtleFill radius={12} padding={0} style={{ overflow: 'hidden' }}>
      <button
        type="button"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="lg-disclosure-btn lg-focusable"
      >
        <div style={{ minWidth: 0, flex: 1 }}>
          <div className="lg-row" style={{ gap: 8, flexWrap: 'wrap' }}>
            <span style={{ fontSize: 13, fontWeight: 600 }}>{title}</span>
            {badge}
          </div>
          {subtitle && <div className="lg-text-caption lg-muted" style={{ marginTop: 1 }}>{subtitle}</div>}
        </div>
        <span className="lg-chevron-rot" data-open={open ? 'true' : 'false'}>
          <LGIcon name="chevronRight" size={14} />
        </span>
      </button>
      <div className="lg-collapsible-body" data-open={open ? 'true' : 'false'} aria-hidden={!open}>
        <div className="lg-collapsible-inner">
          <div style={{ padding: '4px 14px 14px' }}>{children}</div>
        </div>
      </div>
    </LGSubtleFill>
  );
}

export function LGSettingsStatusLine({ text, tone = 'info' }: { text: string; tone?: 'info' | 'success' | 'warning' }) {
  const { colors } = useLGTheme();
  const c = tone === 'success' ? colors.success : tone === 'warning' ? colors.warning : colors.info;
  return (
    <div className="lg-row" style={{ gap: 6, fontSize: 12, color: c }}>
      <LGIcon name={tone === 'success' ? 'success' : tone === 'warning' ? 'warning' : 'info'} size={13} />
      <span>{text}</span>
    </div>
  );
}

const LGPaletteCard = React.memo(function LGPaletteCard({
  palette,
  selected,
  isDark,
  usesDynamicGlass,
  onSelect,
}: {
  palette: LGPaletteDefinition;
  selected: boolean;
  isDark: boolean;
  usesDynamicGlass: boolean;
  onSelect: (id: string) => void;
}) {
  const map = isDark ? palette.dark : palette.light;
  return (
    <button
      type="button"
      onClick={() => onSelect(palette.id)}
      className="lg-palette-card lg-focusable"
      aria-pressed={selected}
      style={{
        border: selected
          ? (usesDynamicGlass
              ? `1px solid color-mix(in srgb, ${map.accent} 52%, rgba(255,255,255,0.55))`
              : `1.5px solid ${map.accent}`)
          : (usesDynamicGlass
              ? `0.65px solid ${isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.64)'}`
              : '0.65px solid color-mix(in srgb, var(--lg-border) 72%, transparent)'),
        background: `linear-gradient(135deg, color-mix(in srgb, ${map.windowBase} 82%, transparent), color-mix(in srgb, ${map.cardTint} 82%, transparent))`,
        boxShadow: selected
          ? `0 0 0 2px color-mix(in srgb, ${map.accent} 18%, transparent), 0 6px 18px color-mix(in srgb, ${map.accent} 22%, transparent)`
          : '0 2px 6px rgba(0,0,0,0.06)',
        ...({ '--lg-card-accent': map.accent } as React.CSSProperties),
      }}
    >
      <div
        style={{
          height: 44,
          borderRadius: 9,
          marginBottom: 8,
          background: `radial-gradient(circle at 18% 25%, ${map.pigmentPrimary}, transparent 68%), radial-gradient(circle at 86% 72%, ${map.pigmentSecondary}, transparent 66%), ${map.windowBase}`,
          position: 'relative',
          overflow: 'hidden',
        }}
      >
        {selected && (
          <span
            style={{
              position: 'absolute',
              right: 6,
              top: 6,
              width: 18,
              height: 18,
              borderRadius: '50%',
              background: map.accent,
              color: '#FFF',
              display: 'inline-flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <LGIcon name="check" size={11} strokeWidth={2.8} />
          </span>
        )}
      </div>
      <div style={{ fontSize: 12.5, fontWeight: 650, color: isDark ? '#F3F1EB' : '#243041' }}>{palette.name}</div>
      <div style={{ fontSize: 10.5, color: isDark ? 'rgba(243,241,235,0.68)' : 'rgba(36,48,65,0.62)', marginBottom: 8 }}>
        {palette.subtitle}
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
        {LG_CORE_ROLE_KEYS.map((roleKey) => {
          const meta = ROLE_META_MAP[roleKey];
          const label = CORE_ROLE_DISPLAY_LABELS[roleKey] ?? meta.label;
          return (
            <LGTooltip key={roleKey} text={`${label}（${map[roleKey]}）：${meta.scope}`} edge="top">
              <span
                style={{
                  width: 11,
                  height: 11,
                  borderRadius: '50%',
                  background: map[roleKey],
                  border: isDark ? '0.8px solid rgba(255,255,255,0.34)' : '0.8px solid rgba(0,0,0,0.14)',
                  boxShadow: 'inset 0 0.5px 0 rgba(255,255,255,0.45)',
                  display: 'inline-block',
                  flexShrink: 0,
                }}
              />
            </LGTooltip>
          );
        })}
      </div>
    </button>
  );
});

export function LGAppearanceSettingsPanel() {
  const {
    preferences,
    updatePreferences,
    setScopedOverride,
    clearScopedOverrides,
    isDark,
    usesDynamicGlass,
    colors,
    reduceTransparency,
  } = useLGTheme();
  const [showAllRoles, setShowAllRoles] = useState(false);
  const modeKey: 'light' | 'dark' = isDark ? 'dark' : 'light';
  const activePalette = findPalette(preferences.paletteID);
  const modeOverrides = preferences.overrides[activePalette.id]?.[modeKey] ?? {};
  const overrideCount = Object.keys(modeOverrides).length;

  const handleSelectPalette = useCallback(
    (id: string) => updatePreferences({ paletteID: id }),
    [updatePreferences]
  );

  const groupedPalettes = useMemo(
    () =>
      LG_PALETTE_GROUPS.map((group) => ({
        ...group,
        palettes: group.ids.map((id) => findPalette(id)),
      })),
    []
  );

  const renderRoleSwatch = (roleKey: LGThemeRole, useCoreLabel = false) => {
    const meta = ROLE_META_MAP[roleKey];
    const displayLabel = useCoreLabel ? (CORE_ROLE_DISPLAY_LABELS[roleKey] ?? meta.label) : meta.label;
    const overrideHex = modeOverrides[roleKey];
    const current = overrideHex ?? colors[roleKey];
    return (
      <div
        key={roleKey}
        className="lg-row lg-interactive-row"
        style={{
          gap: 8,
          justifyContent: 'space-between',
          padding: '6px 8px',
          borderRadius: 9,
          background: overrideHex
            ? 'color-mix(in srgb, var(--lg-accent) 10%, rgba(var(--lg-window-base-rgb), 0.36))'
            : 'rgba(var(--lg-window-base-rgb), 0.32)',
          border: overrideHex
            ? '0.65px solid color-mix(in srgb, var(--lg-accent) 34%, transparent)'
            : '0.65px solid color-mix(in srgb, var(--lg-border) 42%, transparent)',
        }}
      >
        <LGTooltip text={meta.scope} edge="top">
          <div style={{ minWidth: 0 }}>
            <div style={{ fontSize: 12, fontWeight: 550 }}>{displayLabel}</div>
            <div className="lg-text-code lg-subtle" style={{ fontSize: 10.5 }}>{current}</div>
          </div>
        </LGTooltip>
        <div className="lg-row" style={{ gap: 4 }}>
          <input
            type="color"
            aria-label={`选择 ${displayLabel} 颜色`}
            value={current}
            onChange={(e) => setScopedOverride(activePalette.id, modeKey, roleKey, e.target.value.toUpperCase())}
            className="lg-focusable"
            style={{ width: 24, height: 24, padding: 0, border: 'none', borderRadius: 6, cursor: 'pointer', background: 'transparent' }}
          />
          {overrideHex && (
            <button
              type="button"
              onClick={() => setScopedOverride(activePalette.id, modeKey, roleKey, null)}
              className="lg-icon-btn lg-focusable"
              style={{ width: 20, height: 20, borderRadius: 999, fontSize: 11 }}
              aria-label={`还原 ${displayLabel}`}
              title="还原"
            >
              ↺
            </button>
          )}
        </div>
      </div>
    );
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      {/* Mode & Dynamic Glass */}
      <LGSettingsSectionCard>
        <LGSettingsFormRow
          label="外观模式"
          description="跟随系统或手动锁定浅色/深色外观"
          control={
            <LGSegmentedControl
              value={preferences.mode}
              onChange={(mode) => updatePreferences({ mode })}
              options={[
                { value: 'system', label: '跟随系统', icon: 'monitor' },
                { value: 'light', label: '浅色', icon: 'sun' },
                { value: 'dark', label: '深色', icon: 'moon' },
              ]}
            />
          }
        />
        <div className="lg-soft-divider" style={{ margin: '8px 0' }} />
        <LGSettingsFormRow
          label="液态玻璃效果"
          description={
            usesDynamicGlass
              ? '已开启 · 使用 backdrop-filter 折射高光与流动光晕'
              : '已关闭 · 经典实底高对比回退（兼容低版本系统）'
          }
          control={
            <div className="lg-row" style={{ gap: 8 }}>
              <span className="lg-text-caption lg-muted">
                {usesDynamicGlass ? '已开启 · 实时折射' : '已关闭 · 经典回退'}
              </span>
              <LGSwitch
                checked={preferences.dynamicGlass}
                onChange={(v) => updatePreferences({ dynamicGlass: v })}
                label="液态玻璃效果"
              />
            </div>
          }
        />
      </LGSettingsSectionCard>

      {/* 14 Palette Groups */}
      <LGSettingsSectionCard>
        <LGSectionHeader title="组合色系（内置 14 套）" subtitle="悬停底部 6 个核心色点可查看对应的模块作用范围" icon="paintpalette" />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          {groupedPalettes.map((group) => (
            <div key={group.title}>
              <div className="lg-row" style={{ gap: 8, marginBottom: 8 }}>
                <span style={{ fontSize: 12.5, fontWeight: 650 }}>{group.title}</span>
                <span className="lg-text-caption lg-subtle">{group.subtitle}</span>
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(215px, 1fr))', gap: 10 }}>
                {group.palettes.map((pal) => (
                  <LGPaletteCard
                    key={pal.id}
                    palette={pal}
                    selected={preferences.paletteID === pal.id}
                    isDark={isDark}
                    usesDynamicGlass={usesDynamicGlass}
                    onSelect={handleSelectPalette}
                  />
                ))}
              </div>
            </div>
          ))}
        </div>
      </LGSettingsSectionCard>

      {/* Sliders & Motion */}
      <LGSettingsSectionCard>
        <LGSectionHeader title="背景质感与透明度" icon="drop" />
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '10px 24px' }}>
          <LGSettingsFormRow
            label="色晕浓度"
            control={<div style={{ width: 160 }}><LGGlassSlider value={preferences.backgroundIntensity} min={0} max={1} step={0.02} onChange={(v) => updatePreferences({ backgroundIntensity: v })} formatValue={(v) => `${Math.round(v * 100)}%`} /></div>}
          />
          <LGSettingsFormRow
            label="背景透明度"
            control={<div style={{ width: 160 }}><LGGlassSlider value={preferences.backgroundTransparency} min={0} max={1} step={0.02} onChange={(v) => updatePreferences({ backgroundTransparency: v })} formatValue={(v) => `${Math.round(v * 100)}%`} /></div>}
          />
          <LGSettingsFormRow
            label="卡片通透度"
            control={<div style={{ width: 160 }}><LGGlassSlider value={preferences.cardTransparency} min={0} max={1} step={0.02} onChange={(v) => updatePreferences({ cardTransparency: v })} formatValue={(v) => `${Math.round(v * 100)}%`} /></div>}
          />
          <LGSettingsFormRow
            label="色彩柔和度"
            control={<div style={{ width: 160 }}><LGGlassSlider value={preferences.colorSoftness} min={0} max={1} step={0.02} onChange={(v) => updatePreferences({ colorSoftness: v })} formatValue={(v) => `${Math.round(v * 100)}%`} /></div>}
          />
          <LGSettingsFormRow
            label="光晕亮度"
            control={<div style={{ width: 160 }}><LGGlassSlider value={preferences.backgroundGlow} min={0.2} max={1} step={0.02} onChange={(v) => updatePreferences({ backgroundGlow: v })} formatValue={(v) => `${Math.round(v * 100)}%`} /></div>}
          />
          <LGSettingsToggleRow
            label="流动背景动效"
            description="滚动时自动暂停以保持 60fps"
            checked={preferences.backgroundMotion}
            onChange={(v) => updatePreferences({ backgroundMotion: v })}
          />
        </div>
      </LGSettingsSectionCard>

      {/* Advanced Scoped Color Overrides */}
      <LGSettingsSectionCard>
        <LGSettingsCollapsibleSection
          title={`高级调色（仅作用于「${activePalette.name} · ${isDark ? '深色' : '浅色'}」）`}
          subtitle="默认展示 6 个核心角色，可按需展开全部 19 个细分角色，并仅对覆盖项自动校验 WCAG 对比度"
          badge={
            overrideCount > 0 ? (
              <span
                className="lg-chip lg-tabular"
                style={{
                  padding: '1px 8px',
                  fontSize: 11,
                  color: colors.accent,
                  background: `color-mix(in srgb, ${colors.accent} 16%, transparent)`,
                  border: `0.6px solid color-mix(in srgb, ${colors.accent} 34%, transparent)`,
                }}
              >
                已自定义 {overrideCount} 项
              </span>
            ) : undefined
          }
        >
          <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            <div className="lg-row-wrap" style={{ justifyContent: 'space-between', gap: 8 }}>
              <LGButton
                size="small"
                kind="bordered"
                trailingIcon={showAllRoles ? 'chevronUp' : 'chevronDown'}
                onClick={() => setShowAllRoles((s) => !s)}
              >
                {showAllRoles ? '收起细分角色（仅看 6 项核心）' : '展开全部细分角色（19 项）'}
              </LGButton>
              <LGButton
                size="small"
                kind="plain"
                leadingIcon="refresh"
                disabled={overrideCount === 0}
                onClick={() => clearScopedOverrides(activePalette.id, modeKey)}
              >
                恢复当前色系默认
              </LGButton>
            </div>

            {!showAllRoles ? (
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(190px, 1fr))', gap: 10 }}>
                {LG_CORE_ROLE_KEYS.map((roleKey) => renderRoleSwatch(roleKey, true))}
              </div>
            ) : (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                {LG_ROLE_GROUPS.map((group) => (
                  <div key={group.title}>
                    <div className="lg-text-caption lg-muted" style={{ fontWeight: 650, marginBottom: 6 }}>
                      {group.title}
                    </div>
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(190px, 1fr))', gap: 10 }}>
                      {group.keys.map((roleKey) => renderRoleSwatch(roleKey, false))}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </LGSettingsCollapsibleSection>
      </LGSettingsSectionCard>

      {/* Live Preview */}
      <LGSettingsSectionCard>
        <LGSectionHeader title="效果预览" icon="window" />
        <div className="lg-row-wrap" style={{ justifyContent: 'space-between', gap: 12 }}>
          <div className="lg-row-wrap" style={{ gap: 10 }}>
            <span className="lg-chip" style={{ background: 'color-mix(in srgb, var(--lg-selection-fill) 85%, transparent)', border: '0.8px solid var(--lg-selection-stroke)' }}>
              <LGIcon name="success" size={13} style={{ color: colors.accent }} /> 选中项目
            </span>
            <LGButton
              kind="prominent"
              style={{
                color: !usesDynamicGlass
                  ? prominentFallbackForeground(colors.accent, colors.windowBase, reduceTransparency)
                  : undefined,
              }}
            >
              主要操作
            </LGButton>
          </div>
          <div className="lg-row-wrap" style={{ gap: 12, fontSize: 12 }}>
            <span className="lg-row" style={{ gap: 4, color: colors.info }}><LGIcon name="info" size={13} />信息</span>
            <span className="lg-row" style={{ gap: 4, color: colors.success }}><LGIcon name="success" size={13} />成功</span>
            <span className="lg-row" style={{ gap: 4, color: colors.warning }}><LGIcon name="warning" size={13} />警告</span>
            <span className="lg-row" style={{ gap: 4, color: colors.danger }}><LGIcon name="error" size={13} />错误</span>
          </div>
        </div>
      </LGSettingsSectionCard>
    </div>
  );
}
