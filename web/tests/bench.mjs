import { performance } from 'node:perf_hooks';
import { adjustedForDarkContrast, parseHex } from '../src/lib/core/color.ts';
import { LG_PALETTES, resolvePaletteColors } from '../src/lib/core/palettes.ts';
import { LGChartMath, LGFuzzy } from '../src/lib/core/math.ts';

function measure(name, fn) {
  const t0 = performance.now();
  fn();
  const ms = performance.now() - t0;
  console.log(`${name.padEnd(36)} ${ms.toFixed(2).padStart(8)} ms`);
}

console.log('=== Web Pure-TS Performance Benchmarks ===');

const base = parseHex('#132136');
const src = parseHex('#1F4577');
measure('1. adjustedForDarkContrast (10k)', () => {
  for (let i = 0; i < 10_000; i++) adjustedForDarkContrast(src, base, 5.2);
});

measure('2. resolvePaletteColors (14x20=280)', () => {
  for (let i = 0; i < 20; i++) {
    for (const p of LG_PALETTES) resolvePaletteColors(p.id, i % 2 === 0, 0.5, false);
  }
});

const pts = Array.from({ length: 500 }, (_, i) => ({ x: i, y: Math.sin(i * 0.1) * 50 + 50 }));
measure('3. monotoneCubic (500pt x 50)', () => {
  for (let i = 0; i < 50; i++) LGChartMath.monotoneCubicPoints(pts, 10);
});

const vals = Array.from({ length: 1000 }, (_, i) => (i * 17) % 100);
measure('4. kdeBins (1000val x 20)', () => {
  for (let i = 0; i < 20; i++) LGChartMath.kdeBins(vals, 28);
});

measure('5. boxPlotStats (1000val x 100)', () => {
  for (let i = 0; i < 100; i++) LGChartMath.boxPlotStats(vals);
});

const corpus = Array.from({ length: 500 }, (_, i) => `LiquidGlassComponent_${i}_DataGrid`);
measure('6. LGFuzzy.match (500x40)', () => {
  for (let i = 0; i < 40; i++) {
    for (const item of corpus) LGFuzzy.match('lggrid', item);
  }
});
console.log('==========================================');
