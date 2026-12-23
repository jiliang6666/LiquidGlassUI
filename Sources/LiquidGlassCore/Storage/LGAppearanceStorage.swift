import Foundation

/// Status returned when loading persisted appearance preferences.
public struct LGAppearanceLoadResult: Equatable, Sendable {
    public let selection: LGAppearanceSelection
    public let migratedLegacyColor: Bool
    public let needsRepair: Bool
    public let futureSchema: Bool
    public let warningMessage: String?

    public init(
        selection: LGAppearanceSelection,
        migratedLegacyColor: Bool = false,
        needsRepair: Bool = false,
        futureSchema: Bool = false,
        warningMessage: String? = nil
    ) {
        self.selection = selection
        self.migratedLegacyColor = migratedLegacyColor
        self.needsRepair = needsRepair
        self.futureSchema = futureSchema
        self.warningMessage = warningMessage
    }
}

/// Errors thrown by built-in appearance storages when persisting or decoding fails.
public enum LGAppearanceStorageError: Error, LocalizedError, Sendable {
    case corruptedData(String)
    case futureSchema(version: Int)

    public var errorDescription: String? {
        switch self {
        case .corruptedData(let reason):
            return "Appearance data is corrupted: \(reason)"
        case .futureSchema(let version):
            return "Appearance data schema v\(version) is newer than supported v\(LGAppearancePreferences.currentSchemaVersion)."
        }
    }
}

/// Pluggable persistence boundary so host apps can use UserDefaults, JSON files, SQLite, or CloudKit.
public protocol LGAppearanceStorage: Sendable {
    func load() throws -> LGAppearanceLoadResult
    func save(_ selection: LGAppearanceSelection) throws
}

/// Thread-safe in-memory storage suitable for previews, demos, and unit tests.
public final class InMemoryAppearanceStorage: LGAppearanceStorage, @unchecked Sendable {
    // Synchronizes access to `selection` across threads.
    private let lock = NSLock()
    private var selection: LGAppearanceSelection

    public init(initial: LGAppearanceSelection = .defaults) {
        self.selection = initial
    }

    public func load() throws -> LGAppearanceLoadResult {
        lock.lock()
        defer { lock.unlock() }
        return LGAppearanceLoadResult(selection: selection)
    }

    public func save(_ selection: LGAppearanceSelection) throws {
        lock.lock()
        defer { lock.unlock() }
        self.selection = selection
    }
}

/// Persists appearance JSON inside `UserDefaults` using atomic key replacement.
public struct UserDefaultsAppearanceStorage: LGAppearanceStorage, Sendable {
    public let suiteName: String?
    public let key: String
    public let supportsDynamicGlass: Bool

    public init(
        suiteName: String? = nil,
        key: String = "liquid_glass.appearance",
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass
    ) {
        self.suiteName = suiteName
        self.key = key
        self.supportsDynamicGlass = supportsDynamicGlass
    }

    public func load() throws -> LGAppearanceLoadResult {
        guard let defaults = resolveDefaults(), let data = defaults.data(forKey: key) else {
            return LGAppearanceLoadResult(
                selection: LGAppearanceSelection(
                    mode: .system,
                    preferences: LGAppearancePreferences.defaults.normalized(supportsDynamicGlass: supportsDynamicGlass)
                )
            )
        }
        return try LGAppearanceDocumentCodec.decode(data, supportsDynamicGlass: supportsDynamicGlass)
    }

    public func save(_ selection: LGAppearanceSelection) throws {
        guard let defaults = resolveDefaults() else { return }
        let normalized = LGAppearanceSelection(
            mode: selection.mode,
            preferences: selection.preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        )
        let data = try LGAppearanceDocumentCodec.encode(normalized)
        defaults.set(data, forKey: key)
    }

    private func resolveDefaults() -> UserDefaults? {
        if let suiteName {
            return UserDefaults(suiteName: suiteName)
        }
        return .standard
    }
}

/// Persists appearance JSON to disk via atomic temp-file replacement and preserves corrupted files.
public struct JSONFileAppearanceStorage: LGAppearanceStorage, Sendable {
    public let fileURL: URL
    public let supportsDynamicGlass: Bool

    public init(
        fileURL: URL,
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass
    ) {
        self.fileURL = fileURL
        self.supportsDynamicGlass = supportsDynamicGlass
    }

    public func load() throws -> LGAppearanceLoadResult {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return LGAppearanceLoadResult(
                selection: LGAppearanceSelection(
                    mode: .system,
                    preferences: LGAppearancePreferences.defaults.normalized(supportsDynamicGlass: supportsDynamicGlass)
                )
            )
        }
        let data = try Data(contentsOf: fileURL)
        return try LGAppearanceDocumentCodec.decode(data, supportsDynamicGlass: supportsDynamicGlass)
    }

    public func save(_ selection: LGAppearanceSelection) throws {
        let manager = FileManager.default
        let directory = fileURL.deletingLastPathComponent()
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let normalized = LGAppearanceSelection(
            mode: selection.mode,
            preferences: selection.preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        )
        let data = try LGAppearanceDocumentCodec.encode(normalized)
        try data.write(to: fileURL, options: [.atomic])
    }
}

enum LGAppearanceDocumentCodec {
    private struct VersionProbe: Decodable {
        let preferences: PreferencesVersion?
        struct PreferencesVersion: Decodable {
            let schemaVersion: Int?
        }
    }

    static func encode(_ selection: LGAppearanceSelection) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(selection)
    }

    static func decode(
        _ data: Data,
        supportsDynamicGlass: Bool
    ) throws -> LGAppearanceLoadResult {
        if let probe = try? JSONDecoder().decode(VersionProbe.self, from: data),
           let version = probe.preferences?.schemaVersion,
           version > LGAppearancePreferences.currentSchemaVersion {
            return LGAppearanceLoadResult(
                selection: LGAppearanceSelection(
                    mode: .system,
                    preferences: LGAppearancePreferences.defaults.normalized(supportsDynamicGlass: supportsDynamicGlass)
                ),
                futureSchema: true,
                warningMessage: LGAppearanceStorageError.futureSchema(version: version).localizedDescription
            )
        }

        guard let decoded = try? JSONDecoder().decode(LGAppearanceSelection.self, from: data) else {
            throw LGAppearanceStorageError.corruptedData("Invalid JSON structure")
        }

        let normalizedPrefs = decoded.preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        let needsRepair = normalizedPrefs != decoded.preferences
        return LGAppearanceLoadResult(
            selection: LGAppearanceSelection(mode: decoded.mode, preferences: normalizedPrefs),
            needsRepair: needsRepair
        )
    }
}
