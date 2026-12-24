import React, { useState } from 'react';
import { prominentFallbackForeground } from '../core/color.ts';
import { LGIcon } from '../core/icons.tsx';
import {
  findPalette,
  LG_PALETTE_GROUPS,
  LG_ROLE_METADATA,
  type LGThemeRole,
} from '../core/palettes.ts';
import { useLGTheme } from '../core/theme.tsx';
import { LGCard, LGSubtleFill } from '../surfaces/Surfaces.tsx';
import { LGTooltip } from '../tooltips/Tooltip.tsx';
import { LGButton } from '../controls/Buttons.tsx';
import { LGSegmentedControl, LGSwitch } from '../controls/Toggles.tsx';
import { LGGlassSlider } from '../controls/SlidersAndPickers.tsx';
import { LGSectionHeader } from '../data/Display.tsx';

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
  defaultOpen = false,
  children,
}: {
  title: string;
  subtitle?: string;
  defaultOpen?: boolean;
  children: React.ReactNode;
}) {
  const [open, setOpen] = useState(defaultOpen);
  return (
    <LGSubtleFill radius={12} padding={0}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ width: '100%', display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '10px 14px', border: 'none', background: 'none', cursor: 'pointer', textAlign: 'left' }}
      >
        <div>
          <div style={{ fontSize: 13, fontWeight: 600 }}>{title}</div>
          {subtitle && <div className="lg-text-caption lg-muted">{subtitle}</div>}
        </div>
        <LGIcon name={open ? 'chevronDown' : 'chevronRight'} size={14} />
      </button>
      {open && <div style={{ padding: '0 14px 12px' }}>{children}</div>}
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

export function LGAppearanceSettingsPanel() {
  const {
    preferences,
    updatePreferences,
    setScopedOverride,
    isDark,
    usesDynamicGlass,
    colors,
    reduceTransparency,
  } = useLGTheme();
  const modeKey: 'light' | 'dark' = isDark ? 'dark' : 'light';
  const activePalette = findPalette(preferences.paletteID);
  const modeOverrides = preferences.overrides[activePalette.id]?.[modeKey] ?? {};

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
        <LGSectionHeader title="组合色系（内置 14 套）" subtitle="悬停底部色点可查看每个颜色作用于哪个模块" icon="paintpalette" />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          {LG_PALETTE_GROUPS.map((group) => (
            <div key={group.title}>
              <div className="lg-row" style={{ gap: 8, marginBottom: 8 }}>
                <span style={{ fontSize: 12.5, fontWeight: 650 }}>{group.title}</span>
                <span className="lg-text-caption lg-subtle">{group.subtitle}</span>
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(215px, 1fr))', gap: 10 }}>
                {group.ids.map((id) => {
                  const pal = findPalette(id);
                  const selected = preferences.paletteID === pal.id;
                  const map = isDark ? pal.dark : pal.light;
                  return (
                    <button
                      key={pal.id}
                      type="button"
                      onClick={() => updatePreferences({ paletteID: pal.id })}
                      className="lg-focusable"
                      style={{
                        border: selected
                          ? (usesDynamicGlass
                              ? `1px solid color-mix(in srgb, ${map.accent} 52%, rgba(255,255,255,0.55))`
                              : `1.5px solid ${map.accent}`)
                          : (usesDynamicGlass
                              ? `0.65px solid ${isDark ? 'rgba(255, 255, 255, 0.16)' : 'rgba(255, 255, 255, 0.64)'}`
                              : '0.65px solid color-mix(in srgb, var(--lg-border) 72%, transparent)'),
                        borderRadius: 14,
                        padding: 10,
                        textAlign: 'left',
                        cursor: 'pointer',
                        background: `linear-gradient(135deg, color-mix(in srgb, ${map.windowBase} 82%, transparent), color-mix(in srgb, ${map.cardTint} 82%, transparent))`,
                        boxShadow: selected
                          ? `0 0 0 2px color-mix(in srgb, ${map.accent} 18%, transparent), 0 6px 18px color-mix(in srgb, ${map.accent} 22%, transparent)`
                          : '0 2px 6px rgba(0,0,0,0.06)',
                        transition: 'transform 140ms ease, box-shadow 140ms ease',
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
                      <div style={{ fontSize: 12.5, fontWeight: 650, color: isDark ? '#F3F1EB' : '#243041' }}>{pal.name}</div>
                      <div style={{ fontSize: 10.5, color: isDark ? 'rgba(243,241,235,0.68)' : 'rgba(36,48,65,0.62)', marginBottom: 7 }}>
                        {pal.subtitle}
                      </div>
                      <div style={{ display: 'flex', flexWrap: 'nowrap', justifyContent: 'space-between', alignItems: 'center', gap: 2 }}>
                        {LG_ROLE_METADATA.map((role) => (
                          <LGTooltip key={role.key} text={`${role.label}（${map[role.key]}）：${role.scope}`} edge="top">
                            <span
                              style={{
                                width: 8,
                                height: 8,
                                borderRadius: '50%',
                                background: map[role.key],
                                border: '0.5px solid rgba(255,255,255,0.45)',
                                display: 'inline-block',
                                flexShrink: 0,
                              }}
                            />
                          </LGTooltip>
                        ))}
                      </div>
                    </button>
                  );
                })}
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
          subtitle="覆盖任意 19 个语义角色，并自动校验 WCAG 对比度"
        >
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(190px, 1fr))', gap: 10 }}>
            {LG_ROLE_METADATA.map((role) => {
              const overrideHex = modeOverrides[role.key as LGThemeRole];
              const current = overrideHex ?? colors[role.key];
              return (
                <div key={role.key} className="lg-row" style={{ gap: 8, justifyContent: 'space-between', padding: '4px 6px', borderRadius: 8, background: 'rgba(var(--lg-window-base-rgb), 0.32)' }}>
                  <LGTooltip text={role.scope} edge="top">
                    <div style={{ minWidth: 0 }}>
                      <div style={{ fontSize: 12, fontWeight: 550 }}>{role.label}</div>
                      <div className="lg-text-code lg-subtle" style={{ fontSize: 10.5 }}>{current}</div>
                    </div>
                  </LGTooltip>
                  <div className="lg-row" style={{ gap: 4 }}>
                    <input
                      type="color"
                      value={current}
                      onChange={(e) => setScopedOverride(activePalette.id, modeKey, role.key, e.target.value.toUpperCase())}
                      style={{ width: 24, height: 24, padding: 0, border: 'none', borderRadius: 6, cursor: 'pointer', background: 'transparent' }}
                    />
                    {overrideHex && (
                      <button
                        type="button"
                        onClick={() => setScopedOverride(activePalette.id, modeKey, role.key, null)}
                        style={{ border: 'none', background: 'none', cursor: 'pointer', fontSize: 11, color: 'var(--lg-fg-muted)' }}
                        title="还原"
                      >
                        ↺
                      </button>
                    )}
                  </div>
                </div>
              );
            })}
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
