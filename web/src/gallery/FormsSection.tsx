import { useState } from 'react';
import {
  LGAutocomplete,
  LGButton,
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
import { DemoCard } from './OverviewAndMotion.tsx';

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
      {/* 1. Buttons & Chips */}
      <DemoCard
        id="demo-buttons"
        title="按钮、胶囊与状态标签"
        tags={['<LGButton />', '<LGPillButton />', '<LGStatusChip />', '<LGFilterChip />']}
        description="提供强调/常规按钮、高透胶囊按钮，以及语义化状态标签与筛选胶囊，自动保障 WCAG 对比度。"
        icon="sparkles"
        code={`<LGButton kind="prominent">主要按钮</LGButton>
<LGButton>常规按钮</LGButton>
<LGPillButton tone="accent" leadingIcon="sparkles">胶囊按钮</LGPillButton>
<LGStatusChip label="运行正常" tone="success" />
<LGFilterChip label="全部" selected onClick={() => {}} />`}
      >
        <div className="lg-col" style={{ gap: 14 }}>
          <div className="lg-row-wrap" style={{ gap: 10 }}>
            <LGButton kind="prominent" leadingIcon="sparkles">主要按钮</LGButton>
            <LGButton>常规按钮</LGButton>
            <LGButton size="small">紧凑按钮</LGButton>
            <LGPillButton tone="accent" leadingIcon="sparkles">胶囊按钮</LGPillButton>
            <LGButton disabled>禁用状态</LGButton>
          </div>
          <div className="lg-row-wrap" style={{ gap: 10 }}>
            <LGStatusChip label="运行正常" tone="success" />
            <LGStatusChip label="同步中" tone="info" />
            <LGStatusChip label="待确认" tone="warning" />
            <LGStatusChip label="连接异常" tone="danger" />
            <span style={{ width: 8 }} />
            {['all', 'glass', 'charts'].map((k) => (
              <LGFilterChip
                key={k}
                label={k === 'all' ? '全部' : k === 'glass' ? '玻璃' : '图表'}
                selected={filterChip === k}
                onClick={() => setFilterChip(k)}
              />
            ))}
          </div>
        </div>
      </DemoCard>

      {/* 2. Switches, Checkboxes, Radio, Segmented, ToggleGroup */}
      <DemoCard
        id="demo-toggles"
        title="开关、选择与分段控制"
        tags={['<LGSwitch />', '<LGCheckbox />', '<LGRadioGroup />', '<LGSegmentedControl />', '<LGToggleGroup />']}
        description="二态与多态切换原语，悬停、选中与键盘焦点三态分离，支持方向键快速切换。"
        icon="sliders"
        code={`<LGSwitch checked={sw} onChange={setSw} label="开启玻璃效果" />
<LGRadioGroup value={radio} onChange={setRadio} options={[...]} />
<LGSegmentedControl value={seg} onChange={setSeg} options={[{ value: 'day', label: '日' }, ...]} />`}
      >
        <div className="lg-col" style={{ gap: 16 }}>
          <div className="lg-row-wrap" style={{ gap: 20 }}>
            <LGSwitch checked={sw} onChange={setSw} label="液态开关" />
            <LGCheckbox checked={cb} onChange={setCb} label="同意协议" />
            <LGSegmentedControl
              value={seg}
              onChange={setSeg}
              options={[
                { value: 'day', label: '日' },
                { value: 'week', label: '周' },
                { value: 'month', label: '月' },
              ]}
            />
            <LGToggleGroup
              values={toggles}
              onChange={setToggles}
              options={[
                { value: 'bold', label: '加粗' },
                { value: 'italic', label: '斜体' },
                { value: 'grid', label: '网格' },
              ]}
            />
          </div>
          <div className="lg-row-wrap" style={{ gap: 28 }}>
            <LGRadioGroup
              value={radio}
              onChange={setRadio}
              options={[
                { value: 'opt1', label: '浅色玻璃' },
                { value: 'opt2', label: '深色黑曜' },
              ]}
            />
            <LGCheckboxGroup
              value={checks}
              onChange={setChecks}
              options={[
                { value: 'a', label: '键盘焦点环' },
                { value: 'b', label: '抗色带噪点' },
              ]}
            />
          </div>
        </div>
      </DemoCard>

      {/* 3. Stepper, InputNumber & Rating */}
      <DemoCard
        id="demo-stepper-rating"
        title="步进、数值与评分"
        tags={['<LGStepper />', '<LGInputNumber />', '<LGRatingBar />']}
        description="等宽数字微调器、带边界夹取的数值输入框，以及支持半星拖拽与分值显示的评分条。"
        icon="star"
        code={`<LGStepper value={stepper} onChange={setStepper} min={4} max={36} unit=" px" />
<LGInputNumber value={num} onChange={setNum} min={0} max={200} />
<LGRatingBar value={rating} onChange={setRating} allowsHalf showsScore />`}
      >
        <div className="lg-row-wrap" style={{ gap: 18, alignItems: 'center' }}>
          <LGStepper value={stepper} onChange={setStepper} min={4} max={36} unit=" px" />
          <LGInputNumber value={num} onChange={setNum} min={0} max={200} />
          <LGRatingBar value={rating} onChange={setRating} allowsHalf showsScore />
        </div>
      </DemoCard>

      {/* 4. Text, Search, Validation, Password, OTP, Tags, Autocomplete, Mention */}
      <DemoCard
        id="demo-inputs"
        title="文本、搜索与校验输入"
        tags={['<LGInput />', '<LGSearchField />', '<LGSecureField />', '<LGInputOTP />', '<LGInputTag />']}
        description="覆盖常规校验、即时搜索、密码显隐、多行字数统计、6 位验证码、标签输入、自动补全与 @ 提及。"
        icon="search"
        code={`<LGSearchField value={search} onChange={setSearch} placeholder="搜索组件或色盘…" />
<LGInput value={search} onChange={setSearch} clearable error={search.length > 16 ? '最多 16 字符' : undefined} />
<LGInputOTP value={otp} onChange={setOtp} length={6} />
<LGInputTag tags={tags} onChange={setTags} />`}
      >
        <LGForm>
          <LGFormItem label="搜索框">
            <LGSearchField value={search} onChange={setSearch} placeholder="搜索组件、色盘或令牌…" style={{ maxWidth: 320 }} />
          </LGFormItem>
          <LGFormItem label="常规输入校验">
            <LGInput
              value={search}
              onChange={setSearch}
              clearable
              placeholder="输入超过 16 字符触发错误态…"
              error={search.length > 16 ? '最多支持 16 个字符' : undefined}
              style={{ maxWidth: 320 }}
            />
          </LGFormItem>
          <LGFormItem label="密码框" required>
            <LGSecureField value={password} onChange={setPassword} style={{ maxWidth: 320 }} />
          </LGFormItem>
          <LGFormItem label="验证码 OTP">
            <LGInputOTP value={otp} onChange={setOtp} length={6} />
          </LGFormItem>
          <LGFormItem label="标签输入">
            <LGInputTag tags={tags} onChange={setTags} />
          </LGFormItem>
          <LGFormItem label="自动补全">
            <LGAutocomplete
              value={auto}
              onChange={setAuto}
              suggestions={['LiquidGlassUI', 'LGGlassSlider', 'LGDataGrid', 'LGDonutChart', 'LGDock']}
            />
          </LGFormItem>
          <LGFormItem label="@ 提及输入">
            <LGMentionInput value={mention} onChange={setMention} candidates={['林工', '陈设', '周测', '王架']} />
          </LGFormItem>
          <LGFormItem label="多行备注">
            <LGTextEditor value={note} onChange={setNote} maxLength={120} placeholder="输入多行备注，支持字数统计与统一焦点环" />
          </LGFormItem>
        </LGForm>
      </DemoCard>

      {/* 5. Select, MultiSelect, TreeSelect, Cascader */}
      <DemoCard
        id="demo-selects"
        title="下拉、多选与级联树"
        tags={['<LGSelectField />', '<LGMultiSelect />', '<LGTreeSelect />', '<LGCascader />']}
        description="统一光学玻璃浮层的单选下拉、多选标签下拉、层级树选择与多级级联路径选择。"
        icon="list"
        code={`<LGSelectField value={selectVal} onChange={setSelectVal} options={[...]} />
<LGMultiSelect values={multi} onChange={setMulti} options={[...]} />
<LGTreeSelect nodes={TREE_NODES} selectedID={treeID} onSelect={setTreeID} />
<LGCascader nodes={CASCADER_NODES} path={cascader} onChange={setCascader} />`}
      >
        <LGForm>
          <LGFormItem label="单选下拉">
            <LGSelectField
              value={selectVal}
              onChange={setSelectVal}
              options={[
                { value: 'aurora', label: 'Aurora 玻璃', icon: 'sparkles' },
                { value: 'classic', label: 'Classic 回退', icon: 'window' },
                { value: 'minimal', label: 'Minimal 极简', icon: 'layers' },
              ]}
            />
          </LGFormItem>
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
        </LGForm>
      </DemoCard>

      {/* 6. Sliders & ColorPicker */}
      <DemoCard
        id="demo-sliders-color"
        title="滑块与调色"
        tags={['<LGGlassSlider />', '<LGRangeSlider />', '<LGColorPicker />']}
        description="基于 Pointer Capture 的零抖动玻璃滑块、双端区间滑块（支持最小跨度约束）与主题调色器。"
        icon="paintpalette"
        code={`<LGGlassSlider value={slider} onChange={setSlider} min={0} max={100} formatValue={(v) => \`\${v}%\`} />
<LGRangeSlider lower={range[0]} upper={range[1]} onChange={setRange} min={0} max={100} minSpan={10} />
<LGColorPicker value={color} onChange={setColor} />`}
      >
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
        </LGForm>
      </DemoCard>

      {/* 7. DateRangePicker, TimePicker, Transfer & UploadDropzone */}
      <DemoCard
        id="demo-date-upload"
        title="日期区间、时钟、穿梭框与拖拽上传"
        tags={['<LGDateRangePicker />', '<LGTimePicker />', '<LGTransfer />', '<LGUploadDropzone />']}
        description="双月日历区间选择、分段时钟、左右双向穿梭列表与支持拖拽的文件上传区。"
        icon="calendar"
        code={`<LGDateRangePicker value={dateRange} onChange={setDateRange} />
<LGTransfer items={items} targetIDs={transfer} onChange={setTransfer} />
<LGUploadDropzone files={files} onAddFiles={...} onRemoveFile={...} />`}
      >
        <LGForm>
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
        </LGForm>
      </DemoCard>
    </div>
  );
}
