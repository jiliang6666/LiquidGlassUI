import Foundation
import LiquidGlassCore
import LiquidGlassUI
import Testing
#if os(macOS)
import AppKit
#endif

@Suite("Performance Benchmarks")
struct PerformanceBenchmarksTests {
    @Test("Release baseline metrics for color math, theme resolution, pigment textures, charts, and fuzzy search")
    @MainActor
    func measureHotPaths() {
        let clock = ContinuousClock()

        // 1. LGColor.adjustedForContrast x 10,000
        let bg = LGColor(hex: "#F0F4F1")!
        let fg = LGColor(hex: "#8FC3E0")!
        let tContrast = clock.measure {
            var acc = 0.0
            for i in 0..<10_000 {
                let c = LGColor(red: fg.red, green: fg.green, blue: Double(i % 255) / 255.0)
                acc += c.adjustedForContrast(against: bg, minimum: 4.5).red
            }
            #expect(acc >= 0)
        }

        // 2. LGThemeResolver.resolve x 16 palettes x 20 iterations (320 resolves)
        let custom = [
            LGCustomColorDescriptor(key: "tag.design", title: "设计标签", fallbackHex: "#1F8A80")!,
            LGCustomColorDescriptor(key: "tag.system", title: "系统标签", fallbackHex: "#7A5FB0")!,
        ]
        let tResolve = clock.measure {
            var count = 0
            for _ in 0..<20 {
                for p in LGPaletteCatalog.builtIn {
                    let prefs = LGAppearancePreferences(paletteID: p.id)
                    let r = LGThemeResolver.resolve(prefs, isDark: false, customColorDescriptors: custom)
                    count += r.accent.hex.count
                }
            }
            #expect(count > 0)
        }

        // 2b. LGThemeResolver slider drag sweep (16 palettes x 20 transparency/intensity ticks = 320 resolves)
        let tSliderSweep = clock.measure {
            var acc = 0.0
            for tick in 0..<20 {
                let frac = Double(tick) / 19.0
                for p in LGPaletteCatalog.builtIn {
                    var prefs = LGAppearancePreferences(paletteID: p.id)
                    prefs.backgroundIntensity = 0.2 + frac * 0.6
                    prefs.backgroundTransparency = frac
                    prefs.cardTransparency = 1.0 - frac
                    let r = LGThemeResolver.resolve(prefs, isDark: true, supportsDynamicGlass: true, customColorDescriptors: custom)
                    acc += r.intensity + r.cardTransparency
                }
            }
            #expect(acc > 0)
        }

        // 3. LGPigmentCanvasView texture generation across all 16 palettes (48 blobs)
        #if os(macOS)
        let canvasView = LGPigmentCanvasView()
        let tPigment = clock.measure {
            for p in LGPaletteCatalog.builtIn {
                let r = LGThemeResolver.resolve(LGAppearancePreferences(paletteID: p.id), isDark: false)
                canvasView.update(
                    base: NSColor(r.windowBase.color),
                    colors: [NSColor(r.pigmentPrimary.color), NSColor(r.pigmentSecondary.color), NSColor(r.pigmentCompanion.color)],
                    alphas: [r.primaryAlpha, r.secondaryAlpha, r.companionAlpha],
                    showsPigment: true,
                    animates: false
                )
            }
        }
        let genCount = canvasView.textureGenerationCount
        #else
        let tPigment = Duration.zero
        let genCount = 0
        #endif

        // 4. Chart math: monotone cubic + KDE + boxPlot
        let pts = (0..<500).map { CGPoint(x: CGFloat($0), y: CGFloat(sin(Double($0) * 0.1) * 50 + 50)) }
        let samples = (0..<1000).map { Double($0 % 97) + sin(Double($0)) * 8 }
        let tSpline = clock.measure {
            for _ in 0..<50 {
                _ = LGChartMath.monotoneCubicControlPoints(pts)
            }
        }
        let tKDE = clock.measure {
            for _ in 0..<20 {
                _ = LGChartMath.kdeBins(values: samples, steps: 48)
            }
        }

        // 5. LGFuzzy rank (500 items x 40 queries)
        let items = (0..<500).map { i in
            LGCommandItem(id: "cmd-\(i)", title: "导航组件与图表设置项 \(i)", subtitle: "LiquidGlassUI 性能基准命令", category: "导航", keywords: ["chart", "glass", "palette", "grid"]) {}
        }
        let tFuzzy = clock.measure {
            for q in ["图表", "glass", "pal", "grid", "设置", "导航", "cmd", "性能"] {
                for _ in 0..<5 {
                    _ = LGFuzzy.rank(items, query: q) { "\($0.title) \($0.subtitle ?? "")" }
                }
            }
        }

        print("""
        === PERF_METRICS ===
        1. adjustedForContrast (10k):      \(tContrast)
        2. ThemeResolver (16x20=320):      \(tResolve)
        2b. SliderSweep (16x20=320):       \(tSliderSweep)
        3. PigmentTextures (16x3=48):      \(tPigment) (genCount=\(genCount))
        4. monotoneCubic (500pt x 50):     \(tSpline)
        5. kdeBins (1000val x 20):         \(tKDE)
        6. LGFuzzy.rank (500x40):          \(tFuzzy)
        ====================
        """)
    }
}
