import {
  LGAppearanceSettingsPanel,
  LGButton,
  LGCard,
  LGGlassSlider,
  LGOverridesProvider,
  LGSegmentedControl,
  LGSettingsFormRow,
  LGSwitch,
  useLGTheme,
  type LGChartStyle,
  type LGCornerPreset,
  type LGFontDesign,
  type LGMotionPreset,
} from '../lib/index.ts';
import { DemoCard } from './OverviewAndMotion.tsx';

export function AppearanceSection({
  overrideTintKey,
  setOverrideTintKey,
  overrideRadius,
  setOverrideRadius,
  overrideHeight,
  setOverrideHeight,
}: {
  overrideTintKey: string;
  setOverrideTintKey: (k: string) => void;
  overrideRadius: number;
  setOverrideRadius: (v: number) => void;
  overrideHeight: number;
  setOverrideHeight: (v: number) => void;
}) {
  const { config, updateConfig, chartStyle, effectiveChartStyle, setChartStyle, resetPreferences, colors, usesDynamicGlass } = useLGTheme();

  const resolvedOverrideTint =
    overrideTintKey === 'secondary'
      ? colors.accentSecondary
      : overrideTintKey === 'highlight'
        ? colors.highlight
        : overrideTintKey === 'chart3'
          ? colors.chartTertiary
          : overrideTintKey === 'chart4'
            ? colors.chartQuaternary
            : undefined;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div id="demo-palette-panel" style={{ scrollMarginTop: 18 }}>
        <LGAppearanceSettingsPanel />
      </div>

      <DemoCard
        id="demo-global-config"
        title="全局形态、密度、动效与排版"
        tags={['useLGTheme()', 'updateConfig()']}
        description="统一调整全站圆角阶梯、动效节奏、字体族与倍率参数，所有分类页面实时生效。"
        icon="wand"
        trailing={<LGButton size="small" onClick={resetPreferences}>恢复默认设置</LGButton>}
        code={`const { config, updateConfig } = useLGTheme();
updateConfig({ corners: 'pill', motion: 'spring', fontDesign: 'rounded' });`}
      >
        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
          <LGSettingsFormRow
            label="圆角风格"
            control={
              <LGSegmentedControl<LGCornerPreset>
                value={config.corners}
                onChange={(corners) => updateConfig({ corners })}
                options={[
                  { value: 'sharp', label: '锐利' },
                  { value: 'soft', label: '柔和' },
                  { value: 'pill', label: '胶囊' },
                ]}
              />
            }
          />
          <LGSettingsFormRow
            label="动效风格"
            control={
              <LGSegmentedControl<LGMotionPreset>
                value={config.motion}
                onChange={(motion) => updateConfig({ motion })}
                options={[
                  { value: 'spring', label: '弹性' },
                  { value: 'smooth', label: '柔和' },
                  { value: 'instant', label: '无动画' },
                ]}
              />
            }
          />
          <LGSettingsFormRow
            label="字体族"
            control={
              <LGSegmentedControl<LGFontDesign>
                value={config.fontDesign}
                onChange={(fontDesign) => updateConfig({ fontDesign })}
                options={[
                  { value: 'default', label: '默认' },
                  { value: 'rounded', label: '圆体' },
                  { value: 'serif', label: '衬线' },
                  { value: 'mono', label: '等宽' },
                ]}
              />
            }
          />
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '8px 24px', marginTop: 6 }}>
            <LGSettingsFormRow
              label="圆角倍率"
              control={<div style={{ width: 150 }}><LGGlassSlider value={config.radiusScale} min={0.4} max={1.8} step={0.05} onChange={(v) => updateConfig({ radiusScale: v })} formatValue={(v) => `${v.toFixed(2)}×`} /></div>}
            />
            <LGSettingsFormRow
              label="字号倍率"
              control={<div style={{ width: 150 }}><LGGlassSlider value={config.fontScale} min={0.85} max={1.25} step={0.02} onChange={(v) => updateConfig({ fontScale: v })} formatValue={(v) => `${v.toFixed(2)}×`} /></div>}
            />
            <LGSettingsFormRow
              label="边框粗细"
              control={<div style={{ width: 150 }}><LGGlassSlider value={config.borderWidthScale} min={0.5} max={2.0} step={0.1} onChange={(v) => updateConfig({ borderWidthScale: v })} formatValue={(v) => `${v.toFixed(1)}×`} /></div>}
            />
            <LGSettingsFormRow
              label="阴影强度"
              control={<div style={{ width: 150 }}><LGGlassSlider value={config.shadowIntensity} min={0} max={2} step={0.1} onChange={(v) => updateConfig({ shadowIntensity: v })} formatValue={(v) => `${v.toFixed(1)}×`} /></div>}
            />
          </div>
        </div>
      </DemoCard>

      <DemoCard
        id="demo-overrides"
        title="子树覆写与图表渲染风格"
        tags={['<LGOverridesProvider />', 'setChartStyle()']}
        description="支持在局部区域覆写主题色、圆角与控件高度，遵循「组件显式参数 > 子树覆写 > 全局配置」优先级。"
        icon="sliders"
        code={`<LGOverridesProvider overrides={{ tint: colors.accentSecondary, cornerRadius: 12, controlHeight: 36 }}>
  <LGButton kind="prominent">继承子树覆写</LGButton>
  <LGButton kind="prominent" tint={colors.success} cornerRadius={999}>显式参数优先</LGButton>
</LGOverridesProvider>`}
      >
        <LGSettingsFormRow
          label="图表渲染风格"
          description={!usesDynamicGlass && chartStyle === 'liquidGlass' ? '液态玻璃已关闭，当前自动降级为「经典实底」' : '同步作用于「数据与图表」分类下的全部 12 类 SVG 图表'}
          control={
            <LGSegmentedControl<LGChartStyle>
              value={chartStyle}
              onChange={setChartStyle}
              options={[
                { value: 'liquidGlass', label: '液态玻璃' },
                { value: 'solid', label: '经典实底' },
                { value: 'minimal', label: '极简无框' },
              ]}
            />
          }
        />
        <div className="lg-text-caption lg-subtle" style={{ marginBottom: 10 }}>
          实际生效图表风格：{effectiveChartStyle === 'liquidGlass' ? '液态玻璃' : effectiveChartStyle === 'solid' ? '经典实底' : '极简无框'}
        </div>
        <div className="lg-soft-divider" style={{ margin: '10px 0' }} />
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: 12, marginBottom: 12 }}>
          <LGSettingsFormRow
            label="子树覆写色调"
            control={
              <LGSegmentedControl
                size="small"
                value={overrideTintKey}
                onChange={setOverrideTintKey}
                options={[
                  { value: 'default', label: '默认' },
                  { value: 'secondary', label: '次强调' },
                  { value: 'highlight', label: '高光' },
                  { value: 'chart3', label: '第三色' },
                  { value: 'chart4', label: '第四色' },
                ]}
              />
            }
          />
          <LGSettingsFormRow
            label="覆写圆角"
            control={<div style={{ width: 130 }}><LGGlassSlider value={overrideRadius} min={2} max={24} step={1} onChange={setOverrideRadius} formatValue={(v) => `${v}px`} /></div>}
          />
          <LGSettingsFormRow
            label="覆写控件高度"
            control={<div style={{ width: 130 }}><LGGlassSlider value={overrideHeight} min={26} max={46} step={1} onChange={setOverrideHeight} formatValue={(v) => `${v}px`} /></div>}
          />
        </div>
        <LGCard padding={14}>
          <div className="lg-text-caption lg-muted" style={{ marginBottom: 10 }}>
            两层覆盖优先级示例：组件显式参数 &gt; <code>LGOverridesProvider</code> &gt; 全局配置 &gt; 默认值
          </div>
          <LGOverridesProvider overrides={{ tint: resolvedOverrideTint, cornerRadius: overrideRadius, controlHeight: overrideHeight }}>
            <div className="lg-row-wrap" style={{ gap: 10 }}>
              <LGButton kind="prominent">继承子树覆写</LGButton>
              <LGButton>次级按钮</LGButton>
              <LGSwitch checked onChange={() => {}} label="覆写开关" />
              <LGButton kind="prominent" tint={colors.success} cornerRadius={999}>显式参数优先</LGButton>
            </div>
          </LGOverridesProvider>
        </LGCard>
      </DemoCard>
    </div>
  );
}
