import Foundation
import Testing
@testable import LiquidGlassCore

@Suite(.serialized)
struct ThemeAndPaletteTests {
    @Test("Catalog includes 16 distinct built-in mineral, color-blocked, and soft light palettes")
    func catalogIsComplete() {
        #expect(LGPaletteCatalog.builtIn.count == 16)
        #expect(Set(LGPaletteCatalog.builtIn.map(\.id)).count == 16)
        #expect(LGPaletteCatalog.palette(id: LGPaletteCatalog.defaultID)?.name == "云山积雪")
        #expect(LGPaletteCatalog.builtIn.allSatisfy { !$0.companions.isEmpty && $0.sourceSwatches.count >= 5 })
    }

    @Test("Custom palettes can be registered without overwriting built-in IDs")
    func customPaletteRegistration() {
        defer { LGPaletteCatalog.resetCustomPalettes() }

        let custom = LGPalette(
            id: "test_indigo",
            name: "Indigo Mist",
            subtitle: "Test",
            primary: LGColor(hex: "#2D3B8C")!,
            secondary: LGColor(hex: "#7184E0")!,
            companions: [LGColor(hex: "#B5C2F7")!],
            paper: LGColor(hex: "#F2F4FC")!
        )
        LGPaletteCatalog.register(custom)
        #expect(LGPaletteCatalog.palette(id: "test_indigo")?.name == "Indigo Mist")

        let colliding = LGPalette(
            id: LGPaletteCatalog.defaultID,
            name: "Should Not Override",
            subtitle: "Blocked",
            primary: LGColor(hex: "#000000")!,
            secondary: LGColor(hex: "#333333")!,
            companions: [LGColor(hex: "#666666")!],
            paper: LGColor(hex: "#FFFFFF")!
        )
        LGPaletteCatalog.register(colliding)
        #expect(LGPaletteCatalog.palette(id: LGPaletteCatalog.defaultID)?.name == "云山积雪")
    }

    @Test("Hex parsing validates 3/4/6/8-digit formats and normalizes output")
    func hexParsing() {
        #expect(LGColor(hex: "#247c75")?.hex == "#247C75")
        #expect(LGColor(hex: "247C75")?.hex == "#247C75")
        #expect(LGColor(hex: "#F80")?.hex == "#FF8800")
        #expect(LGColor(hex: "#F808")?.hex == "#FF8800")
        #expect(abs((LGColor(hex: "#F808")?.alpha ?? 0) - Double(0x88) / 255.0) < 0.001)
        let rgba = LGColor(hex: "#1F8A8080")
        #expect(rgba?.hex == "#1F8A80")
        #expect(abs((rgba?.alpha ?? 0) - Double(0x80) / 255.0) < 0.001)
        #expect(LGColor(hex: "#12") == nil)
        #expect(LGColor(hex: "#12345") == nil)
        #expect(LGColor(hex: "#ZZZZZZ") == nil)
    }

    @Test("Theme resolver reuses color payload across intensity and transparency slider sweeps without losing slider values")
    func resolverSliderSweepPreservesScalarsAndColors() {
        var base = LGAppearancePreferences(paletteID: "canglan")
        base.backgroundIntensity = 0.25
        base.backgroundTransparency = 0.30
        base.cardTransparency = 0.40
        let first = LGThemeResolver.resolve(base, isDark: true, supportsDynamicGlass: true)

        var dragged = base
        dragged.backgroundIntensity = 0.72
        dragged.backgroundTransparency = 0.85
        dragged.cardTransparency = 0.15
        let second = LGThemeResolver.resolve(dragged, isDark: true, supportsDynamicGlass: true)

        #expect(second.accent == first.accent)
        #expect(second.windowBase == first.windowBase)
        #expect(abs(second.intensity - 0.72) < 1e-9)
        #expect(abs(second.backgroundTransparency - 0.85) < 1e-9)
        #expect(abs(second.cardTransparency - 0.15) < 1e-9)
    }

    @Test("Linear sRGB mixing clamps endpoints and interpolates smoothly")
    func linearMixing() throws {
        let black = try #require(LGColor(hex: "#000000"))
        let white = try #require(LGColor(hex: "#FFFFFF"))
        #expect(black.mixed(with: white, amount: 0).hex == "#000000")
        #expect(black.mixed(with: white, amount: 1).hex == "#FFFFFF")
        #expect(black.mixed(with: white, amount: 0.5).hex == "#BCBCBC")
        #expect(black.mixed(with: white, amount: 2).hex == "#FFFFFF")
    }

