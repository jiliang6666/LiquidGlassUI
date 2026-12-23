import LiquidGlassCore
import SwiftUI

/// Unified whole-card hover and keyboard-focus lift feedback with theme-tinted ambient glow.
public struct LGCardFloatModifier: ViewModifier {
    public let isFocused: Bool
    public let isHovered: Bool
    public var allowsFloat: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgThemeTokens) private var theme

    public init(isFocused: Bool, isHovered: Bool, allowsFloat: Bool = true) {
        self.isFocused = isFocused
        self.isHovered = isHovered
        self.allowsFloat = allowsFloat
    }

    public func body(content: Content) -> some View {
        let scale = LGCardFloatMetrics.scale(
            isFocused: isFocused,
            isHovered: isHovered,
            allowsFloat: allowsFloat,
            reduceMotion: reduceMotion
        )
        let lift = LGCardFloatMetrics.lift(
            isFocused: isFocused,
            isHovered: isHovered,
            allowsFloat: allowsFloat,
            reduceMotion: reduceMotion
        )
        let shadowOpacity = LGCardFloatMetrics.shadowOpacity(
            isFocused: isFocused,
            isHovered: isHovered,
            allowsFloat: allowsFloat
        )
        let glowOpacity = LGCardFloatMetrics.glowOpacity(
            isFocused: isFocused,
            isHovered: isHovered,
            allowsFloat: allowsFloat
        )

        content
            .scaleEffect(scale)
            .shadow(color: .black.opacity(shadowOpacity), radius: isFocused ? 14 : 10, y: isFocused ? 6 : 4)
            .shadow(color: theme.accent.opacity(glowOpacity), radius: isFocused ? 16 : 12, y: 0)
            .offset(y: lift)
            .animation(reduceMotion ? nil : LG.Motion.hover, value: isHovered)
            .animation(reduceMotion ? nil : LG.Motion.selection, value: isFocused)
    }
}

public extension View {
    func lgCardFloat(isFocused: Bool, isHovered: Bool, allowsFloat: Bool = true) -> some View {
        modifier(LGCardFloatModifier(isFocused: isFocused, isHovered: isHovered, allowsFloat: allowsFloat))
    }
}
