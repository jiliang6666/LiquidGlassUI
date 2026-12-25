import assert from 'node:assert/strict';
import test from 'node:test';
import {
  adjustedForContrast,
  adjustedForDarkContrast,
  contrastRatio,
  glassBaseAlpha,
  mixLinear,
  parseHex,
  prominentFallbackForeground,
} from '../src/lib/core/color.ts';
import {
  LG_CORE_ROLE_KEYS,
  LG_PALETTE_GROUPS,
  LG_PALETTES,
  LG_ROLE_GROUPS,
  LG_ROLE_METADATA,
  resolvePaletteColors,
} from '../src/lib/core/palettes.ts';
import {
  LG_DEFAULT_CONFIG,
  LGConcentric,
  LGPhysics,
  resolveChartStyle,
  scaledBorderWidth,
  scaledFont,
  scaledRadius,
  scaledSpace,
} from '../src/lib/core/spec.ts';
import {
  LGActivityRingMath,
  LGAvatarGroupMath,
  LGBadgeMath,
  LGCalendarMath,
  LGChartMath,
  LGDataGridLogic,
  LGDockMath,
  LGFuzzy,
  LGGaugeMath,
  LGScrollBarMath,
  LGSlideToConfirmMath,
  LGTaskProgressMath,
  parsePageInput,
  snappedSliderValue,
  stepSegmentedValue,
} from '../src/lib/core/math.ts';

test('LG_PALETTE_GROUPS covers every unique palette ID without missing or duplicate entries', () => {
  const grouped = LG_PALETTE_GROUPS.flatMap((g) => g.ids);
  const catalogIDs = LG_PALETTES.map((p) => p.id);
  assert.equal(grouped.length, 14);
  assert.equal(new Set(grouped).size, 14);
  assert.deepEqual([...grouped].sort(), [...catalogIDs].sort());
});

test('all 14 palettes maintain WCAG AA contrast on prominent fallback buttons in light and dark modes', () => {
  assert.equal(LG_PALETTES.length, 14);
  for (const palette of LG_PALETTES) {
    for (const isDark of [false, true]) {
      const map = resolvePaletteColors(palette.id, isDark, 0.5, false);
      const fgHex = prominentFallbackForeground(map.accent, map.windowBase, false);
      const accent = parseHex(map.accent)!;
      const base = parseHex(map.windowBase)!;
      const backdrop = mixLinear(accent, base, 0.06);
      const ratio = contrastRatio(parseHex(fgHex)!, backdrop);
      assert.ok(ratio >= 4.5, `${palette.id} dark=${isDark} contrast=${ratio.toFixed(2)}`);
    }
  }
});

test('color math handles hex edge cases, softness extremes, and contrast boosts', () => {
  assert.deepEqual(parseHex('#fff'), { r: 1, g: 1, b: 1, a: 1 });
  assert.equal(parseHex('not-a-color'), null);
  assert.equal(parseHex('#12345'), null);
  const darkBg = parseHex('#12161E')!;
  const lifted = adjustedForDarkContrast(parseHex('#1F4577')!, darkBg, 5.2);
  assert.ok(contrastRatio(lifted, darkBg) >= 5.19);
  const lightBg = parseHex('#F7F9F8')!;
  const darkened = adjustedForContrast(parseHex('#A0B5CC')!, lightBg, 4.5);
  assert.ok(contrastRatio(darkened, lightBg) >= 4.49);

  // Scoped override only touches targeted appearance mode
  const lightMap = resolvePaletteColors('yunshan', false, 0.5, false, {
    yunshan: { dark: { accent: '#FF6600' } },
  });
  const baseLight = resolvePaletteColors('yunshan', false, 0.5, false);
  assert.equal(lightMap.accent, baseLight.accent);
});

