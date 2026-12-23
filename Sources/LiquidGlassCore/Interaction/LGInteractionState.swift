import Foundation

/// Four distinct interactive control roles preventing hover, selection, and focus from looking identical.
public enum LGInteractionRole: CaseIterable, Sendable {
    case tab
    case feature
    case button
    case card
    /// List/menu rows and field triggers that paint their own instant hover surface.
    case row

    /// Subtle tint opacity used for keyboard focus (cards default to whole-card lift instead).
    public var focusFillOpacity: Double {
        switch self {
        case .tab, .feature: 0
        case .button, .row: 0.13
        case .card: 0.16
        }
    }

    /// Hover stroke width; buttons omit hover borders so hover is never confused with a focus ring.
    public var hoverLineWidth: Double {
        switch self {
        case .tab, .feature, .button, .row: 0
        case .card: 1.25
        }
    }

    /// Hover background opacity; cards keep artwork unobstructed.
    public var hoverFillOpacity: Double {
        switch self {
        case .tab, .feature: 0.45
        case .button: 0.55
        case .card, .row: 0
        }
    }
}

/// Gated interaction state ensuring disabled controls and pointer clicks do not leave stale visual rings.
public struct LGInteractionState: Equatable, Sendable {
    public var isEnabled: Bool
    public var hovered: Bool
    public var pressed: Bool
    public var focused: Bool
    public var focusVisible: Bool

    public init(
        isEnabled: Bool = true,
        hovered: Bool = false,
        pressed: Bool = false,
        focused: Bool = false,
        focusVisible: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.hovered = hovered
        self.pressed = pressed
        self.focused = focused
        self.focusVisible = focusVisible
    }

    public var isHovered: Bool { isEnabled && hovered }
    public var isPressed: Bool { isEnabled && pressed }
    public var showsFocus: Bool { isEnabled && focused && focusVisible }
}

/// Pure numeric metrics driving whole-card hover and keyboard-focus lift feedback.
public enum LGCardFloatMetrics {
    public static func scale(
        isFocused: Bool,
        isHovered: Bool,
        allowsFloat: Bool,
        reduceMotion: Bool
    ) -> Double {
        guard allowsFloat, !reduceMotion else { return 1 }
        if isFocused { return 1.03 }
        return isHovered ? 1.02 : 1
    }

    public static func lift(
        isFocused: Bool,
        isHovered: Bool,
        allowsFloat: Bool,
        reduceMotion: Bool
    ) -> Double {
        guard allowsFloat, !reduceMotion else { return 0 }
        if isFocused { return -3 }
        return isHovered ? -2 : 0
    }

    public static func shadowOpacity(
        isFocused: Bool,
        isHovered: Bool,
        allowsFloat: Bool
    ) -> Double {
        guard allowsFloat else { return 0 }
        if isFocused { return 0.26 }
        return isHovered ? 0.16 : 0
    }

    public static func glowOpacity(
        isFocused: Bool,
        isHovered: Bool,
        allowsFloat: Bool
    ) -> Double {
        guard allowsFloat else { return 0 }
        if isFocused { return 0.38 }
        return isHovered ? 0.24 : 0
    }
}
