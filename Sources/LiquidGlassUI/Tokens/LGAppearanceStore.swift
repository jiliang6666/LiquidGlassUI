import Foundation
import LiquidGlassCore
import Observation

/// Manages committed appearance state, live edit drafts, and pluggable persistence.
@MainActor
@Observable
public final class LGAppearanceStore {
    public private(set) var committed: LGAppearanceSelection = .defaults
    public private(set) var draft: LGAppearanceSelection?
    public private(set) var isLoaded = false
    public private(set) var warningMessage: String?
    public private(set) var blocksSaving = false

    @ObservationIgnored private let storage: any LGAppearanceStorage
    @ObservationIgnored public let customColorDescriptors: [LGCustomColorDescriptor]
    @ObservationIgnored public let supportsDynamicGlass: Bool

    public var active: LGAppearanceSelection { draft ?? committed }

    public init(
        storage: any LGAppearanceStorage = InMemoryAppearanceStorage(),
        customColorDescriptors: [LGCustomColorDescriptor] = [],
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass
    ) {
        self.storage = storage
        self.customColorDescriptors = customColorDescriptors
        self.supportsDynamicGlass = supportsDynamicGlass
        do {
            try reload()
        } catch {
            warningMessage = error.localizedDescription
            blocksSaving = true
        }
    }

    public func beginEditing() {
        guard isLoaded, !blocksSaving else { return }
        draft = committed
    }

    public func updateDraft(_ selection: LGAppearanceSelection) {
        updateDraft(mode: selection.mode, preferences: selection.preferences)
    }

    public func updateDraft(mode: LGAppearanceMode? = nil, preferences: LGAppearancePreferences? = nil) {
        guard isLoaded, !blocksSaving else { return }
        var value = draft ?? committed
        if let mode { value.mode = mode }
        if let preferences {
            value.preferences = preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        }
        draft = value
    }

    /// Commits the active draft to memory and persists it via the injected storage.
    public func commitDraft() throws {
        guard !blocksSaving else { return }
        guard let draft else { return }
        try storage.save(draft)
        committed = draft
        self.draft = nil
        warningMessage = nil
    }

    public func cancelEditing() {
        draft = nil
    }

    public func reload() throws {
        let result = try storage.load()
        committed = LGAppearanceSelection(
            mode: result.selection.mode,
            preferences: result.selection.preferences.normalized(supportsDynamicGlass: supportsDynamicGlass)
        )
        isLoaded = true
        blocksSaving = result.futureSchema
        warningMessage = result.warningMessage
        draft = nil
    }

    public func resolved(isDark: Bool, increaseContrast: Bool = false) -> LGResolvedTheme {
        LGThemeResolver.resolve(
            active.preferences,
            isDark: isDark,
            increaseContrast: increaseContrast,
            supportsDynamicGlass: supportsDynamicGlass,
            customColorDescriptors: customColorDescriptors
        )
    }

    public func tokens(isDark: Bool, increaseContrast: Bool = false) -> LGThemeTokens {
        LGThemeTokens(
            resolved: resolved(isDark: isDark, increaseContrast: increaseContrast),
            backgroundMotion: active.preferences.backgroundMotion,
            dynamicGlass: active.preferences.dynamicGlass,
            supportsDynamicGlass: supportsDynamicGlass
        )
    }
}
