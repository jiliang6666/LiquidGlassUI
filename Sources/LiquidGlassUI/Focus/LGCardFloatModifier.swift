import LiquidGlassCore
import SwiftUI

/// Unified whole-card hover and keyboard-focus lift feedback with theme-tinted ambient glow.
public struct LGCardFloatModifier: ViewModifier {
    public let isFocused: Bool
    public let isHovered: Bool
    public var allowsFloat: Bool

    @State private var cardSize: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(isFocused: Bool, isHovered: Bool, allowsFloat: Bool = true) {
        self.isFocused = isFocused
        self.isHovered = isHovered
        self.allowsFloat = allowsFloat
    }

    private func resolvedAnimation(isFocus: Bool) -> Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        let base: Animation = switch config.motion {
        case .instant: .linear(duration: 0.001)
        case .snappy: isFocus ? LGMotion.easeOut(0.16) : LG.Motion.hover
        case .smooth: isFocus ? LG.Motion.selection : LG.Motion.hover
        case .bouncy: isFocus ? LGMotion.gestureSpring : LGMotion.bouncy
        }
        return scale == 1 ? base : base.speed(1 / scale)
    }

    @ViewBuilder
    public func body(content: Content) -> some View {
        if !allowsFloat {
            content
        } else {
            let rawScale = LGCardFloatMetrics.scale(
                isFocused: isFocused,
                isHovered: isHovered,
                allowsFloat: allowsFloat,
                reduceMotion: reduceMotion
            )
            // Cap horizontal expansion (~3pt per side) so wide cards never clip against grid edges.
            let scale: Double = {
                guard rawScale > 1, cardSize.width > 1 else { return rawScale }
                let maxSafeScale = 1.0 + 6.0 / Double(cardSize.width)
                return min(rawScale, maxSafeScale)
            }()
            let lift = LGCardFloatMetrics.lift(
                isFocused: isFocused,
                isHovered: isHovered,
                allowsFloat: allowsFloat,
                reduceMotion: reduceMotion
            )
            let isElevated = isFocused || isHovered
            let shadowOpacity = isElevated
                ? LGCardFloatMetrics.shadowOpacity(
                    isFocused: isFocused,
                    isHovered: isHovered,
                    allowsFloat: allowsFloat
                ) * config.shadowIntensity
                : 0
            let glowOpacity = isElevated
                ? LGCardFloatMetrics.glowOpacity(
                    isFocused: isFocused,
                    isHovered: isHovered,
                    allowsFloat: allowsFloat
                ) * config.shadowIntensity
                : 0

            content
                .onGeometryChange(for: CGSize.self) { $0.size } action: { newSize in
                    if abs(cardSize.width - newSize.width) > 1 || abs(cardSize.height - newSize.height) > 1 {
                        cardSize = newSize
                    }
                }
                .scaleEffect(scale)
                .shadow(
                    color: isElevated ? .black.opacity(shadowOpacity) : .clear,
                    radius: isElevated ? (isFocused ? 14 : 10) : 0,
                    y: isElevated ? (isFocused ? 6 : 4) : 0
                )
                .shadow(
                    color: isElevated ? theme.accent.opacity(glowOpacity) : .clear,
                    radius: isElevated ? (isFocused ? 16 : 12) : 0,
                    y: 0
                )
                .offset(y: lift)
                .zIndex(isElevated ? 2 : 0)
                .animation(resolvedAnimation(isFocus: false), value: isHovered)
                .animation(resolvedAnimation(isFocus: true), value: isFocused)
        }
    }
}

public extension View {
    func lgCardFloat(isFocused: Bool, isHovered: Bool, allowsFloat: Bool = true) -> some View {
        modifier(LGCardFloatModifier(isFocused: isFocused, isHovered: isHovered, allowsFloat: allowsFloat))
    }
}