test('glassBaseAlpha clamps endpoints and handles NaN safely', () => {
  assert.ok(Math.abs(glassBaseAlpha(0, false) - 0.46) < 0.001);
  assert.ok(Math.abs(glassBaseAlpha(1, false) - 0.06) < 0.001);
  assert.ok(Math.abs(glassBaseAlpha(0, true) - 0.9) < 0.001);
  assert.ok(Math.abs(glassBaseAlpha(1, true) - 0.6) < 0.001);
  assert.equal(glassBaseAlpha(Number.NaN, false), glassBaseAlpha(0.5, false));
});

test('LGSpec clamps extreme scale configs and computes concentric radii', () => {
  assert.equal(LGConcentric.radius(16, 4, 6), 12);
  assert.equal(LGConcentric.radius(8, 20, 6), 6);
  assert.equal(LGConcentric.radius(Number.NaN, -5, 4), 4);
  assert.ok(scaledRadius(16, { ...LG_DEFAULT_CONFIG, corners: 'sharp' }) <= 4);
  assert.ok(scaledRadius(12, { ...LG_DEFAULT_CONFIG, corners: 'pill' }) >= 16);
  assert.equal(scaledSpace(10, { ...LG_DEFAULT_CONFIG, spaceScale: 99 }), 16);
  assert.equal(scaledFont(10, { ...LG_DEFAULT_CONFIG, fontScale: 0.1 }), 8.5);
  assert.equal(scaledBorderWidth(1, { ...LG_DEFAULT_CONFIG, borderWidthScale: 10 }), 2.5);
  assert.equal(resolveChartStyle('liquidGlass', true), 'liquidGlass');
  assert.equal(resolveChartStyle('liquidGlass', false), 'solid');
  assert.equal(resolveChartStyle('minimal', false), 'minimal');
});

test('LGPhysics guards NaN/negative inputs and projects momentum accurately', () => {
  assert.equal(LGPhysics.rubberband(Number.NaN, 100), 0);
  assert.equal(LGPhysics.rubberband(40, 0), 0);
  assert.ok(LGPhysics.rubberband(50, 100) > 0 && LGPhysics.rubberband(50, 100) < 100);
  assert.ok(LGPhysics.rubberband(-50, 100) < 0);
  assert.equal(LGPhysics.projectMomentum(Number.NaN), 0);
  assert.equal(LGPhysics.nearestSnap(13, [0, 10, 20]), 10);
});

test('LGSlideToConfirmMath validates thumb hit zone, rubberband, and momentum flicks', () => {
  assert.equal(LGSlideToConfirmMath.isThumbHit(10, 4, 40), true);
  assert.equal(LGSlideToConfirmMath.isThumbHit(Number.NaN, 4, 40), false);
  assert.equal(LGSlideToConfirmMath.isThumbHit(180, 4, 40), false);
  assert.ok(LGSlideToConfirmMath.constrainedOffset(-30, 200) < 0);
  assert.ok(LGSlideToConfirmMath.constrainedOffset(250, 200) > 200);
  assert.equal(LGSlideToConfirmMath.shouldComplete(160, 200, 0), true);
  assert.equal(LGSlideToConfirmMath.shouldComplete(40, 200, 0), false);
  // Fast flick near end completes via momentum projection
  assert.equal(LGSlideToConfirmMath.shouldComplete(140, 200, 900), true);
});

