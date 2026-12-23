import { useState } from 'react';
import {
  LGAutocomplete,
  LGButton,
  LGCard,
  LGCascader,
  LGCheckbox,
  LGCheckboxGroup,
  LGColorPicker,
  LGDatePicker,
  LGDateRangePicker,
  LGFilterChip,
  LGForm,
  LGFormItem,
  LGGlassSlider,
  LGInput,
  LGInputNumber,
  LGInputOTP,
  LGInputTag,
  LGMentionInput,
  LGMultiSelect,
  LGPillButton,
  LGRadioGroup,
  LGRangeSlider,
  LGRatingBar,
  LGSearchField,
  LGSectionHeader,
  LGSecureField,
  LGSegmentedControl,
  LGSelectField,
  LGStatusChip,
  LGStepper,
  LGSwitch,
  LGTextEditor,
  LGTimeInput,
  LGTimePicker,
  LGToggleGroup,
  LGTransfer,
  LGTreeSelect,
  LGUploadDropzone,
  type LGTreeNode,
  type LGUploadFileItem,
} from '../lib/index.ts';

const TREE_NODES: LGTreeNode[] = [
  {
    id: 'root',
    label: 'LiquidGlassUI',
    icon: 'cube',
    children: [
      {
        id: 'core',
        label: 'LiquidGlassCore',
        icon: 'layers',
        children: [
          { id: 'color', label: 'color.ts', icon: 'file' },
          { id: 'palettes', label: 'palettes.ts', icon: 'file' },
        ],
      },
      {
        id: 'ui',
        label: 'LiquidGlassUI',
        icon: 'sparkles',
        children: [
          { id: 'scroll', label: 'Surfaces.tsx', icon: 'file' },
          { id: 'rating', label: 'Toggles.tsx', icon: 'file' },
        ],
      },
    ],
  },
];

const CASCADER_NODES: LGTreeNode[] = [
  { id: 'design', label: '设计令牌', children: [{ id: 'color', label: '色彩体系' }, { id: 'radius', label: '圆角阶梯' }] },
  { id: 'component', label: '基础组件', children: [{ id: 'form', label: '表单控件' }, { id: 'chart', label: '图表组件' }] },
];

