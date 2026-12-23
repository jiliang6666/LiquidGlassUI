import { useState } from 'react';
import {
  LGActionButton,
  LGAppShell,
  LGCard,
  LGFlipCard,
  LGGlassSurface,
  LGLink,
  LGSectionHeader,
  LGSimpleGrid,
  LGSlideToConfirm,
  LGSplitter,
  LGSwitch,
  LGText,
  useLGTheme,
  useLGToast,
} from '../lib/index.ts';

export function OverviewSection() {
  const { colors } = useLGTheme();
  const [clearDims, setClearDims] = useState(false);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <LGCard padding={18}>
        <LGSectionHeader title="字体与排版规范" subtitle="统一的层级阶梯、等宽数字与 11pt 可读性底线" icon="textformat" />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          <LGText variant="largeTitle">Large Title · 液态玻璃组件库</LGText>
          <LGText variant="title">Title · 光学折射与无界流动背景</LGText>
          <LGText variant="headline">Headline · 三态分离：悬停 / 选中 / 键盘焦点</LGText>
          <LGText variant="body">Body · 所有视觉变量由 <code>lg-export-tokens</code> 导出并与 Swift 端 100% 同步。</LGText>
          <LGText variant="callout" tone="secondary">Callout · 次级说明文字保持柔和对比度，不抢占主层级视觉重心。</LGText>
          <LGText variant="caption" tone="tertiary">Caption · 11px 辅助信息、时间戳与徽章文案。</LGText>
          <div className="lg-row-wrap" style={{ gap: 18, marginTop: 4 }}>
            <LGText variant="metric" tone="accent">99.4%</LGText>
            <LGText variant="code">--lg-accent: {colors.accent}</LGText>
            <LGLink href="https://github.com/jiliang6666/LiquidGlassUI" external>查看仓库</LGLink>
          </div>
        </div>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader
          title="液态玻璃材质变体与半高/全高面板表面"
          icon="sparkles"
          trailing={
            <div className="lg-row" style={{ gap: 8 }}>
              <span className="lg-text-caption lg-muted">Clear 变体压暗底图</span>
              <LGSwitch checked={clearDims} onChange={setClearDims} size="small" />
            </div>
          }
        />
        <LGSimpleGrid minItemWidth={210} gap={14}>
          <LGGlassSurface variant="regular" cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Regular · 常规光学玻璃</div>
            <div className="lg-text-caption lg-muted" style={{ marginTop: 4 }}>适用于工具栏、浮层、Toast 与常驻操作面板。</div>
          </LGGlassSurface>
          <LGGlassSurface variant="clear" dimsBackdrop={clearDims} cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Clear · 高透通感玻璃</div>
            <div className="lg-text-caption" style={{ opacity: 0.78, marginTop: 4 }}>适合叠加在海报、渐变或视频画面上方。</div>
          </LGGlassSurface>
          <LGGlassSurface variant="tinted" tint={colors.accent} cornerRadius={16} padding={16} interactive>
            <div style={{ fontWeight: 650 }}>Tinted · 主题着色玻璃</div>
            <div className="lg-text-caption" style={{ opacity: 0.8, marginTop: 4 }}>用于关键确认操作与强调型状态卡。</div>
          </LGGlassSurface>
        </LGSimpleGrid>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="布局原语、可拖分栏与三栏应用壳" icon="sidebarLeft" />
        <LGSimpleGrid cols={1} gap={14}>
          <LGAppShell
            height={146}
            sidebar={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>导航栏</span><span className="lg-text-caption lg-muted">总览</span><span className="lg-text-caption lg-muted">组件</span><span className="lg-text-caption lg-muted">设置</span></div>}
            content={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>主内容区</span><span className="lg-text-caption lg-muted">边到边连续流动背景贯穿侧栏、正文与右侧检查器，无硬分割盒。</span></div>}
            inspector={<div className="lg-col"><span style={{ fontWeight: 600, fontSize: 12 }}>检查器</span><span className="lg-text-caption lg-muted">选中项属性与实时令牌。</span></div>}
          />
          <LGSplitter
            height={116}
            first={<div><div style={{ fontWeight: 600, fontSize: 12.5 }}>左侧面板</div><div className="lg-text-caption lg-muted">拖动中间手柄自由调整比例（双击重置为 50%），采用全局坐标无抖动。</div></div>}
            second={<div><div style={{ fontWeight: 600, fontSize: 12.5 }}>右侧面板</div><div className="lg-text-caption lg-muted">支持经典回退模式下的顺滑拖拽。</div></div>}
          />
        </LGSimpleGrid>
      </LGCard>
    </div>
  );
}

export function MotionSection() {
  const { colors } = useLGTheme();
  const { push } = useLGToast();
  const [flipped, setFlipped] = useState(false);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <LGCard padding={18}>
        <LGSectionHeader title="异步防连点动作与惯性滑动确认" subtitle="关闭液态玻璃后同样稳定响应拖拽" icon="hand" />
        <div className="lg-row-wrap" style={{ gap: 14, marginBottom: 16 }}>
          <LGActionButton
            title="提交发布任务"
            icon="send"
            onAction={async () => {
              await new Promise((r) => setTimeout(r, 900));
              push({ title: '任务已完成', message: '已执行异步防连点动作', tone: 'success' });
            }}
          />
          <LGActionButton
            title="模拟失败重试"
            icon="warning"
            tint={colors.danger}
            onAction={async () => {
              await new Promise((r) => setTimeout(r, 700));
              throw new Error('simulated');
            }}
          />
        </div>
        <div style={{ maxWidth: 420 }}>
          <LGSlideToConfirm
            title="滑动清空本地缓存"
            pendingTitle="正在清理…"
            confirmedTitle="已清空缓存"
            tint={colors.danger}
            onConfirm={async () => {
              await new Promise((r) => setTimeout(r, 700));
              push({ title: '缓存已清空', message: '已验证滑动确认在两种模式下均可拖动', tone: 'warning' });
            }}
          />
        </div>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="阴影层级（Elevation）与 3D 翻转卡片" icon="layers" />
        <LGSimpleGrid minItemWidth={140} gap={14}>
          {[0, 1, 2, 3, 4].map((lv) => (
            <div
              key={lv}
              className={`lg-elev-${lv}`}
              style={{
                padding: 16,
                borderRadius: 14,
                background: 'rgba(var(--lg-card-tint-rgb), 0.72)',
                border: '0.6px solid color-mix(in srgb, var(--lg-border) 55%, transparent)',
                textAlign: 'center',
              }}
            >
              <div style={{ fontWeight: 650 }}>Level {lv}</div>
              <div className="lg-text-caption lg-muted">海拔层级</div>
            </div>
          ))}
        </LGSimpleGrid>

        <div style={{ marginTop: 18, maxWidth: 340 }}>
          <LGFlipCard
            isFlipped={flipped}
            onToggle={() => setFlipped((f) => !f)}
            front={
              <LGCard padding={18} elevated>
                <div style={{ fontWeight: 650 }}>点击翻转卡片（正面）</div>
                <div className="lg-text-caption lg-muted" style={{ marginTop: 6 }}>使用 CSS 3D preserve-3d 与弹性缓动。</div>
              </LGCard>
            }
            back={
              <LGCard padding={18} elevated tint={colors.accent}>
                <div style={{ fontWeight: 650 }}>卡片背面详情</div>
                <div className="lg-text-caption lg-muted" style={{ marginTop: 6 }}>再次点击平滑翻回正面。</div>
              </LGCard>
            }
          />
        </div>
      </LGCard>
    </div>
  );
}