test('LGDockMath, LGScrollBarMath, LGGaugeMath, LGActivityRingMath, LGAvatarGroupMath, LGBadgeMath', () => {
  assert.equal(LGDockMath.magnificationScale(0, 100, 1.5), 1.5);
  assert.equal(LGDockMath.magnificationScale(120, 100, 1.5), 1);
  assert.ok(Math.abs(LGDockMath.magnificationScale(30, 100, 1.5) - LGDockMath.magnificationScale(-30, 100, 1.5)) < 1e-9);
  assert.equal(LGDockMath.liftOffset(1.5, 1.5), -8);

  const m = LGScrollBarMath.thumbMetrics(400, 1600, 600, 4);
  assert.ok(Math.abs(LGScrollBarMath.contentOffsetForThumbY(m.thumbY, m) - 600) < 0.01);
  assert.equal(LGScrollBarMath.contentOffsetForThumbY(10, LGScrollBarMath.thumbMetrics(400, 400, 0)), 0);

  assert.equal(LGGaugeMath.normalize(50, 50, 50), 0);
  assert.equal(LGGaugeMath.normalize(150, 0, 100), 1);
  assert.deepEqual(LGActivityRingMath.laps(1.4), { completedLaps: 1, remainder: 1.4 - 1 });
  assert.deepEqual(LGActivityRingMath.laps(2.0), { completedLaps: 2, remainder: 1 });
  assert.deepEqual(LGAvatarGroupMath.split([1, 2, 3, 4, 5], 3), { visible: [1, 2, 3], overflow: 2 });
  assert.equal(LGBadgeMath.formatCount(150, 99), '99+');
  assert.equal(LGBadgeMath.formatCount(-5, 99), '0');
});

test('LGFuzzy, slider snapping, segmented stepping, page parser, and calendar edge cases', () => {
  const prefix = LGFuzzy.match('lg', 'LGDataGrid');
  const scattered = LGFuzzy.match('lg', 'hello galaxy');
  assert.ok(prefix && scattered && prefix.score > scattered.score);
  assert.equal(LGFuzzy.match('zzz', 'LGDataGrid'), null);
  assert.equal(LGFuzzy.match('图表', '数据与图表')?.score !== undefined, true);

  assert.equal(snappedSliderValue(8, 16, 100, 0, 10, 1), 0);
  assert.equal(snappedSliderValue(58, 16, 100, 0, 10, 1), 5);
  assert.equal(snappedSliderValue(Number.NaN, 16, 100, 5, 10, 1), 5);
  assert.equal(stepSegmentedValue('a', 1, [{ value: 'a' }, { value: 'b', isDisabled: true }, { value: 'c' }]), 'c');
  assert.equal(parsePageInput('第１２页'), 12);
  assert.equal(parsePageInput('abc'), null);

  // Leap year February 2028 has 29 days
  assert.equal(LGCalendarMath.daysInMonth(2028, 1), 29);
  assert.equal(LGCalendarMath.daysInMonth(2026, 1), 28);
  const [d0, d1] = LGCalendarMath.normalizeRange(new Date(2026, 5, 20), new Date(2026, 5, 10));
  assert.ok(d0.getTime() <= d1.getTime());
});

test('LGDataGridLogic handles tri-state sort, Shift ranges, toggle, and none mode', () => {
  assert.equal(LGDataGridLogic.nextSort({ columnID: null, direction: 'none' }, 'a').direction, 'ascending');
  assert.equal(LGDataGridLogic.nextSort({ columnID: 'a', direction: 'ascending' }, 'a').direction, 'descending');
  assert.equal(LGDataGridLogic.nextSort({ columnID: 'a', direction: 'descending' }, 'a').direction, 'none');

  const ids = ['r1', 'r2', 'r3', 'r4'];
  const s1 = LGDataGridLogic.applySelection(new Set(), null, 'r2', ids, { mode: 'multiple' });
  const s2 = LGDataGridLogic.applySelection(s1.selection, s1.anchor, 'r4', ids, { mode: 'multiple', shift: true });
  assert.deepEqual([...s2.selection].sort(), ['r2', 'r3', 'r4']);
  const s3 = LGDataGridLogic.applySelection(s2.selection, s2.anchor, 'r3', ids, { mode: 'multiple', toggle: true });
  assert.deepEqual([...s3.selection].sort(), ['r2', 'r4']);
  const sNone = LGDataGridLogic.applySelection(s3.selection, s3.anchor, 'r1', ids, { mode: 'none' });
  assert.equal(sNone.selection.size, 0);
});

