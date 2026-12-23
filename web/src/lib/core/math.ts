/**
 * Pure interaction, layout, calendar, data grid, fuzzy search, and chart math algorithms
 * ported 1:1 from LiquidGlassUI Swift sources.
 */

import { LGPhysics } from './spec.ts';

// MARK: - Slide to confirm math

export const LGSlideToConfirmMath = {
  isThumbHit(startX: number, thumbInset: number, thumbDiameter: number, tolerance = 8): boolean {
    if (!Number.isFinite(startX)) return false;
    return startX >= Math.max(0, thumbInset - tolerance) && startX <= thumbInset + thumbDiameter + tolerance;
  },
  constrainedOffset(translation: number, maxTravel: number): number {
    if (!Number.isFinite(translation) || !Number.isFinite(maxTravel) || maxTravel <= 0) return 0;
    if (translation < 0) return LGPhysics.rubberband(translation, 36, 0.25);
    if (translation > maxTravel) return maxTravel + LGPhysics.rubberband(translation - maxTravel, 36, 0.25);
    return translation;
  },
  shouldComplete(offset: number, maxTravel: number, velocity = 0): boolean {
    if (!Number.isFinite(offset) || maxTravel <= 0) return false;
    const projected = offset + LGPhysics.projectMomentum(velocity, 0.99);
    return offset >= maxTravel * 0.78 || projected >= maxTravel * 0.95;
  },
};

// MARK: - Dock cosine magnification math

export const LGDockMath = {
  magnificationScale(distance: number, radius: number, maxScale: number): number {
    if (!Number.isFinite(distance) || !Number.isFinite(radius) || radius <= 0 || maxScale <= 1) return 1;
    const abs = Math.abs(distance);
    if (abs >= radius) return 1;
    const t = Math.cos((abs / radius) * (Math.PI / 2));
    return 1 + (maxScale - 1) * t * t;
  },
  liftOffset(scale: number, maxScale: number): number {
    if (maxScale <= 1) return 0;
    const norm = Math.max(0, Math.min(1, (scale - 1) / (maxScale - 1)));
    return -norm * 8;
  },
};

// MARK: - Scrollbar thumb geometry

export interface LGScrollThumbMetrics {
  thumbHeight: number;
  thumbY: number;
  maxThumbTravel: number;
  maxScrollOffset: number;
}

export const LGScrollBarMath = {
  thumbMetrics(viewportHeight: number, contentHeight: number, scrollOffset: number, trackPadding = 4): LGScrollThumbMetrics {
    const safeVP = Math.max(1, viewportHeight);
    const safeContent = Math.max(safeVP, contentHeight);
    const trackHeight = Math.max(1, safeVP - trackPadding * 2);
    const ratio = safeVP / safeContent;
    const thumbHeight = Math.max(28, Math.min(trackHeight, trackHeight * ratio));
    const maxThumbTravel = Math.max(0, trackHeight - thumbHeight);
    const maxScrollOffset = Math.max(0, safeContent - safeVP);
    const progress = maxScrollOffset > 0 ? Math.min(1, Math.max(0, scrollOffset / maxScrollOffset)) : 0;
    return { thumbHeight, thumbY: maxThumbTravel * progress, maxThumbTravel, maxScrollOffset };
  },
  contentOffsetForThumbY(thumbY: number, metrics: LGScrollThumbMetrics): number {
    if (metrics.maxThumbTravel <= 0) return 0;
    const progress = Math.min(1, Math.max(0, thumbY / metrics.maxThumbTravel));
    return progress * metrics.maxScrollOffset;
  },
};

// MARK: - Fuzzy search

export interface LGFuzzyMatch {
  score: number;
  matchedIndices: number[];
}

export const LGFuzzy = {
  match(query: string, target: string): LGFuzzyMatch | null {
    const q = query.trim().toLowerCase();
    if (!q) return { score: 0, matchedIndices: [] };
    const t = target.toLowerCase();
    const indices: number[] = [];
    let qi = 0;
    let score = 0;
    let prev = -2;
    for (let ti = 0; ti < t.length && qi < q.length; ti++) {
      if (t[ti] === q[qi]) {
        indices.push(ti);
        if (ti === 0) score += 20;
        else if (t[ti - 1] === ' ' || t[ti - 1] === '-' || t[ti - 1] === '_' || t[ti - 1] === '/') score += 14;
        if (ti === prev + 1) score += 12;
        score += 4;
        prev = ti;
        qi++;
      }
    }
    if (qi < q.length) return null;
    if (t.startsWith(q)) score += 35;
    score -= Math.max(0, t.length - q.length) * 0.25;
    return { score, matchedIndices: indices };
  },
};