    @Test("Legacy background migration matches the closest OKLab paper color")
    func legacyMigration() {
        #expect(LGPaletteCatalog.migratedID(legacyLightBackground: "#F0F4F1") == "yunshan")
        #expect(LGPaletteCatalog.migratedID(legacyLightBackground: "#invalid") == LGPaletteCatalog.defaultID)
        #expect(LGPaletteCatalog.migratedID(legacyLightBackground: nil) == LGPaletteCatalog.defaultID)
    }

    @Test("Preferences decode clamps invalid values, inherits background transparency, and guards future schemas")
    func preferencesDecode() {
        let repaired = LGAppearancePreferences.decode(
            schemaVersion: "1",
            paletteID: "unknown-id",
            intensity: "5.0",
            motion: "1",
            dynamicGlass: "maybe",
            overrides: "{broken json",
            transparency: "0.72",
            backgroundTransparency: nil,
            supportsDynamicGlass: true
        )
        #expect(repaired.preferences.paletteID == LGPaletteCatalog.defaultID)
        #expect(repaired.preferences.backgroundIntensity == 0.8)
        #expect(repaired.preferences.cardTransparency == 0.72)
        #expect(repaired.preferences.backgroundTransparency == 0.72)
        #expect(repaired.preferences.backgroundMotion)
        #expect(repaired.needsRepair)
        #expect(!repaired.futureSchema)

        let future = LGAppearancePreferences.decode(
            schemaVersion: "99",
            paletteID: "v99",
            intensity: "0.5",
            motion: "0",
            overrides: "{}"
        )
        #expect(future.futureSchema)
        #expect(!future.needsRepair)
    }

    @Test("All palettes maintain WCAG contrast across light, dark, and increased-contrast modes", arguments: [false, true], [false, true])
    func contrastGuarantees(isDark: Bool, increaseContrast: Bool) throws {
        let custom = [try #require(LGCustomColorDescriptor(key: "tag.primary", title: "Primary Tag", fallbackHex: "#7A5FB0"))]
        let minimumStatus = increaseContrast ? 4.49 : 2.99

        for palette in LGPaletteCatalog.builtIn {
            let prefs = LGAppearancePreferences(paletteID: palette.id)
            let resolved = LGThemeResolver.resolve(
                prefs,
                isDark: isDark,
                increaseContrast: increaseContrast,
                customColorDescriptors: custom
            )
            #expect(resolved.accent.contrastRatio(with: resolved.windowBase) >= 4.49)
            #expect(resolved.accentSecondary.contrastRatio(with: resolved.windowBase) >= 4.49)
            #expect(resolved.focusRing.contrastRatio(with: resolved.windowBase) >= 4.49)
            #expect(resolved.selectionStroke.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.info.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.success.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.warning.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.danger.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.highlight.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.chartTertiary.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            #expect(resolved.chartQuaternary.contrastRatio(with: resolved.windowBase) >= minimumStatus)
            let customResolved = try #require(resolved.customColor(for: "tag.primary"))
            #expect(customResolved.contrastRatio(with: resolved.windowBase) >= minimumStatus)
        }
    }

    @Test("Scoped color overrides only affect the targeted appearance mode")
    func scopedOverrides() throws {
        let custom = [try #require(LGCustomColorDescriptor(key: "tag.alpha", title: "Alpha", fallbackHex: "#1F8A80"))]
        var prefs = LGAppearancePreferences(paletteID: "yunshan")
        prefs.overrides["yunshan"] = [
            "light": ["custom.tag.alpha": "#223344"],
            "dark": ["custom.tag.alpha": "#F2D980"],
        ]
        let light = LGThemeResolver.resolve(prefs, isDark: false, customColorDescriptors: custom)
        let dark = LGThemeResolver.resolve(prefs, isDark: true, customColorDescriptors: custom)
        #expect(light.customColor(for: "tag.alpha")?.hex == "#223344")
        #expect(dark.customColor(for: "tag.alpha")?.hex == "#F2D980")
    }

    @Test("Dark mode keeps card tints deep and lifts accents with preserved hue")
    func darkModeCardTintAndHueBoost() throws {
        let darkBg = try #require(LGColor(hex: "#132136"))
        let deepBlue = try #require(LGColor(hex: "#1F4577"))
        let lifted = deepBlue.adjustedForDarkContrast(against: darkBg, minimum: 5.2)
        #expect(lifted.contrastRatio(with: darkBg) >= 5.19)
        // Blue channel stays strongly dominant over red (no chalky washout).
        #expect(lifted.blue - lifted.red > 0.4)

        for palette in LGPaletteCatalog.builtIn {
            let resolved = LGThemeResolver.resolve(LGAppearancePreferences(paletteID: palette.id), isDark: true)
            #expect(resolved.cardTint.relativeLuminance < 0.08)
            #expect(resolved.accent.contrastRatio(with: resolved.cardTint) >= 3.5)
        }
    }
}
