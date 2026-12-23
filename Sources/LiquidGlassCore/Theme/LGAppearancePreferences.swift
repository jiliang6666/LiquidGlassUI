import Foundation

/// User-facing appearance mode selector independent from SwiftUI's `ColorScheme`.
public enum LGAppearanceMode: String, CaseIterable, Codable, Sendable {
    case system
    case light
    case dark
}

/// Persisted appearance preferences with schema versioning and safe normalization.
public struct LGAppearancePreferences: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1
    public static let defaultIntensity = 0.55
    public static let defaultAdjustment = 0.5

    public static func clampedAdjustment(_ value: Double, range: ClosedRange<Double> = 0...1) -> Double {
        value.isFinite ? min(max(value, range.lowerBound), range.upperBound) : defaultAdjustment
    }

    /// True when the current OS exposes native dynamic glass APIs (macOS 26+ / iOS 26+).
    public static var supportsDynamicGlass: Bool {
        if #available(macOS 26.0, iOS 26.0, *) { return true }
        return false
    }

    public static var defaultDynamicGlass: Bool { supportsDynamicGlass }

    public var schemaVersion: Int
    public var paletteID: String
    /// Background wash saturation / density (`0.2...0.8`, default `0.55`).
    public var backgroundIntensity: Double
    /// Enables slow ambient pigment drift when Reduce Motion is off.
    public var backgroundMotion: Bool
    /// Enables dynamic glass surfaces when supported and Reduce Transparency is off.
    public var dynamicGlass: Bool
    /// Directional sheen and glow strength (`0.2...1.0`, default `0.5`).
    public var backgroundGlow: Double
    /// Backdrop translucency for windows, sheets, and bars (`0...1`, default `0.5`).
    public var backgroundTransparency: Double
    /// Card and inner frosted surface translucency (`0...1`, default `0.5`).
    public var cardTransparency: Double
    /// Overall pigment lightness/depth shift (`0...1`, default `0.5`).
    public var colorSoftness: Double
    /// Scoped overrides: `paletteID -> "light"|"dark" -> semanticRole -> "#RRGGBB"`.
    public var overrides: [String: [String: [String: String]]]

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        paletteID: String = LGPaletteCatalog.defaultID,
        backgroundIntensity: Double = Self.defaultIntensity,
        backgroundMotion: Bool = true,
        dynamicGlass: Bool = Self.defaultDynamicGlass,
        backgroundGlow: Double = Self.defaultAdjustment,
        backgroundTransparency: Double = Self.defaultAdjustment,
        cardTransparency: Double = Self.defaultAdjustment,
        colorSoftness: Double = Self.defaultAdjustment,
        overrides: [String: [String: [String: String]]] = [:]
    ) {
        self.schemaVersion = schemaVersion
        self.paletteID = paletteID
        self.backgroundIntensity = backgroundIntensity
        self.backgroundMotion = backgroundMotion
        self.dynamicGlass = dynamicGlass
        self.backgroundGlow = backgroundGlow
        self.backgroundTransparency = backgroundTransparency
        self.cardTransparency = cardTransparency
        self.colorSoftness = colorSoftness
        self.overrides = overrides
    }

    public static let defaults = LGAppearancePreferences()

    public func normalized(supportsDynamicGlass: Bool = Self.supportsDynamicGlass) -> LGAppearancePreferences {
        var result = self
        if LGPaletteCatalog.palette(id: paletteID) == nil {
            result.paletteID = LGPaletteCatalog.defaultID
        }
        if !result.backgroundIntensity.isFinite {
            result.backgroundIntensity = Self.defaultIntensity
        } else {
            result.backgroundIntensity = min(max(result.backgroundIntensity, 0.2), 0.8)
        }
        result.backgroundGlow = Self.clampedAdjustment(result.backgroundGlow, range: 0.2...1)
        result.backgroundTransparency = Self.clampedAdjustment(result.backgroundTransparency)
        result.cardTransparency = Self.clampedAdjustment(result.cardTransparency)
        result.colorSoftness = Self.clampedAdjustment(result.colorSoftness)
        if !supportsDynamicGlass {
            result.dynamicGlass = false
        }
        result.schemaVersion = Self.currentSchemaVersion
        return result
    }

    /// Result of decoding raw key/value appearance fields (e.g., from SQLite or INI stores).
    public struct DecodeResult: Equatable, Sendable {
        public let preferences: LGAppearancePreferences
        public let migratedLegacyColor: Bool
        public let needsRepair: Bool
        public let futureSchema: Bool

        public init(
            preferences: LGAppearancePreferences,
            migratedLegacyColor: Bool,
            needsRepair: Bool,
            futureSchema: Bool
        ) {
            self.preferences = preferences
            self.migratedLegacyColor = migratedLegacyColor
            self.needsRepair = needsRepair
            self.futureSchema = futureSchema
        }
    }

    /// Decodes string-based configuration fields while protecting future schemas and repairing invalid values.
    public static func decode(
        schemaVersion: String?,
        paletteID: String?,
        intensity: String?,
        motion: String?,
        dynamicGlass: String? = nil,
        overrides: String?,
        legacyLightBackground: String? = nil,
        glow: String? = nil,
        transparency: String? = nil,
        softness: String? = nil,
        backgroundTransparency: String? = nil,
        supportsDynamicGlass: Bool = Self.supportsDynamicGlass
    ) -> DecodeResult {
        let decodedVersion = Int(schemaVersion ?? "0") ?? 0
        guard decodedVersion <= currentSchemaVersion else {
            return DecodeResult(
                preferences: defaults.normalized(supportsDynamicGlass: supportsDynamicGlass),
                migratedLegacyColor: false,
                needsRepair: false,
                futureSchema: true
            )
        }

        var value = defaults.normalized(supportsDynamicGlass: supportsDynamicGlass)
        let hasKnownID = paletteID.flatMap(LGPaletteCatalog.palette(id:)) != nil
        let validID = paletteID.flatMap { LGPaletteCatalog.palette(id: $0) }?.id
        let hasStoredID = paletteID.map { !$0.isEmpty } ?? false
        let parsedIntensity = intensity.flatMap(Double.init)

        if let validID {
            value.paletteID = validID
        } else if !hasStoredID {
            value.paletteID = LGPaletteCatalog.migratedID(legacyLightBackground: legacyLightBackground)
        }

        if let parsed = parsedIntensity, parsed.isFinite {
            value.backgroundIntensity = parsed
        }
        if let v = glow.flatMap(Double.init), v.isFinite { value.backgroundGlow = v }
        if let v = transparency.flatMap(Double.init), v.isFinite { value.cardTransparency = v }

        // Legacy configs with only `card_transparency` inherit it for `backgroundTransparency` to avoid sudden shifts.
        if let rawBackground = backgroundTransparency?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawBackground.isEmpty {
            if let v = Double(rawBackground), v.isFinite {
                value.backgroundTransparency = v
            }
        } else {
            value.backgroundTransparency = value.cardTransparency
        }
        if let v = softness.flatMap(Double.init), v.isFinite { value.colorSoftness = v }
        value.backgroundMotion = motion == "1" || motion?.lowercased() == "true"

        var glassNeedsRepair = false
        if let rawGlass = dynamicGlass?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !rawGlass.isEmpty {
            switch rawGlass {
            case "1", "true":
                value.dynamicGlass = supportsDynamicGlass
            case "0", "false":
                value.dynamicGlass = false
            default:
                value.dynamicGlass = supportsDynamicGlass
                glassNeedsRepair = true
            }
        } else {
            value.dynamicGlass = supportsDynamicGlass
        }

        var futureOverrideSchema = false
        var invalidOverrides = false
        if let overrides, !overrides.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let data = overrides.data(using: .utf8) {
                if let document = try? JSONDecoder().decode(LGThemeOverridesDocument.self, from: data) {
                    if document.version > 1 {
                        futureOverrideSchema = true
                    } else {
                        value.overrides = document.themes
                    }
                } else if let decoded = try? JSONDecoder().decode([String: [String: [String: String]]].self, from: data) {
                    value.overrides = decoded
                } else {
                    invalidOverrides = true
                }
            } else {
                invalidOverrides = true
            }
        }

        let migratedLegacyColor = !hasStoredID && legacyLightBackground.flatMap(LGColor.init(hex:)) != nil
        let invalidSchema = schemaVersion.map { Int($0) == nil } ?? false
        let intensityNeedsRepair = intensity != nil && (
            parsedIntensity?.isFinite != true
                || (parsedIntensity.map { $0 < 0.2 || $0 > 0.8 } ?? true)
        )
        let needsRepair = invalidSchema
            || (hasStoredID && !hasKnownID)
            || intensityNeedsRepair
            || glassNeedsRepair
            || invalidOverrides

        return DecodeResult(
            preferences: value.normalized(supportsDynamicGlass: supportsDynamicGlass),
            migratedLegacyColor: migratedLegacyColor,
            needsRepair: needsRepair,
            futureSchema: futureOverrideSchema
        )
    }
}

/// Versioned envelope for theme override JSON payloads.
public struct LGThemeOverridesDocument: Codable, Equatable, Sendable {
    public let version: Int
    public let themes: [String: [String: [String: String]]]

    public init(version: Int = 1, themes: [String: [String: [String: String]]]) {
        self.version = version
        self.themes = themes
    }
}

/// Combined appearance mode and visual preferences managed as one editable selection.
public struct LGAppearanceSelection: Codable, Equatable, Sendable {
    public var mode: LGAppearanceMode
    public var preferences: LGAppearancePreferences

    public init(mode: LGAppearanceMode = .system, preferences: LGAppearancePreferences = .defaults) {
        self.mode = mode
        self.preferences = preferences
    }

    public static let defaults = LGAppearanceSelection()
}