// MARK: - Slider snapping

export function snappedSliderValue(
  x: number,
  knobSize: number,
  usableWidth: number,
  min: number,
  max: number,
  step: number
): number {
  if (!Number.isFinite(x) || !Number.isFinite(usableWidth) || !Number.isFinite(min) || !Number.isFinite(max)) {
    return Number.isFinite(min) ? min : 0;
  }
  const rawFraction = Math.min(1, Math.max(0, (x - knobSize / 2) / Math.max(1, usableWidth)));
  const rawValue = min + rawFraction * (max - min);
  const snapped = Number.isFinite(step) && step > 0
    ? min + Math.round((rawValue - min) / step) * step
    : rawValue;
  return Math.min(max, Math.max(min, Number.isFinite(snapped) ? snapped : min));
}

// MARK: - Segmented keyboard stepping

export function stepSegmentedValue<T>(
  current: T,
  delta: number,
  options: ReadonlyArray<{ value: T; isDisabled?: boolean }>
): T | null {
  const enabled = options.filter((o) => !o.isDisabled);
  if (enabled.length === 0) return null;
  const idx = enabled.findIndex((o) => o.value === current);
  if (idx < 0) return enabled[0].value;
  const next = (idx + delta + enabled.length) % enabled.length;
  return enabled[next].value;
}

// MARK: - Pagination jumper parsing

export function parsePageInput(text: string): number | null {
  const normalized = text.replace(/[０-９]/g, (ch) => String.fromCharCode(ch.charCodeAt(0) - 0xfee0));
  const digits = normalized.replace(/[^0-9]/g, '').slice(0, 9);
  return digits.length > 0 ? parseInt(digits, 10) : null;
}

// MARK: - Calendar math

export const LGCalendarMath = {
  daysInMonth(year: number, month0: number): number {
    return new Date(year, month0 + 1, 0).getDate();
  },
  firstWeekday(year: number, month0: number): number {
    return new Date(year, month0, 1).getDay();
  },
  sameDay(a: Date, b: Date): boolean {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
  },
  monthGrid(year: number, month0: number): Array<Date | null> {
    const startPad = this.firstWeekday(year, month0);
    const total = this.daysInMonth(year, month0);
    const cells: Array<Date | null> = Array.from({ length: startPad }, () => null);
    for (let d = 1; d <= total; d++) cells.push(new Date(year, month0, d));
    while (cells.length % 7 !== 0) cells.push(null);
    return cells;
  },
  formatDate(date: Date): string {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  },
  normalizeRange(start: Date, end: Date): [Date, Date] {
    return start.getTime() <= end.getTime() ? [start, end] : [end, start];
  },
};

// MARK: - Gauge / Activity ring / Avatar group / Badge math

export const LGGaugeMath = {
  normalize(value: number, min: number, max: number): number {
    if (!Number.isFinite(value) || !Number.isFinite(min) || !Number.isFinite(max) || max <= min) return 0;
    return Math.min(1, Math.max(0, (value - min) / (max - min)));
  },
  arcPoint(cx: number, cy: number, radius: number, angleDeg: number): { x: number; y: number } {
    const rad = ((angleDeg - 90) * Math.PI) / 180;
    return { x: cx + radius * Math.cos(rad), y: cy + radius * Math.sin(rad) };
  },
};

export const LGActivityRingMath = {
  laps(progress: number): { completedLaps: number; remainder: number } {
    if (!Number.isFinite(progress) || progress <= 0) return { completedLaps: 0, remainder: 0 };
    const completedLaps = Math.floor(progress);
    const remainder = progress - completedLaps;
    return { completedLaps, remainder: remainder === 0 && completedLaps > 0 ? 1 : remainder };
  },
};

export const LGAvatarGroupMath = {
  split<T>(items: readonly T[], maxVisible: number): { visible: T[]; overflow: number } {
    const cap = Math.max(0, Math.floor(maxVisible));
    if (items.length <= cap) return { visible: [...items], overflow: 0 };
    return { visible: items.slice(0, cap), overflow: items.length - cap };
  },
};

export const LGBadgeMath = {
  formatCount(count: number, maxCount = 99): string {
    const safe = Math.max(0, Math.floor(count));
    return safe > maxCount ? `${maxCount}+` : String(safe);
  },
};

