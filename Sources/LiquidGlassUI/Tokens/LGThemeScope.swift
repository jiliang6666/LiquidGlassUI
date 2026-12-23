import LiquidGlassCore
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

private struct LGThemeTokensKey: EnvironmentKey {
    static let defaultValue = LGThemeTokens.fallback
}

private struct LGBackgroundGlowKey: EnvironmentKey {
    static let defaultValue = LGAppearancePreferences.defaultAdjustment
}

public extension EnvironmentValues {
    var lgThemeTokens: LGThemeTokens {
        get { self[LGThemeTokensKey.self] }
        set { self[LGThemeTokensKey.self] = newValue }
    }

    /// Separate environment channel so dragging the glow slider only updates the background canvas.
    var lgBackgroundGlow: Double {
        get { self[LGBackgroundGlowKey.self] }
        set { self[LGBackgroundGlowKey.self] = newValue }
    }
}

/// Injects resolved `LGThemeTokens`, glow level, tint color, and preferred color scheme.
public struct LGThemeScope: ViewModifier {
    let store: LGAppearanceStore
    @Environment(\.colorScheme) private var colorScheme
    #if canImport(AppKit)
    @State private var increaseContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    #elseif canImport(UIKit)
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif

    public init(store: LGAppearanceStore) {
        self.store = store
    }

    private var effectiveColorScheme: ColorScheme {
        switch store.active.mode {
        case .system: colorScheme
        case .light: .light
        case .dark: .dark
        }
    }

    private var resolvedIncreaseContrast: Bool {
        #if canImport(AppKit)
        increaseContrast
        #elseif canImport(UIKit)
        colorSchemeContrast == .increased
        #else
        false
        #endif
    }

    public func body(content: Content) -> some View {
        let tokens = store.tokens(
            isDark: effectiveColorScheme == .dark,
            increaseContrast: resolvedIncreaseContrast
        )
        let preferredScheme: ColorScheme? = switch store.active.mode {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
        content
            .environment(\.lgThemeTokens, tokens)
            .environment(\.lgBackgroundGlow, store.active.preferences.backgroundGlow)
            .tint(tokens.accent)
            .preferredColorScheme(preferredScheme)
            #if canImport(AppKit)
            .onReceive(
                NSWorkspace.shared.notificationCenter.publisher(
                    for: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification
                )
            ) { _ in
                increaseContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
            }
            #endif
    }
}

public extension View {
    func lgThemeScope(store: LGAppearanceStore) -> some View {
        modifier(LGThemeScope(store: store))
    }
}
