import Foundation

/// Resolves palette definitions, preferences, contrast rules, and scoped overrides into semantic tokens.
public enum LGThemeResolver {
    private struct CacheKey: Hashable {
        let paletteID: String
        let isDark: Bool
        let increaseContrast: Bool
        let colorSoftnessBits: UInt64
        let paletteOverrides: [String: String]
        let customColorDescriptors: [LGCustomColorDescriptor]
    }

    private final class ThemeCache: @unchecked Sendable {
        private let lock = NSLock()
        private var entries: [CacheKey: LGResolvedTheme] = [:]
        private var ring: [CacheKey?] = Array(repeating: nil, count: 128)
        private var cursor = 0
        private let capacity = 128

        func get(_ key: CacheKey) -> LGResolvedTheme? {
            lock.lock()
            defer { lock.unlock() }
            return entries[key]
        }

        func set(_ value: LGResolvedTheme, for key: CacheKey) {
            lock.lock()
            defer { lock.unlock() }
            if entries[key] == nil {
                if let evicted = ring[cursor] {
                    entries.removeValue(forKey: evicted)
                }
                ring[cursor] = key
                cursor = (cursor + 1) % capacity
            }
            entries[key] = value
        }
    }

    private static let cache = ThemeCache()

    public static func resolve(
        _ preferences: LGAppearancePreferences,
        isDark: Bool,
        increaseContrast: Bool = false,
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass,
        customColorDescriptors: [LGCustomColorDescriptor] = []
    ) -> LGResolvedTheme {
        let prefs = preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        let palette = LGPaletteCatalog.palette(id: prefs.paletteID)
            ?? LGPaletteCatalog.palette(id: LGPaletteCatalog.defaultID)!
        let appearanceKey = isDark ? "dark" : "light"
        let overrides = prefs.overrides[palette.id]?[appearanceKey] ?? [:]

        let cacheKey = CacheKey(
            paletteID: palette.id,
            isDark: isDark,
            increaseContrast: increaseContrast,
            colorSoftnessBits: prefs.colorSoftness.bitPattern,
            paletteOverrides: overrides,
            customColorDescriptors: customColorDescriptors
        )
        if let cached = cache.get(cacheKey), cached.palette == palette {
            if cached.intensity == prefs.backgroundIntensity,
               cached.backgroundTransparency == prefs.backgroundTransparency,
               cached.cardTransparency == prefs.cardTransparency {
                return cached
            }
            return LGResolvedTheme(
                palette: cached.palette,
                isDark: cached.isDark,
                intensity: prefs.backgroundIntensity,
                backgroundTransparency: prefs.backgroundTransparency,
                cardTransparency: prefs.cardTransparency,
                windowBase: cached.windowBase,
                pigmentPrimary: cached.pigmentPrimary,
                pigmentSecondary: cached.pigmentSecondary,
                pigmentCompanion: cached.pigmentCompanion,
                cardTint: cached.cardTint,
                accent: cached.accent,
                accentSecondary: cached.accentSecondary,
                highlight: cached.highlight,
                chartTertiary: cached.chartTertiary,
                chartQuaternary: cached.chartQuaternary,
                selectionFill: cached.selectionFill,
                selectionStroke: cached.selectionStroke,
                icon: cached.icon,
                border: cached.border,
                focusRing: cached.focusRing,
                info: cached.info,
                success: cached.success,
                warning: cached.warning,
                danger: cached.danger,
                customColors: cached.customColors
            )
        }

        func overrideColor(_ role: String, _ fallback: LGColor) -> LGColor {
            guard let hex = overrides[role], let parsed = LGColor(hex: hex) else { return fallback }
            return parsed
        }

        // Softness: 0.5 preserves base pigment; >0.5 lifts toward white (or base in dark mode); <0.5 deepens toward black.
        let softAmount = (prefs.colorSoftness - 0.5) * 2
        func soften(_ color: LGColor, base: LGColor) -> LGColor {
            if abs(softAmount) < 0.001 { return color }
            return softAmount >= 0
                ? color.mixed(with: isDark ? base : LGColor(red: 1, green: 1, blue: 1), amount: softAmount * 0.45)
                : color.mixed(with: LGColor(red: 0, green: 0, blue: 0), amount: -softAmount * 0.35)
        }

        let primary = overrideColor("primary", palette.primary)
        let secondary = overrideColor("secondary", palette.secondary)
        let paper = overrideColor("paper", palette.paper)
        let ink = LGColor(hex: isDark ? "#F3F1EB" : "#243041")!
        let darkAnchor = LGColor(hex: "#101318")!
        let rawDarkBase = primary.mixed(with: darkAnchor, amount: 0.84)
        let isPalePrimary = rawDarkBase.relativeLuminance > 0.042
        let darkBase = isPalePrimary ? rawDarkBase.mixed(with: darkAnchor, amount: 0.56) : rawDarkBase
        let lightBase = paper.mixed(with: LGColor(red: 1, green: 1, blue: 1), amount: 0.58)
        let base = isDark ? darkBase : lightBase

        // `palette.cardTint` holds a light paper tint; dark mode must derive its frosted card wash
        // from `primary` + `darkBase` so cards stay deep smoked glass instead of turning milky grey.
        let defaultCardTint = isDark
            ? primary.mixed(with: darkBase, amount: isPalePrimary ? 0.88 : 0.78)
            : (palette.cardTint ?? paper).mixed(with: LGColor(red: 1, green: 1, blue: 1), amount: 0.38)
        let cardTint = overrideColor("cardTint", defaultCardTint)

        func contrastAdjusted(_ color: LGColor, minimum: Double) -> LGColor {
            isDark
                ? color.adjustedForDarkContrast(against: base, minimum: minimum)
                : color.adjustedForContrast(against: base, minimum: minimum)
        }

        let accentSource = overrideColor("accent", primary.mixed(with: secondary, amount: 0.16))
        let accent = contrastAdjusted(accentSource, minimum: isDark ? 5.2 : 4.5)

        // Focus ring stays saturated in dark mode and deep ink-shifted in light mode.
        let focusSource = overrideColor("focus", accent)
        let focusDeepTarget = LGColor(hex: "#0D1017")!

        let secondarySource = overrideColor("accentSecondary", secondary.mixed(with: primary, amount: 0.24))
        let accentSecondary = contrastAdjusted(secondarySource, minimum: isDark ? 5.2 : 4.5)

        let minimumStrokeContrast = increaseContrast ? 4.5 : (isDark ? 4.2 : 3.0)
        let minimumStatusContrast = increaseContrast ? 4.5 : (isDark ? 4.5 : 3.0)

        let info = contrastAdjusted(
            overrideColor("info", palette.info ?? LGColor(hex: "#3176A8")!),
            minimum: minimumStatusContrast
        )
        let success = contrastAdjusted(
            overrideColor("success", palette.success ?? LGColor(hex: "#38824F")!),
            minimum: minimumStatusContrast
        )
        let warning = contrastAdjusted(
            overrideColor("warning", palette.warning ?? LGColor(hex: "#A26008")!),
            minimum: minimumStatusContrast
        )
        let danger = contrastAdjusted(
            overrideColor("danger", palette.danger ?? LGColor(hex: "#B33A42")!),
            minimum: minimumStatusContrast
        )

        let highlightFallback = palette.highlight ?? warning
        let highlight = contrastAdjusted(
            overrideColor("highlight", highlightFallback),
            minimum: minimumStatusContrast
        )

        let chartTertiaryFallback = palette.chartTertiary ?? palette.companions.first ?? success
        let chartTertiary = contrastAdjusted(
            overrideColor("chartTertiary", chartTertiaryFallback),
            minimum: minimumStatusContrast
        )

        let chartQuaternaryFallback = palette.chartQuaternary ?? (palette.companions.count > 1 ? palette.companions[1] : info)
        let chartQuaternary = contrastAdjusted(
            overrideColor("chartQuaternary", chartQuaternaryFallback),
            minimum: minimumStatusContrast
        )

        let selection = contrastAdjusted(overrideColor("selection", accent), minimum: minimumStrokeContrast)
        let selectionFill = selection.mixed(with: base, amount: isDark ? 0.66 : 0.88)
        let defaultStroke = increaseContrast ? accent : accent.mixed(with: base, amount: 0.38)

        var resolvedCustom: [String: LGColor] = [:]
        for descriptor in customColorDescriptors {
            let roleKey = descriptor.overrideRole
            let candidate = overrides[roleKey].flatMap(LGColor.init(hex:))
                ?? overrides[descriptor.key].flatMap(LGColor.init(hex:))
                ?? descriptor.fallback
            resolvedCustom[descriptor.key.lowercased()] = contrastAdjusted(
                candidate,
                minimum: minimumStrokeContrast
            )
        }

        let resolved = LGResolvedTheme(
            palette: palette,
            isDark: isDark,
            intensity: prefs.backgroundIntensity,
            backgroundTransparency: prefs.backgroundTransparency,
            cardTransparency: prefs.cardTransparency,
            windowBase: base,
            pigmentPrimary: soften(primary, base: base),
            pigmentSecondary: soften(secondary, base: base),
            pigmentCompanion: soften(overrideColor("companion", palette.companions.first ?? paper), base: base),
            cardTint: cardTint,
            accent: accent,
            accentSecondary: accentSecondary,
            highlight: highlight,
            chartTertiary: chartTertiary,
            chartQuaternary: chartQuaternary,
            selectionFill: selectionFill,
            selectionStroke: contrastAdjusted(
                overrideColor("selectionStroke", defaultStroke),
                minimum: minimumStrokeContrast
            ),
            icon: contrastAdjusted(overrideColor("icon", accent), minimum: isDark ? 4.5 : 3.0),
            border: overrideColor(
                "border",
                increaseContrast
                    ? ink.mixed(with: base, amount: 0.35)
                    : base.mixed(with: ink, amount: isDark ? 0.16 : 0.10)
            ),
            focusRing: isDark
                ? focusSource.adjustedForDarkContrast(against: base, minimum: 5.2)
                : focusSource
                    .mixed(with: focusDeepTarget, amount: 0.62)
                    .adjustedForContrast(against: base, minimum: 4.5, target: focusDeepTarget),
            info: info,
            success: success,
            warning: warning,
            danger: danger,
            customColors: resolvedCustom
        )
        cache.set(resolved, for: cacheKey)
        return resolved
    }
}