export function FormsSection() {
  const [search, setSearch] = useState('');
  const [selectVal, setSelectVal] = useState('aurora');
  const [sw, setSw] = useState(true);
  const [cb, setCb] = useState(true);
  const [stepper, setStepper] = useState(12);
  const [rating, setRating] = useState<number | null>(4.5);
  const [password, setPassword] = useState('LiquidGlass#2026');
  const [note, setNote] = useState('');
  const [otp, setOtp] = useState('2618');
  const [tags, setTags] = useState(['React', 'TypeScript', 'Glass']);
  const [auto, setAuto] = useState('');
  const [mention, setMention] = useState('');
  const [slider, setSlider] = useState(64);
  const [range, setRange] = useState<[number, number]>([25, 78]);
  const [color, setColor] = useState('#1F8A80');
  const [radio, setRadio] = useState('opt1');
  const [checks, setChecks] = useState(['a', 'b']);
  const [toggles, setToggles] = useState(['bold']);
  const [seg, setSeg] = useState('week');
  const [multi, setMulti] = useState(['react', 'css']);
  const [treeID, setTreeID] = useState<string | null>('color');
  const [cascader, setCascader] = useState<string[]>(['design', 'color']);
  const [date, setDate] = useState(() => new Date());
  const [dateRange, setDateRange] = useState(() => {
    const end = new Date();
    const start = new Date();
    start.setDate(end.getDate() - 6);
    return { start, end };
  });
  const [hour, setHour] = useState(10);
  const [minute, setMinute] = useState(41);
  const [num, setNum] = useState(42);
  const [transfer, setTransfer] = useState(['t2', 't4']);
  const [files, setFiles] = useState<LGUploadFileItem[]>([]);
  const [filterChip, setFilterChip] = useState('all');

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <LGCard padding={18}>
        <LGSectionHeader title="基础交互控件" icon="sliders" />
        <div className="lg-row-wrap" style={{ gap: 12, marginBottom: 14 }}>
          <LGSearchField value={search} onChange={setSearch} placeholder="搜索组件、色盘或令牌…" style={{ width: 240 }} />
          <LGSelectField
            value={selectVal}
            onChange={setSelectVal}
            options={[
              { value: 'aurora', label: 'Aurora 玻璃', icon: 'sparkles' },
              { value: 'classic', label: 'Classic 回退', icon: 'window' },
              { value: 'minimal', label: 'Minimal 极简', icon: 'layers' },
            ]}
          />
          <LGButton kind="prominent">主要按钮</LGButton>
          <LGButton>常规按钮</LGButton>
          <LGPillButton tone="accent" leadingIcon="sparkles">胶囊按钮</LGPillButton>
        </div>

        <div className="lg-row-wrap" style={{ gap: 16, marginBottom: 14 }}>
          <LGSwitch checked={sw} onChange={setSw} label="开关" />
          <LGCheckbox checked={cb} onChange={setCb} label="复选框" />
          <LGStepper value={stepper} onChange={setStepper} min={4} max={36} unit=" px" />
          <LGInputNumber value={num} onChange={setNum} min={0} max={200} />
          <LGRatingBar value={rating} onChange={setRating} allowsHalf showsScore />
        </div>

        <div className="lg-row-wrap" style={{ gap: 10, marginBottom: 12 }}>
          <LGStatusChip label="运行正常" tone="success" />
          <LGStatusChip label="同步中" tone="info" />
          <LGStatusChip label="待确认" tone="warning" />
          <LGStatusChip label="连接异常" tone="danger" />
          <span style={{ width: 8 }} />
          {['all', 'glass', 'charts'].map((k) => (
            <LGFilterChip key={k} label={k === 'all' ? '全部' : k === 'glass' ? '玻璃' : '图表'} selected={filterChip === k} onClick={() => setFilterChip(k)} />
          ))}
        </div>

        <LGForm>
          <LGFormItem label="密码框" required>
            <LGSecureField value={password} onChange={setPassword} style={{ maxWidth: 320 }} />
          </LGFormItem>
          <LGFormItem label="多行备注">
            <LGTextEditor value={note} onChange={setNote} maxLength={120} placeholder="输入多行备注，支持字数统计与统一焦点环" />
          </LGFormItem>
          <LGFormItem label="验证码 OTP">
            <LGInputOTP value={otp} onChange={setOtp} length={6} />
          </LGFormItem>
          <LGFormItem label="标签输入">
            <LGInputTag tags={tags} onChange={setTags} />
          </LGFormItem>
          <LGFormItem label="自动补全">
            <LGAutocomplete value={auto} onChange={setAuto} suggestions={['LiquidGlassUI', 'LGGlassSlider', 'LGDataGrid', 'LGDonutChart', 'LGDock']} />
          </LGFormItem>
          <LGFormItem label="@ 提及输入">
            <LGMentionInput value={mention} onChange={setMention} candidates={['林工', '陈设', '周测', '王架']} />
          </LGFormItem>
        </LGForm>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="滑块、颜色、单选、多选与分段控制" icon="paintpalette" />
        <LGForm>
          <LGFormItem label="玻璃滑块">
            <LGGlassSlider value={slider} onChange={setSlider} min={0} max={100} startIcon="sun" endIcon="sparkles" formatValue={(v) => `${v}%`} />
          </LGFormItem>
          <LGFormItem label="双端区间滑块">
            <LGRangeSlider lower={range[0]} upper={range[1]} onChange={setRange} min={0} max={100} minSpan={10} formatValue={(v) => `${v}%`} />
          </LGFormItem>
          <LGFormItem label="颜色选择器">
            <LGColorPicker value={color} onChange={setColor} />
          </LGFormItem>
          <LGFormItem label="单选 / 多选组">
            <div className="lg-row-wrap" style={{ gap: 24 }}>
              <LGRadioGroup value={radio} onChange={setRadio} options={[{ value: 'opt1', label: '浅色玻璃' }, { value: 'opt2', label: '深色黑曜' }]} />
              <LGCheckboxGroup value={checks} onChange={setChecks} options={[{ value: 'a', label: '焦点环' }, { value: 'b', label: '抗 banding 噪点' }]} />
            </div>
          </LGFormItem>
          <LGFormItem label="分段 / 切换组">
            <div className="lg-row-wrap" style={{ gap: 14 }}>
              <LGSegmentedControl value={seg} onChange={setSeg} options={[{ value: 'day', label: '日' }, { value: 'week', label: '周' }, { value: 'month', label: '月' }]} />
              <LGToggleGroup values={toggles} onChange={setToggles} options={[{ value: 'bold', label: '加粗' }, { value: 'italic', label: '斜体' }, { value: 'grid', label: '网格' }]} />
            </div>
          </LGFormItem>
        </LGForm>
      </LGCard>

      <LGCard padding={18}>
        <LGSectionHeader title="多选下拉、树选择、级联、双月日期区间与分段时钟" icon="calendar" />
        <LGForm>
          <LGFormItem label="多选下拉">
            <LGMultiSelect
              values={multi}
              onChange={setMulti}
              options={[
                { value: 'react', label: 'React 19' },
                { value: 'ts', label: 'TypeScript 5' },
                { value: 'css', label: 'CSS Variables' },
                { value: 'svg', label: 'SVG Charts' },
              ]}
            />
          </LGFormItem>
          <LGFormItem label="树选择 / 级联">
            <div className="lg-row-wrap" style={{ gap: 12 }}>
              <LGTreeSelect nodes={TREE_NODES} selectedID={treeID} onSelect={setTreeID} />
              <LGCascader nodes={CASCADER_NODES} path={cascader} onChange={setCascader} />
            </div>
          </LGFormItem>
          <LGFormItem label="日期与区间">
            <div className="lg-row-wrap" style={{ gap: 12 }}>
              <LGDatePicker value={date} onChange={setDate} showTime />
              <LGDateRangePicker value={dateRange} onChange={setDateRange} />
            </div>
          </LGFormItem>
          <LGFormItem label="时间选择 / 输入">
            <div className="lg-row-wrap" style={{ gap: 12 }}>
              <LGTimePicker hour={hour} minute={minute} onChange={(h, m) => { setHour(h); setMinute(m); }} />
              <LGTimeInput hour={hour} minute={minute} onChange={(h, m) => { setHour(h); setMinute(m); }} />
            </div>
          </LGFormItem>
          <LGFormItem label="穿梭框">
            <LGTransfer
              items={[
                { id: 't1', title: 'LGPigmentBackground' },
                { id: 't2', title: 'LGGlassSlider' },
                { id: 't3', title: 'LGSlideToConfirm' },
                { id: 't4', title: 'LGDataGrid' },
                { id: 't5', title: 'LGDonutChart' },
              ]}
              targetIDs={transfer}
              onChange={setTransfer}
            />
          </LGFormItem>
          <LGFormItem label="文件上传">
            <LGUploadDropzone
              files={files}
              onAddFiles={(added) => setFiles((prev) => [...prev, ...added])}
              onRemoveFile={(id) => setFiles((prev) => prev.filter((f) => f.id !== id))}
            />
          </LGFormItem>
          <LGFormItem label="常规输入校验">
            <LGInput value={search} onChange={setSearch} clearable placeholder="输入关键词…" error={search.length > 16 ? '最多支持 16 个字符' : undefined} style={{ maxWidth: 280 }} />
          </LGFormItem>
        </LGForm>
      </LGCard>
    </div>
  );
}
