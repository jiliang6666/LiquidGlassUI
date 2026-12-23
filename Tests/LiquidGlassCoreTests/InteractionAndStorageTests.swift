import Foundation
import Testing
@testable import LiquidGlassCore

struct InteractionAndStorageTests {
    @Test("Pointer hover and click focus do not trigger keyboard focus rings")
    func pointerVsKeyboardFocus() {
        var state = LGInteractionState()
        state.hovered = true
        state.focused = true
        #expect(state.isHovered)
        #expect(!state.showsFocus)

        state.focusVisible = true
        #expect(state.showsFocus)

        state.focusVisible = false
        #expect(!state.showsFocus)
    }

    @Test("Disabled controls suppress hover, press, focus, and lift feedback", arguments: 0..<8)
    func disabledSuppressesFeedback(rawState: Int) {
        let state = LGInteractionState(
            isEnabled: false,
            hovered: rawState & 1 != 0,
            pressed: rawState & 2 != 0,
            focused: rawState & 4 != 0,
            focusVisible: true
        )
        #expect(!state.isHovered)
        #expect(!state.isPressed)
        #expect(!state.showsFocus)
        #expect(LGCardFloatMetrics.lift(isFocused: state.showsFocus, isHovered: state.isHovered, allowsFloat: true, reduceMotion: false) == 0)
    }

    @Test("Reduce motion keeps card float scale at 1 and lift at 0")
    func reduceMotionDisablesFloat() {
        #expect(LGCardFloatMetrics.scale(isFocused: true, isHovered: true, allowsFloat: true, reduceMotion: true) == 1)
        #expect(LGCardFloatMetrics.lift(isFocused: true, isHovered: true, allowsFloat: true, reduceMotion: true) == 0)
        #expect(LGCardFloatMetrics.scale(isFocused: true, isHovered: false, allowsFloat: true, reduceMotion: false) == 1.03)
        #expect(LGCardFloatMetrics.lift(isFocused: false, isHovered: true, allowsFloat: true, reduceMotion: false) == -2)
    }

    @Test("Card focus policy covers all input gating combinations", arguments: 0..<16)
    func cardFocusPolicyMatrix(rawState: Int) {
        let enabled = rawState & 1 != 0
        let hovered = rawState & 2 != 0
        let scrolling = rawState & 4 != 0
        let keyboard = rawState & 8 != 0
        let policy = LGCardFocusPolicy(
            isEnabled: enabled,
            pointerHovered: hovered,
            pointerScrolling: scrolling,
            keyboardNavigation: keyboard
        )
        #expect(policy.loadsInteractiveContent == (enabled && (keyboard || (hovered && !scrolling))))
        #expect(policy.showsHoverFeedback == (enabled && hovered && !scrolling))
    }

    @MainActor
    @Test("Hover dwell activates after delay and cancels immediately on exit or scroll")
    func hoverDwellBehavior() async {
        var pendingContinuations: [CheckedContinuation<Void, Error>] = []
        let dwell = LGHoverDwell { _ in
            try await withCheckedThrowingContinuation { continuation in
                pendingContinuations.append(continuation)
            }
        }

        dwell.update(pointerInside: true, isEnabled: true, isScrolling: false)
        await Task.yield()
        #expect(!dwell.isHovered)
        #expect(pendingContinuations.count == 1)

        // Cancel before delay completes by leaving
        dwell.update(pointerInside: false, isEnabled: true, isScrolling: false)
        pendingContinuations.removeFirst().resume(throwing: CancellationError())
        await Task.yield()
        #expect(!dwell.isHovered)

        // Now complete normally
        dwell.update(pointerInside: true, isEnabled: true, isScrolling: false)
        await Task.yield()
        #expect(pendingContinuations.count == 1)
        pendingContinuations.removeFirst().resume()
        await Task.yield()
        await Task.yield()
        #expect(dwell.isHovered)

        // Scrolling resets immediately
        dwell.update(pointerInside: true, isEnabled: true, isScrolling: true)
        #expect(!dwell.isHovered)
    }

    @Test("InMemory and UserDefaults storages round-trip selections accurately")
    func memoryAndDefaultsStorage() throws {
        let sample = LGAppearanceSelection(
            mode: .dark,
            preferences: LGAppearancePreferences(
                paletteID: "songfeng",
                backgroundIntensity: 0.65,
                backgroundMotion: false,
                dynamicGlass: true,
                backgroundGlow: 0.8,
                backgroundTransparency: 0.4,
                cardTransparency: 0.6,
                colorSoftness: 0.35
            )
        )

        let memory = InMemoryAppearanceStorage()
        try memory.save(sample)
        #expect(try memory.load().selection == sample)

        let suiteName = "liquidglass.test.\(UUID().uuidString)"
        defer { UserDefaults.standard.removePersistentDomain(forName: suiteName) }
        let defaultsStorage = UserDefaultsAppearanceStorage(suiteName: suiteName, supportsDynamicGlass: true)
        try defaultsStorage.save(sample)
        #expect(try defaultsStorage.load().selection == sample)
    }

    @Test("JSON file storage handles missing, valid, future-schema, and corrupted files safely")
    func jsonFileStorageLifecycle() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("lg-storage-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("appearance.json")
        let storage = JSONFileAppearanceStorage(fileURL: fileURL, supportsDynamicGlass: true)

        // Missing file returns defaults
        let initial = try storage.load()
        #expect(initial.selection.preferences.paletteID == LGPaletteCatalog.defaultID)
        #expect(!initial.futureSchema)

        // Valid write/read round-trip
        let saved = LGAppearanceSelection(mode: .light, preferences: LGAppearancePreferences(paletteID: "bixiu"))
        try storage.save(saved)
        #expect(try storage.load().selection == saved)

        // Future schema is protected
        let futurePayload = #"{"mode":"dark","preferences":{"schemaVersion":99,"paletteID":"bixiu"}}"#
        try Data(futurePayload.utf8).write(to: fileURL)
        let futureLoaded = try storage.load()
        #expect(futureLoaded.futureSchema)

        // Corrupted file throws instead of silently wiping data
        try Data("{corrupted".utf8).write(to: fileURL)
        #expect(throws: LGAppearanceStorageError.self) {
            _ = try storage.load()
        }
    }
}

struct RowRoleTests {
    @Test("Row role leaves hover painting to the row and never draws hover borders")
    func rowRoleDefersHoverFill() {
        #expect(LGInteractionRole.row.hoverFillOpacity == 0)
        #expect(LGInteractionRole.row.hoverLineWidth == 0)
        #expect(LGInteractionRole.row.focusFillOpacity > 0)
        #expect(LGInteractionRole.button.hoverFillOpacity > 0)
    }
}
