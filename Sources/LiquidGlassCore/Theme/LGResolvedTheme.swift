import Foundation

/// Declares an optional host-defined semantic color slot (e.g., category, tag, or source badges).
public struct LGCustomColorDescriptor: Identifiable, Equatable, Hashable, Sendable {
    public let key: String
    public let title: String
    public let fallback: LGColor

    public var id: String { key }

    public init(key: String, title: String, fallback: LGColor) {
        self.key = key
        self.title = title
        self.fallback = fallback
    }

    public init?(key: String, title: String, fallbackHex: String) {
        guard let color = LGColor(hex: fallbackHex) else { return nil }
        self.init(key: key, title: title, fallback: color)
    }

    /// Key used inside `LGAppearancePreferences.overrides`.
    public var overrideRole: String {
        key.hasPrefix("custom.") ? key : "custom.\(key)"
    }
}

/// Resolved semantic colors produced by `LGThemeResolver` for a specific appearance.
public struct LGResolvedTheme: Equatable, Sendable {
    public let palette: LGPalette
    public let isDark: Bool
    public let intensity: Double
    public var backgroundTransparency: Double
    public var cardTransparency: Double
    public let windowBase: LGColor
    public let pigmentPrimary: LGColor
    public let pigmentSecondary: LGColor
    public let pigmentCompanion: LGColor
    public let cardTint: LGColor
    public let accent: LGColor
    public let accentSecondary: LGColor
    public let highlight: LGColor
    public let chartTertiary: LGColor
    public let chartQuaternary: LGColor
    public let selectionFill: LGColor
    public let selectionStroke: LGColor
    public let icon: LGColor
    public let border: LGColor
    public let focusRing: LGColor
    public let info: LGColor
    public let success: LGColor
    public let warning: LGColor
    public let danger: LGColor
    /// Host-defined semantic colors keyed by lowercase descriptor key.
    public let customColors: [String: LGColor]

    public init(
        palette: LGPalette,
        isDark: Bool,
        intensity: Double,
        backgroundTransparency: Double,
        cardTransparency: Double,
        windowBase: LGColor,
        pigmentPrimary: LGColor,
        pigmentSecondary: LGColor,
        pigmentCompanion: LGColor,
        cardTint: LGColor? = nil,
        accent: LGColor,
        accentSecondary: LGColor,
        highlight: LGColor? = nil,
        chartTertiary: LGColor? = nil,
        chartQuaternary: LGColor? = nil,
        selectionFill: LGColor,
        selectionStroke: LGColor,
        icon: LGColor,
        border: LGColor,
        focusRing: LGColor,
        info: LGColor,
        success: LGColor,
        warning: LGColor,
        danger: LGColor,
        customColors: [String: LGColor] = [:]
    ) {
        self.palette = palette
        self.isDark = isDark
        self.intensity = intensity
        self.backgroundTransparency = backgroundTransparency
        self.cardTransparency = cardTransparency
        self.windowBase = windowBase
        self.pigmentPrimary = pigmentPrimary
        self.pigmentSecondary = pigmentSecondary
        self.pigmentCompanion = pigmentCompanion
        self.cardTint = cardTint ?? windowBase
        self.accent = accent
        self.accentSecondary = accentSecondary
        self.highlight = highlight ?? warning
        self.chartTertiary = chartTertiary ?? success
        self.chartQuaternary = chartQuaternary ?? info
        self.selectionFill = selectionFill
        self.selectionStroke = selectionStroke
        self.icon = icon
        self.border = border
        self.focusRing = focusRing
        self.info = info
        self.success = success
        self.warning = warning
        self.danger = danger
        self.customColors = customColors
    }

    public var primaryAlpha: Double { 0.08 + 0.20 * intensity }
    public var secondaryAlpha: Double { 0.06 + 0.18 * intensity }
    public var companionAlpha: Double { 0.05 + 0.15 * intensity }

    public func statusColor(for tone: LGStatusTone) -> LGColor {
        switch tone {
        case .info: info
        case .success: success
        case .warning: warning
        case .danger: danger
        }
    }

    public func customColor(for key: String) -> LGColor? {
        customColors[key.lowercased()]
    }
}
