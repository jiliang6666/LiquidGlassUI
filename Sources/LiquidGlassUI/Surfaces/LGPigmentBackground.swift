import LiquidGlassCore
import SwiftUI

/// Shared flowing pigment canvas rendered behind windows, sheets, and theme previews.
///
/// Uses CoreImage pre-blurred cached textures moved purely by compositor `CALayer` transforms
/// so dragging sliders or resizing windows never re-runs Gaussian blur per frame.
public struct LGPigmentBackground: View {
    public var themeTokens: LGThemeTokens?
    public var fillsSafeArea: Bool
    public var isActive: Bool
    /// Windows, sheets, and popovers may sample behind-window colors on macOS 26+.
    /// Small thumbnails (such as palette cards) should pass `false`.
    public var allowsWindowGlass: Bool

    @Environment(\.lgThemeTokens) private var inheritedTheme
    @Environment(\.lgBackgroundGlow) private var backgroundGlow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme

    public init(
        themeTokens: LGThemeTokens? = nil,
        fillsSafeArea: Bool = true,
        isActive: Bool = true,
        allowsWindowGlass: Bool = true
    ) {
        self.themeTokens = themeTokens
        self.fillsSafeArea = fillsSafeArea
        self.isActive = isActive
        self.allowsWindowGlass = allowsWindowGlass
    }

    private var activeTheme: LGThemeTokens { themeTokens ?? inheritedTheme }
    private var usesWindowGlass: Bool {
        #if os(macOS)
        allowsWindowGlass && activeTheme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        #else
        false
        #endif
    }

    /// Backdrop fill opacity behind tinted wash layers (light `0.46 -> 0.06`, dark `0.90 -> 0.60`).
    ///
    /// Dark mode retains a deeper floor so translucent windows over bright desktops keep obsidian depth
    /// and strong foreground contrast even near maximum transparency.
    public static func glassBaseAlpha(backgroundTransparency: Double, isDark: Bool) -> Double {
        let clamped = LGAppearancePreferences.clampedAdjustment(backgroundTransparency)
        return isDark ? (0.90 - 0.30 * clamped) : (0.46 - 0.40 * clamped)
    }

    public var body: some View {
        Group {
            if fillsSafeArea {
                canvas.ignoresSafeArea()
            } else {
                canvas
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let textureAlphaBoost = 1.5

    private var glow: Double {
        backgroundGlow.isFinite ? min(max(backgroundGlow, 0.2), 1) : LGAppearancePreferences.defaultAdjustment
    }

    private var glowOpacity: Double {
        (0.5 + glow) / Self.textureAlphaBoost
    }

    private var isDark: Bool { scheme == .dark }
    private var moves: Bool { isActive && activeTheme.backgroundMotion && !reduceMotion }

    private var sheen: some View {
        ZStack {
            RadialGradient(
                colors: [
                    .white.opacity((isDark ? (usesWindowGlass ? 0.05 : 0.02) : (usesWindowGlass ? 0.16 : 0.09)) * glow * 2),
                    .clear,
                ],
                center: .topLeading,
                startRadius: 0,
                endRadius: 520
            )
            RadialGradient(
                colors: [
                    activeTheme.pigmentSecondary.opacity((isDark ? 0.10 : 0.12) * glow * 2 * (usesWindowGlass ? 0.65 : 1)),
                    .clear,
                ],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 620
            )
        }
        .blendMode(isDark ? .screen : .plusLighter)
    }

    private var canvas: some View {
        let clampedTransparency = LGAppearancePreferences.clampedAdjustment(activeTheme.backgroundTransparency)
        let baseAlpha = usesWindowGlass
            ? Self.glassBaseAlpha(backgroundTransparency: clampedTransparency, isDark: isDark)
            : 1.0
        let washScale = usesWindowGlass
            ? (isDark ? (0.76 * (1 - 0.35 * clampedTransparency)) : (0.45 * (1 - 0.55 * clampedTransparency)))
            : 1.0
        let alphas = [activeTheme.primaryAlpha, activeTheme.secondaryAlpha, activeTheme.companionAlpha]
            .map { (moves ? min($0 * 1.9, 0.55) : $0) * Self.textureAlphaBoost * washScale }
        let animates = isActive && activeTheme.backgroundMotion && !reduceMotion && scenePhase == .active

        return ZStack {
            #if os(macOS)
            if usesWindowGlass {
                LGWindowBackdropGlass(isDark: isDark)
            }
            LGPigmentCanvasMacOS(
                base: activeTheme.windowBase.opacity(baseAlpha),
                colors: [activeTheme.pigmentPrimary, activeTheme.pigmentSecondary, activeTheme.pigmentCompanion],
                alphas: alphas,
                showsPigment: !reduceTransparency,
                animates: animates,
                glowOpacity: glowOpacity
            )
            #elseif os(iOS)
            LGPigmentCanvasIOS(
                base: activeTheme.windowBase,
                colors: [activeTheme.pigmentPrimary, activeTheme.pigmentSecondary, activeTheme.pigmentCompanion],
                alphas: alphas,
                showsPigment: !reduceTransparency,
                animates: animates,
                glowOpacity: glowOpacity
            )
            #endif
        }
        .overlay {
            if !reduceTransparency {
                sheen
                LGNoiseOverlay()
            }
        }
    }
}
