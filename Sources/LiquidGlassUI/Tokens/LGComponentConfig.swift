import LiquidGlassCore
import SwiftUI

/// Global and subtree-level customization knobs letting any app tailor LiquidGlassUI's personality.
public struct LGComponentConfig: Equatable, Sendable {
    public enum Density: String, CaseIterable, Sendable {
        case compact
        case regular
        case spacious

        public var scale: CGFloat {
            switch self {
            case .compact: 0.85
            case .regular: 1.0
            case .spacious: 1.18
            }
        }
    }

    public enum CornerPreset: String, CaseIterable, Sendable {
        case sharp
        case standard
        case soft
        case pill

        public var multiplier: CGFloat {
            switch self {
            case .sharp: 0.45
            case .standard: 1.0
            case .soft: 1.35
            case .pill: 2.0
            }
        }
    }

    public enum MotionPreset: String, CaseIterable, Sendable {
        case instant
        case snappy
        case smooth
        case bouncy

        public var response: Double {
            switch self {
            case .instant: 0.001
            case .snappy: 0.16
            case .smooth: 0.28
            case .bouncy: 0.36
            }
        }

        public var damping: Double {
            switch self {
            case .instant: 1.0
            case .snappy: 0.90
            case .smooth: 0.86
            case .bouncy: 0.66
            }
        }

        public var animation: Animation {
            switch self {
            case .instant: .linear(duration: 0.001)
            case .snappy: LGMotion.easeOut(0.16)
            case .smooth: LGMotion.drawerCurve(0.24)
            case .bouncy: LGMotion.gestureSpring
            }
        }
    }

    public enum ScrollbarVisibility: String, CaseIterable, Sendable {
        case auto
        case always
        case hidden
    }

    public var density: Density
    public var corners: CornerPreset
    public var motion: MotionPreset
    public var fontDesign: Font.Design
    public var fontScale: CGFloat
    public var borderWidthScale: CGFloat
    public var shadowIntensity: Double
    public var scrollbarVisibility: ScrollbarVisibility
    public var scrollbarTint: Color?
    public var customCardRadius: CGFloat?

    public init(
        density: Density = .regular,
        corners: CornerPreset = .standard,
        motion: MotionPreset = .smooth,
        fontDesign: Font.Design = .default,
        fontScale: CGFloat = 1.0,
        borderWidthScale: CGFloat = 1.0,
        shadowIntensity: Double = 1.0,
        scrollbarVisibility: ScrollbarVisibility = .auto,
        scrollbarTint: Color? = nil,
        customCardRadius: CGFloat? = nil
    ) {
        self.density = density
        self.corners = corners
        self.motion = motion
        self.fontDesign = fontDesign
        self.fontScale = max(0.8, min(1.4, fontScale))
        self.borderWidthScale = max(0, min(3.0, borderWidthScale))
        self.shadowIntensity = max(0, min(2.0, shadowIntensity))
        self.scrollbarVisibility = scrollbarVisibility
        self.scrollbarTint = scrollbarTint
        self.customCardRadius = customCardRadius
    }

    public static let `default` = LGComponentConfig()

    public func scaledRadius(_ base: CGFloat) -> CGFloat {
        if corners == .pill {
            return min(999, base * corners.multiplier)
        }
        return max(2, base * corners.multiplier)
    }

    public func scaledSpace(_ base: CGFloat) -> CGFloat {
        base * density.scale
    }

    public func scaledFont(_ base: CGFloat) -> CGFloat {
        base * fontScale
    }

    public func borderWidth(_ base: CGFloat) -> CGFloat {
        base * borderWidthScale
    }
}

private struct LGComponentConfigKey: EnvironmentKey {
    static let defaultValue = LGComponentConfig.default
}

public extension EnvironmentValues {
    var lgComponentConfig: LGComponentConfig {
        get { self[LGComponentConfigKey.self] }
        set { self[LGComponentConfigKey.self] = newValue }
    }
}

public extension View {
    /// Customizes density, corners, typography, motion, borders, shadows, and scrollbars for a subtree.
    func lgComponentConfig(_ config: LGComponentConfig) -> some View {
        environment(\.lgComponentConfig, config)
    }

    /// Updates specific fields of the inherited `LGComponentConfig`.
    func lgCustomize(_ update: @escaping (inout LGComponentConfig) -> Void) -> some View {
        modifier(LGCustomizeConfigModifier(update: update))
    }
}

private struct LGCustomizeConfigModifier: ViewModifier {
    let update: (inout LGComponentConfig) -> Void
    @Environment(\.lgComponentConfig) private var current

    func body(content: Content) -> some View {
        var next = current
        update(&next)
        return content.environment(\.lgComponentConfig, next)
    }
}
