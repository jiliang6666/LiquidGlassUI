import Foundation
import LiquidGlassCore
import LiquidGlassSettings
import LiquidGlassUI
import Testing
#if os(macOS)
import AppKit
#endif

struct LiquidGlassUITests {
    @MainActor
    @Test("Glass base alpha clamps endpoints and non-finite inputs")
    func glassBaseAlphaBounds() {
        #expect(abs(LGPigmentBackground.glassBaseAlpha(backgroundTransparency: 0, isDark: false) - 0.46) < 0.001)
        #expect(abs(LGPigmentBackground.glassBaseAlpha(backgroundTransparency: 1, isDark: false) - 0.06) < 0.001)
        #expect(abs(LGPigmentBackground.glassBaseAlpha(backgroundTransparency: 0, isDark: true) - 0.90) < 0.001)
        #expect(abs(LGPigmentBackground.glassBaseAlpha(backgroundTransparency: 1, isDark: true) - 0.60) < 0.001)
        #expect(
            LGPigmentBackground.glassBaseAlpha(backgroundTransparency: .nan, isDark: false)
                == LGPigmentBackground.glassBaseAlpha(backgroundTransparency: LGAppearancePreferences.defaultAdjustment, isDark: false)
        )
    }

    @MainActor
    @Test("AppearanceStore manages draft, commit, cancel, and custom color descriptors")
    func appearanceStoreTransactions() throws {
        let storage = InMemoryAppearanceStorage()
        let custom = [try #require(LGCustomColorDescriptor(key: "tag.beta", title: "Beta", fallbackHex: "#1F8A80"))]
        let store = LGAppearanceStore(storage: storage, customColorDescriptors: custom, supportsDynamicGlass: true)

        #expect(store.isLoaded)
        store.beginEditing()
        store.updateDraft(mode: .dark, preferences: LGAppearancePreferences(paletteID: "qinglan"))
        #expect(store.active.mode == .dark)
        #expect(store.committed.mode == .system)

        store.cancelEditing()
        #expect(store.active.mode == .system)

        store.beginEditing()
        store.updateDraft(mode: .dark, preferences: LGAppearancePreferences(paletteID: "jiangxue"))
        try store.commitDraft()
        #expect(store.committed.mode == .dark)
        #expect(try storage.load().selection.preferences.paletteID == "jiangxue")
        #expect(store.resolved(isDark: true).customColor(for: "tag.beta") != nil)
    }

    @MainActor
    @Test("Toast manager shows, replaces, and dismisses items cleanly")
    func toastManagerLifecycle() {
        let manager = LGToastManager()
        #expect(manager.current == nil)

        manager.show("Saved", tone: .success, duration: .zero)
        #expect(manager.current?.message == "Saved")
        #expect(manager.current?.tone == .success)

        manager.show("Updated", tone: .warning, actionTitle: "Undo", duration: .zero)
        #expect(manager.current?.message == "Updated")
        #expect(manager.current?.actionTitle == "Undo")

        manager.dismiss()
        #expect(manager.current == nil)
    }

    #if os(macOS)
    @Test("Tooltip layout respects wrapping bounds and adds safety allowance for CJK copy")
    func tooltipLayoutSafety() {
        let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        let short = LGTooltipTextLayout(text: "显示密码", font: font)
        let long = LGTooltipTextLayout(text: "这是一个非常长的中文提示文本，用于验证多行自动换行不会裁切末尾字符。", font: font)
        #expect(!short.isMultiline)
        #expect(long.isMultiline)
        #expect(short.textWidth <= LGTooltipTextLayout.maximumTextWidth)
        #expect(long.textWidth <= LGTooltipTextLayout.maximumTextWidth)
        #expect(long.textHeight > short.textHeight)
        #expect(long.containerSize.width == long.textWidth + LGTooltipTextLayout.horizontalInset * 2)
    }

    @MainActor
    @Test("WindowGlassCoordinator reference counts transparency and restores original state")
    func windowGlassReferenceCounting() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 120),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = true
        window.backgroundColor = .windowBackgroundColor
        let originalColor = window.backgroundColor

        LGWindowGlassCoordinator.shared.retain(window: window)
        #expect(!window.isOpaque)
        #expect(window.backgroundColor == .clear)
        #expect(LGWindowGlassCoordinator.shared.activeRetainCount(for: window) == 1)

        LGWindowGlassCoordinator.shared.retain(window: window)
        #expect(LGWindowGlassCoordinator.shared.activeRetainCount(for: window) == 2)

        LGWindowGlassCoordinator.shared.release(window: window)
        #expect(!window.isOpaque)
        #expect(LGWindowGlassCoordinator.shared.activeRetainCount(for: window) == 1)

        LGWindowGlassCoordinator.shared.release(window: window)
        #expect(window.isOpaque)
        #expect(window.backgroundColor == originalColor)
        #expect(LGWindowGlassCoordinator.shared.activeRetainCount(for: window) == 0)
    }

    @MainActor
    @Test("FocusVisibilityModel stop cleanly resets transient state")
    func focusVisibilityStopResetsState() {
        LGFocusVisibilityModel.shared.start()
        LGFocusVisibilityModel.shared.stop()
        #expect(!LGFocusVisibilityModel.shared.visible)
        #expect(!LGFocusVisibilityModel.shared.pointerScrolling)
    }
    #endif

    @MainActor
    @Test("Prominent fallback button foreground keeps WCAG AA contrast across all palettes")
    func prominentFallbackForegroundContrast() {
        for palette in LGPaletteCatalog.all {
            let prefs = LGAppearancePreferences(paletteID: palette.id, dynamicGlass: false)
            for isDark in [false, true] {
                let resolved = LGThemeResolver.resolve(prefs, isDark: isDark, supportsDynamicGlass: false)
                let tokens = LGThemeTokens(resolved: resolved, backgroundMotion: false, dynamicGlass: false)
                let fg = LGButtonGlassSurface.prominentFallbackForegroundColor(
                    tint: nil,
                    theme: tokens,
                    reduceTransparency: false
                )
                let backdrop = resolved.accent.mixed(with: resolved.windowBase, amount: 0.06)
                #expect(fg.contrastRatio(with: backdrop) >= 4.5, "\(palette.id) dark=\(isDark)")
            }
        }
    }
}