test('LGChartMath survives empty, constant, NaN/Infinity, negative, and spike inputs', () => {
  // Empty / non-finite
  assert.ok(LGChartMath.niceScale([]).ticks.length >= 2);
  assert.ok(LGChartMath.niceScale([Number.NaN, Number.POSITIVE_INFINITY]).ticks.length >= 2);
  assert.deepEqual(LGChartMath.histogramBins([Number.NaN, 5, 5, 5]).map((b) => b.count), [3]);
  assert.deepEqual(LGChartMath.kdeBins([42]), []);
  assert.equal(LGChartMath.boxPlotStats([]), null);
  assert.equal(LGChartMath.linearRegression([{ x: 2, y: 1 }, { x: 2, y: 5 }]), null);

  // Monotone cubic spline never overshoots adjacent Y bounds
  const spike = [
    { x: 0, y: 100 }, { x: 40, y: 100 }, { x: 80, y: 10 },
    { x: 120, y: 10 }, { x: 160, y: 95 }, { x: 240, y: 100 },
  ];
  const sampled = LGChartMath.monotoneCubicPoints(spike, 12);
  assert.ok(sampled.every((p) => Number.isFinite(p.x) && Number.isFinite(p.y) && p.y >= 9.99 && p.y <= 100.01));

  // Box plot quartiles & outliers
  const stats = LGChartMath.boxPlotStats([1, 2, 3, 4, 5, 6, 7, 8, 9, 25, Number.NaN])!;
  assert.equal(stats.count, 10);
  assert.deepEqual(stats.outliers, [25]);

  // Waterfall net total
  const wf = LGChartMath.waterfallSteps([{ label: 'Open', value: 100, isTotal: true }, { label: 'Add', value: 25 }, { label: 'Drop', value: -10 }]);
  assert.equal(wf.length, 4);
  assert.equal(wf[3].end, 115);

  // Formatters
  assert.equal(LGChartMath.formatSignedValue(42), '+42');
  assert.equal(LGChartMath.formatSignedValue(-15.5), '−15.5');
  assert.equal(LGChartMath.formatSignedValue(0), '0');
  assert.equal(LGChartMath.formatSignedValue(Number.NaN), '—');
});

test('LGTaskProgressMath clamps zero, negative, non-finite, and overflow values', () => {
  assert.equal(LGTaskProgressMath.fraction(0, 0), 0);
  assert.equal(LGTaskProgressMath.percentage(5, -2), 0);
  assert.equal(LGTaskProgressMath.fraction(Number.NaN, 10), 0);
  assert.equal(LGTaskProgressMath.fraction(3, Number.POSITIVE_INFINITY), 0);
  assert.equal(LGTaskProgressMath.fraction(-4, 10), 0);
  assert.equal(LGTaskProgressMath.fraction(14, 10), 1);
  assert.equal(LGTaskProgressMath.percentage(3, 4), 75);
});

test('Simplified core color roles and isolated override contrast resolution remain backward compatible', () => {
  assert.equal(LG_CORE_ROLE_KEYS.length, 6);
  const groupedKeys = LG_ROLE_GROUPS.flatMap((g) => g.keys);
  assert.equal(groupedKeys.length, LG_ROLE_METADATA.length);
  assert.equal(new Set(groupedKeys).size, LG_ROLE_METADATA.length);

  // Overriding a non-contrast role (cardTint) must NOT mutate untouched palette roles
  const base = resolvePaletteColors('yunshan', false, 0.5, false, {});
  const withCardTint = resolvePaletteColors('yunshan', false, 0.5, false, {
    yunshan: { light: { cardTint: '#E2ECF5' } },
  });
  assert.equal(withCardTint.cardTint, '#E2ECF5');
  assert.equal(withCardTint.accent, base.accent);
  assert.equal(withCardTint.info, base.info);
  assert.equal(withCardTint.success, base.success);
  assert.equal(withCardTint.danger, base.danger);
});
