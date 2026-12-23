import LiquidGlassCore
import SwiftUI

/// SwiftUI-ready semantic theme tokens injected via `@Environment(\.lgThemeTokens)`.
public struct LGThemeTokens: Equatable, Sendable {
    public let resolved: LGResolvedTheme
    public let backgroundMotion: Bool
    public let dynamicGlass: Bool
    /// Overridable capability flag enabling deterministic unit tests and previews.
    public let supportsDynamicGlass: Bool

    public init(
        resolved: LGResolvedTheme,
        backgroundMotion: Bool,
        dynamicGlass: Bool = LGAppearancePreferences.defaultDynamicGlass,
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass
    ) {
        self.resolved = resolved
        self.backgroundMotion = backgroundMotion
        self.dynamicGlass = dynamicGlass
        self.supportsDynamicGlass = supportsDynamicGlass
    }

    public var isDark: Bool { resolved.isDark }
    public var windowBase: Color { resolved.windowBase.color }
    public var pigmentPrimary: Color { resolved.pigmentPrimary.color }
    public var pigmentSecondary: Color { resolved.pigmentSecondary.color }
    public var pigmentCompanion: Color { resolved.pigmentCompanion.color }
    public var cardTint: Color { resolved.cardTint.color }
    public var accent: Color { resolved.accent.color }
    public var accentSecondary: Color { resolved.accentSecondary.color }
    public var highlight: Color { resolved.highlight.color }
    public var chartTertiary: Color { resolved.chartTertiary.color }
    public var chartQuaternary: Color { resolved.chartQuaternary.color }
    /// 8-color harmonized chart & multi-series palette derived purely from the active theme.
    public var chartSeriesColors: [Color] {
        [accent, accentSecondary, chartTertiary, chartQuaternary, highlight, success, info, danger]
    }
    public var accentGradient: LinearGradient {
        LinearGradient(
            colors: [
                accentSecondary,
                accent,
                resolved.palette.companions.first?.color ?? accentSecondary,
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    public var selectionFill: Color { resolved.selectionFill.color }
    public var selectionStroke: Color { resolved.selectionStroke.color }
    public var icon: Color { resolved.icon.color }
    public var border: Color { resolved.border.color }
    public var focusRing: Color { resolved.focusRing.color }
    public var info: Color { resolved.info.color }
    public var success: Color { resolved.success.color }
    public var warning: Color { resolved.warning.color }
    public var danger: Color { resolved.danger.color }

    public var backgroundTransparency: Double { resolved.backgroundTransparency }
    public var cardTransparency: Double { resolved.cardTransparency }
    public var primaryAlpha: Double { resolved.primaryAlpha }
    public var secondaryAlpha: Double { resolved.secondaryAlpha }
    public var companionAlpha: Double { resolved.companionAlpha }

    public func statusColor(for tone: LGStatusTone) -> Color {
        resolved.statusColor(for: tone).color
    }

    /// Returns a host-defined custom semantic color, falling back to `accentSecondary`.
    public func customColor(_ key: String) -> Color {
        resolved.customColor(for: key)?.color ?? accentSecondary
    }

    /// Single source of truth determining whether dynamic glass is actively enabled.
    public func usesDynamicGlass(reduceTransparency: Bool) -> Bool {
        supportsDynamicGlass && dynamicGlass && !reduceTransparency
    }

    public static let fallback = LGThemeTokens(
        resolved: LGThemeResolver.resolve(.defaults, isDark: false),
        backgroundMotion: false,
        dynamicGlass: LGAppearancePreferences.defaultDynamicGlass
    )
}
