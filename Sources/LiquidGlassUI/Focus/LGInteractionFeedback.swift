import LiquidGlassCore
import SwiftUI

/// Renders role-distinct hover, press, and keyboard-focus indicators from a single gated state.
public struct LGInteractionFeedback: ViewModifier {
    public let role: LGInteractionRole
    public let state: LGInteractionState
    public let cornerRadius: CGFloat
    public var lineWidth: CGFloat
    public var liftsOnHover: Bool
    /// Set `true` when an enclosing card owns lift and focus feedback to prevent double shadows/rings.
    public var parentHandlesFeedback: Bool
    /// Set `false` when the control paints its own surface hover fill to avoid double-stacking washes.
    public var showsHoverFill: Bool
    /// Optional tint override applied to Liquid Glass focus rings and glow.
    public var tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    public init(
        role: LGInteractionRole,
        state: LGInteractionState,
        cornerRadius: CGFloat,
        lineWidth: CGFloat = 1,
        liftsOnHover: Bool = true,
        parentHandlesFeedback: Bool = false,
        showsHoverFill: Bool = true,
        tint: Color? = nil
    ) {
        self.role = role
        self.state = state
        self.cornerRadius = cornerRadius
        self.lineWidth = lineWidth
        self.liftsOnHover = liftsOnHover
        self.parentHandlesFeedback = parentHandlesFeedback
        self.showsHoverFill = showsHoverFill
        self.tint = tint
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    public func body(content: Content) -> some View {
        content
            .background { hoverFill }
            .overlay { hoverBorder }
            .overlay { focusIndicator }
            .modifier(
                LGCardFloatLayer(
                    role: role,
                    isFocused: state.showsFocus,
                    isHovered: state.isHovered && !state.isPressed,
                    allowsFloat: liftsOnHover
                )
            )
            // Rows paint their own hover surface; animating it makes fast pointer sweeps lag and flicker.
            .animation(reduceMotion || role == .row ? nil : LG.Motion.hover, value: state.isHovered)
            .animation(reduceMotion || role == .row ? nil : LG.Motion.hover, value: state.isPressed)
            .animation(reduceMotion ? nil : LG.Motion.selection, value: state.showsFocus)
    }

    @ViewBuilder
    private var hoverFill: some View {
        if showsHoverFill && role.hoverFillOpacity > 0 {
            shape
                .fill(theme.selectionFill.opacity(state.isHovered ? role.hoverFillOpacity : 0))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var hoverBorder: some View {
        if role.hoverLineWidth > 0 && !parentHandlesFeedback && !(role == .card && liftsOnHover) {
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            shape
                .strokeBorder(
                    usesGlass && contrast != .increased
                        ? theme.accent.opacity(theme.isDark ? 0.34 : 0.22)
                        : theme.selectionStroke,
                    lineWidth: usesGlass && contrast != .increased ? max(0.65, role.hoverLineWidth * 0.7) : role.hoverLineWidth
                )
                .opacity(state.isHovered ? 1 : 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var focusIndicator: some View {
        let shown = state.showsFocus
        if shown && !parentHandlesFeedback && !(role == .card && liftsOnHover) {
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            if usesGlass && contrast != .increased {
                let glowColor = tint ?? theme.accent
                shape
                    .strokeBorder(
                        glowColor.opacity(theme.isDark ? 0.52 : 0.38),
                        lineWidth: max(1.0, lineWidth)
                    )
                    .shadow(
                        color: glowColor.opacity(theme.isDark ? 0.34 : 0.20),
                        radius: 5,
                        x: 0,
                        y: 0
                    )
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            } else {
                let ringColor = contrast == .increased ? theme.focusRing : (tint ?? theme.focusRing)
                shape
                    .strokeBorder(
                        ringColor,
                        lineWidth: contrast == .increased ? max(lineWidth, 2.5) : max(lineWidth, 1.25)
                    )
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct LGCardFloatLayer: ViewModifier {
    let role: LGInteractionRole
    let isFocused: Bool
    let isHovered: Bool
    let allowsFloat: Bool

    func body(content: Content) -> some View {
        if role == .card {
            content.lgCardFloat(isFocused: isFocused, isHovered: isHovered, allowsFloat: allowsFloat)
        } else {
            content
        }
    }
}