export const LGTaskProgressMath = {
  fraction(current: number, total: number): number {
    if (!Number.isFinite(current) || !Number.isFinite(total) || total <= 0) return 0;
    return Math.min(1, Math.max(0, Math.max(0, current) / total));
  },
  percentage(current: number, total: number): number {
    return Math.round(LGTaskProgressMath.fraction(current, total) * 100);
  },
};

// MARK: - Data grid sort & selection logic

export type LGSortDirection = 'none' | 'ascending' | 'descending';

export interface LGSortState {
  columnID: string | null;
  direction: LGSortDirection;
}

export const LGDataGridLogic = {
  nextSort(current: LGSortState, tappedColumnID: string): LGSortState {
    if (current.columnID !== tappedColumnID) {
      return { columnID: tappedColumnID, direction: 'ascending' };
    }
    if (current.direction === 'ascending') return { columnID: tappedColumnID, direction: 'descending' };
    if (current.direction === 'descending') return { columnID: null, direction: 'none' };
    return { columnID: tappedColumnID, direction: 'ascending' };
  },
  applySelection(
    current: Set<string>,
    anchor: string | null,
    tappedID: string,
    orderedIDs: readonly string[],
    opts: { mode: 'none' | 'single' | 'multiple'; shift?: boolean; toggle?: boolean }
  ): { selection: Set<string>; anchor: string | null } {
    if (opts.mode === 'none') return { selection: new Set(), anchor: null };
    if (opts.mode === 'single') {
      const next = new Set<string>();
      if (!opts.toggle || !current.has(tappedID)) next.add(tappedID);
      return { selection: next, anchor: tappedID };
    }
    if (opts.shift && anchor) {
      const i1 = orderedIDs.indexOf(anchor);
      const i2 = orderedIDs.indexOf(tappedID);
      if (i1 >= 0 && i2 >= 0) {
        const [lo, hi] = i1 <= i2 ? [i1, i2] : [i2, i1];
        const next = new Set(current);
        for (let i = lo; i <= hi; i++) next.add(orderedIDs[i]);
        return { selection: next, anchor };
      }
    }
    if (opts.toggle) {
      const next = new Set(current);
      if (next.has(tappedID)) next.delete(tappedID);
      else next.add(tappedID);
      return { selection: next, anchor: tappedID };
    }
    return { selection: new Set([tappedID]), anchor: tappedID };
  },
};

// MARK: - Chart math

export interface LGNiceScale {
  min: number;
  max: number;
  step: number;
  ticks: number[];
}

export interface LGPoint {
  x: number;
  y: number;
}

export interface LGBoxStats {
  count: number;
  min: number;
  q1: number;
  median: number;
  q3: number;
  max: number;
  iqr: number;
  lowerWhisker: number;
  upperWhisker: number;
  mean: number;
  outliers: number[];
}

export interface LGWaterfallStep {
  label: string;
  start: number;
  end: number;
  value: number;
  isTotal: boolean;
  isPositive: boolean;
}

