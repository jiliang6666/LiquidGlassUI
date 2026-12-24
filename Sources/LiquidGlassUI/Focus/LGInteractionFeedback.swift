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
        parentHandlesFeedback: Bool = false
    ) {
        self.role = role
        self.state = state
        self.cornerRadius = cornerRadius
        self.lineWidth = lineWidth
        self.liftsOnHover = liftsOnHover
        self.parentHandlesFeedback = parentHandlesFeedback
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
        if role.hoverFillOpacity > 0 {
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
        if !parentHandlesFeedback {
            switch role {
            case .tab:
                shape
                    .fill(theme.focusRing.opacity(0.14))
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            case .feature:
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                let featureColor = usesGlass && contrast != .increased ? theme.accent : theme.focusRing
                ZStack {
                    shape.fill(featureColor.opacity(usesGlass ? 0.12 : 0.16))
                    shape.strokeBorder(
                        featureColor.opacity(contrast == .increased ? 1 : (usesGlass ? 0.28 : 0.55)),
                        lineWidth: contrast == .increased ? max(lineWidth, 2.5) : (usesGlass ? max(0.65, lineWidth * 0.7) : lineWidth)
                    )
                }
                .opacity(shown ? 1 : 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            case .button, .row:
                shape
                    .fill(theme.focusRing.opacity(role.focusFillOpacity))
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            case .card:
                if !liftsOnHover {
                    shape
                        .fill(theme.focusRing.opacity(role.focusFillOpacity))
                        .opacity(shown ? 1 : 0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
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
