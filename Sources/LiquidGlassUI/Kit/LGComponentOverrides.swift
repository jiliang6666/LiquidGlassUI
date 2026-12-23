import LiquidGlassCore
import SwiftUI

/// Subtree-level component customization overrides inherited and merged through the SwiftUI environment.
///
/// Any `nil` property falls through to the nearest ancestor override or the component's own default,
/// allowing nested subtrees to specialize individual attributes (such as `tint` or `controlSize`)
/// without clobbering parent overrides.
public struct LGComponentOverrides: Equatable, Sendable {
    public var controlSize: LGControlSize?
    public var controlHeight: CGFloat?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var contentInsets: EdgeInsets?
    public var glassElevation: Bool?
    public var animationScale: Double?

    public init(
        controlSize: LGControlSize? = nil,
        controlHeight: CGFloat? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        contentInsets: EdgeInsets? = nil,
        glassElevation: Bool? = nil,
        animationScale: Double? = nil
    ) {
        self.controlSize = controlSize
        self.controlHeight = controlHeight
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.contentInsets = contentInsets
        self.glassElevation = glassElevation
        self.animationScale = animationScale
    }

    public static let empty = LGComponentOverrides()

    /// Returns a merged override set where non-nil values on `self` take precedence over `parent`.
    public func merged(over parent: LGComponentOverrides) -> LGComponentOverrides {
        LGComponentOverrides(
            controlSize: controlSize ?? parent.controlSize,
            controlHeight: controlHeight ?? parent.controlHeight,
            tint: tint ?? parent.tint,
            cornerRadius: cornerRadius ?? parent.cornerRadius,
            contentInsets: contentInsets ?? parent.contentInsets,
            glassElevation: glassElevation ?? parent.glassElevation,
            animationScale: animationScale ?? parent.animationScale
        )
    }

    /// Resolves `controlSize`, preferring an explicit override, then subtree override, then fallback.
    public func resolvedControlSize(explicit: LGControlSize? = nil, fallback: LGControlSize = .regular) -> LGControlSize {
        explicit ?? controlSize ?? fallback
    }

    /// Resolves an explicit height, preferring the component argument, then `overrides.controlHeight`, then fallback.
    public func resolvedControlHeight(explicit: CGFloat? = nil, fallback: CGFloat) -> CGFloat {
        let raw = explicit ?? controlHeight ?? fallback
        guard raw.isFinite else { return fallback }
        return max(16, raw)
    }

    /// Resolves `tint`, preferring an explicit color, then subtree override, then fallback.
    public func resolvedTint(explicit: Color? = nil, fallback: Color) -> Color {
        explicit ?? tint ?? fallback
    }

    /// Resolves corner radius, preferring an explicit value, then subtree override, then fallback.
    public func resolvedCornerRadius(explicit: CGFloat? = nil, fallback: CGFloat) -> CGFloat {
        max(0, explicit ?? cornerRadius ?? fallback)
    }

    /// Resolves corner radius with global config fallback: explicit > `overrides.cornerRadius` > `config.scaledRadius(base)`.
    public func resolvedCornerRadius(explicit: CGFloat? = nil, base: CGFloat, config: LGComponentConfig) -> CGFloat {
        if let explicit { return max(0, explicit) }
        if let cornerRadius { return max(0, cornerRadius) }
        return config.scaledRadius(base)
    }

    /// Resolves content insets, preferring explicit insets, then subtree override, then fallback.
    public func resolvedContentInsets(explicit: EdgeInsets? = nil, fallback: EdgeInsets) -> EdgeInsets {
        explicit ?? contentInsets ?? fallback
    }

    /// Resolves animation duration scale clamped to `[0, 4]`. `0` disables animated transitions.
    public func resolvedAnimationScale(fallback: Double = 1.0) -> Double {
        let raw = animationScale ?? fallback
        guard raw.isFinite else { return fallback }
        return max(0, min(4, raw))
    }

    /// Scales a base animation duration by the active `animationScale`.
    public func scaledDuration(_ base: Double) -> Double {
        base * resolvedAnimationScale()
    }
}

private struct LGComponentOverridesKey: EnvironmentKey {
    static let defaultValue = LGComponentOverrides.empty
}

public extension EnvironmentValues {
    /// Subtree customization overrides propagated across LiquidGlassUI components.
    var lgOverrides: LGComponentOverrides {
        get { self[LGComponentOverridesKey.self] }
        set { self[LGComponentOverridesKey.self] = newValue }
    }
}

public extension View {
    /// Configures subtree overrides by mutating a copy of the inherited `LGComponentOverrides`.
    ///
    /// Unmodified fields remain inherited from enclosing ancestors.
    func lgOverrides(_ configure: @escaping (inout LGComponentOverrides) -> Void) -> some View {
        modifier(LGComponentOverridesClosureModifier(configure: configure))
    }

    /// Merges a partial `LGComponentOverrides` value over the inherited parent overrides.
    func lgOverrides(_ overrides: LGComponentOverrides) -> some View {
        modifier(LGComponentOverridesValueModifier(overrides: overrides))
    }
}

private struct LGComponentOverridesClosureModifier: ViewModifier {
    let configure: (inout LGComponentOverrides) -> Void
    @Environment(\.lgOverrides) private var parent

    func body(content: Content) -> some View {
        var child = LGComponentOverrides.empty
        configure(&child)
        let merged = child.merged(over: parent)
        return content.environment(\.lgOverrides, merged)
    }
}

private struct LGComponentOverridesValueModifier: ViewModifier {
    let overrides: LGComponentOverrides
    @Environment(\.lgOverrides) private var parent

    func body(content: Content) -> some View {
        content.environment(\.lgOverrides, overrides.merged(over: parent))
    }
}