export const LGChartMath = {
  niceNumber(range: number, round: boolean): number {
    if (!Number.isFinite(range) || range <= 0) return 1;
    const exp = Math.floor(Math.log10(range));
    const frac = range / Math.pow(10, exp);
    let nice: number;
    if (round) {
      if (frac < 1.5) nice = 1;
      else if (frac < 3) nice = 2;
      else if (frac < 7) nice = 5;
      else nice = 10;
    } else {
      if (frac <= 1) nice = 1;
      else if (frac <= 2) nice = 2;
      else if (frac <= 5) nice = 5;
      else nice = 10;
    }
    return nice * Math.pow(10, exp);
  },

  niceScale(values: readonly number[], tickCount = 4, includeZero = true): LGNiceScale {
    const finite = values.filter(Number.isFinite);
    if (finite.length === 0) return { min: 0, max: 100, step: 25, ticks: [0, 25, 50, 75, 100] };
    let lo = Math.min(...finite);
    let hi = Math.max(...finite);
    if (includeZero) {
      lo = Math.min(0, lo);
      hi = Math.max(0, hi);
    }
    if (lo === hi) {
      const pad = lo === 0 ? 1 : Math.abs(lo) * 0.2;
      lo -= pad;
      hi += pad;
    }
    const span = this.niceNumber(hi - lo, false);
    const step = this.niceNumber(span / Math.max(1, tickCount), true);
    const niceMin = Math.floor(lo / step) * step;
    const niceMax = Math.ceil(hi / step) * step;
    const ticks: number[] = [];
    for (let v = niceMin; v <= niceMax + step * 0.5 && ticks.length < 16; v += step) {
      ticks.push(Math.abs(v) < step * 1e-9 ? 0 : Number(v.toPrecision(10)));
    }
    return { min: niceMin, max: niceMax, step, ticks };
  },

  formatAxisValue(v: number): string {
    if (!Number.isFinite(v)) return '—';
    const abs = Math.abs(v);
    if (abs >= 1_000_000) return `${(v / 1_000_000).toFixed(abs >= 10_000_000 ? 0 : 1)}M`;
    if (abs >= 1_000) return `${(v / 1_000).toFixed(abs >= 10_000 ? 0 : 1)}k`;
    if (Math.abs(v - Math.round(v)) < 1e-6) return String(Math.round(v));
    if (abs < 0.01) return v.toPrecision(2);
    return Number(v.toFixed(1)).toString();
  },

  formatSignedValue(v: number): string {
    if (!Number.isFinite(v)) return '—';
    if (v === 0) return '0';
    return v > 0 ? `+${this.formatAxisValue(v)}` : `−${this.formatAxisValue(Math.abs(v))}`;
  },

  /** Fritsch-Carlson monotone cubic spline preventing overshoot on sharp spikes. */
  monotoneCubicPoints(points: readonly LGPoint[], samplesPerSegment = 14): LGPoint[] {
    const n = points.length;
    if (n <= 2) return [...points];
    const dx: number[] = [];
    const dy: number[] = [];
    const m: number[] = [];
    for (let i = 0; i < n - 1; i++) {
      dx.push(points[i + 1].x - points[i].x);
      dy.push(points[i + 1].y - points[i].y);
      m.push(dx[i] === 0 ? 0 : dy[i] / dx[i]);
    }
    const tangents: number[] = new Array(n).fill(0);
    tangents[0] = m[0];
    tangents[n - 1] = m[n - 2];
    for (let i = 1; i < n - 1; i++) {
      if (m[i - 1] * m[i] <= 0) {
        tangents[i] = 0;
      } else {
        tangents[i] = (m[i - 1] + m[i]) / 2;
      }
    }
    for (let i = 0; i < n - 1; i++) {
      if (Math.abs(m[i]) < 1e-9) {
        tangents[i] = 0;
        tangents[i + 1] = 0;
      } else {
        const a = tangents[i] / m[i];
        const b = tangents[i + 1] / m[i];
        const s = a * a + b * b;
        if (s > 9) {
          const tau = 3 / Math.sqrt(s);
          tangents[i] = tau * a * m[i];
          tangents[i + 1] = tau * b * m[i];
        }
      }
    }
    const out: LGPoint[] = [];
    for (let i = 0; i < n - 1; i++) {
      const p0 = points[i];
      const p1 = points[i + 1];
      const h = dx[i];
      for (let s = 0; s < samplesPerSegment; s++) {
        const t = s / samplesPerSegment;
        const t2 = t * t;
        const t3 = t2 * t;
        const h00 = 2 * t3 - 3 * t2 + 1;
        const h10 = t3 - 2 * t2 + t;
        const h01 = -2 * t3 + 3 * t2;
        const h11 = t3 - t2;
        out.push({
          x: p0.x + h * t,
          y: h00 * p0.y + h10 * h * tangents[i] + h01 * p1.y + h11 * h * tangents[i + 1],
        });
      }
    }
    out.push(points[n - 1]);
    return out;
  },

  pathFromPoints(points: readonly LGPoint[]): string {
    if (points.length === 0) return '';
    return points
      .map((p, i) => `${i === 0 ? 'M' : 'L'}${p.x.toFixed(2)},${p.y.toFixed(2)}`)
      .join(' ');
  },

  histogramBins(values: readonly number[], binCount?: number): Array<{ lower: number; upper: number; count: number; frequency: number }> {
    const finite = values.filter(Number.isFinite);
    if (finite.length === 0) return [];
    const lo = Math.min(...finite);
    const hi = Math.max(...finite);
    if (lo === hi) return [{ lower: lo - 0.5, upper: hi + 0.5, count: finite.length, frequency: 1 }];
    const k = Math.max(1, binCount ?? Math.min(12, Math.max(5, Math.ceil(Math.sqrt(finite.length)))));
    const width = (hi - lo) / k;
    const bins = Array.from({ length: k }, (_, i) => ({
      lower: lo + i * width,
      upper: lo + (i + 1) * width,
      count: 0,
      frequency: 0,
    }));
    for (const v of finite) {
      const idx = Math.min(k - 1, Math.max(0, Math.floor((v - lo) / width)));
      bins[idx].count++;
    }
    for (const b of bins) b.frequency = b.count / finite.length;
    return bins;
  },

  kdeBins(values: readonly number[], steps = 28): Array<{ x: number; density: number }> {
    const finite = values.filter(Number.isFinite);
    if (finite.length < 2) return [];
    const mean = finite.reduce((s, v) => s + v, 0) / finite.length;
    const variance = finite.reduce((s, v) => s + (v - mean) ** 2, 0) / finite.length;
    const sd = Math.sqrt(variance);
    if (sd <= 1e-9) return [];
    const bw = 1.06 * sd * Math.pow(finite.length, -0.2);
    const lo = Math.min(...finite);
    const hi = Math.max(...finite);
    const out: Array<{ x: number; density: number }> = [];
    for (let i = 0; i <= steps; i++) {
      const x = lo + ((hi - lo) * i) / steps;
      let sum = 0;
      for (const v of finite) {
        const u = (x - v) / bw;
        sum += Math.exp(-0.5 * u * u) / Math.sqrt(2 * Math.PI);
      }
      out.push({ x, density: sum / (finite.length * bw) });
    }
    return out;
  },

  boxPlotStats(values: readonly number[]): LGBoxStats | null {
    const sorted = values.filter(Number.isFinite).sort((a, b) => a - b);
    if (sorted.length === 0) return null;
    const q = (p: number) => {
      const pos = (sorted.length - 1) * p;
      const base = Math.floor(pos);
      const rest = pos - base;
      return sorted[base + 1] !== undefined
        ? sorted[base] + rest * (sorted[base + 1] - sorted[base])
        : sorted[base];
    };
    const q1 = q(0.25);
    const median = q(0.5);
    const q3 = q(0.75);
    const iqr = q3 - q1;
    const lowFence = q1 - 1.5 * iqr;
    const highFence = q3 + 1.5 * iqr;
    const inFence = sorted.filter((v) => v >= lowFence && v <= highFence);
    const outliers = sorted.filter((v) => v < lowFence || v > highFence);
    const mean = sorted.reduce((s, v) => s + v, 0) / sorted.length;
    return {
      count: sorted.length,
      min: sorted[0],
      q1,
      median,
      q3,
      max: sorted[sorted.length - 1],
      iqr,
      lowerWhisker: inFence[0] ?? sorted[0],
      upperWhisker: inFence[inFence.length - 1] ?? sorted[sorted.length - 1],
      mean,
      outliers,
    };
  },

  waterfallSteps(
    items: ReadonlyArray<{ label: string; value: number; isTotal?: boolean }>,
    appendTotal = true,
    totalLabel = '净计'
  ): LGWaterfallStep[] {
    if (items.length === 0) return [];
    let running = 0;
    const out: LGWaterfallStep[] = [];
    for (const item of items) {
      if (item.isTotal) {
        const end = item.value !== 0 ? item.value : running;
        running = end;
        out.push({ label: item.label, start: 0, end, value: end, isTotal: true, isPositive: end >= 0 });
      } else {
        const start = running;
        const end = running + item.value;
        running = end;
        out.push({ label: item.label, start, end, value: item.value, isTotal: false, isPositive: item.value >= 0 });
      }
    }
    if (appendTotal) {
      out.push({ label: totalLabel, start: 0, end: running, value: running, isTotal: true, isPositive: running >= 0 });
    }
    return out;
  },

  linearRegression(points: ReadonlyArray<{ x: number; y: number }>): { slope: number; intercept: number; rSquared: number } | null {
    const valid = points.filter((p) => Number.isFinite(p.x) && Number.isFinite(p.y));
    if (valid.length < 2) return null;
    const n = valid.length;
    const meanX = valid.reduce((s, p) => s + p.x, 0) / n;
    const meanY = valid.reduce((s, p) => s + p.y, 0) / n;
    let num = 0;
    let den = 0;
    for (const p of valid) {
      num += (p.x - meanX) * (p.y - meanY);
      den += (p.x - meanX) ** 2;
    }
    if (den < 1e-12) return null;
    const slope = num / den;
    const intercept = meanY - slope * meanX;
    const ssTot = valid.reduce((s, p) => s + (p.y - meanY) ** 2, 0);
    const ssRes = valid.reduce((s, p) => s + (p.y - (slope * p.x + intercept)) ** 2, 0);
    const rSquared = ssTot < 1e-12 ? 1 : Math.max(0, 1 - ssRes / ssTot);
    return { slope, intercept, rSquared };
  },
};
