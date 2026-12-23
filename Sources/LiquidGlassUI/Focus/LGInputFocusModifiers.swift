import LiquidGlassCore
import SwiftUI

private struct LGFocusRingOverlay: ViewModifier {
    var cornerRadius: CGFloat
    var lineWidth: CGFloat
    var isFocused: Bool
    var tint: Color? = nil

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let ringColor = tint ?? theme.focusRing
        content
            .focusEffectDisabled()
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(ringColor, lineWidth: contrast == .increased ? max(lineWidth, 2.5) : lineWidth)
                    .opacity(isFocused && enabled ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .animation(reduceMotion ? nil : LG.Motion.focusRing, value: isFocused)
    }
}

private struct LGMenuTriggerModifier: ViewModifier {
    let cornerRadius: CGFloat
    @State private var hovered = false
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var enabled
    @Environment(\.lgFocusVisible) private var focusVisible

    func body(content: Content) -> some View {
        content
            .focusable(enabled)
            .focused($focused)
            .focusEffectDisabled()
            .modifier(
                LGInteractionFeedback(
                    role: .button,
                    state: LGInteractionState(
                        isEnabled: enabled,
                        hovered: hovered,
                        focused: focused,
                        focusVisible: focusVisible
                    ),
                    cornerRadius: cornerRadius
                )
            )
            .onHover { hovered = $0 }
    }
}

private struct LGBorderedInputModifier: ViewModifier {
    let cornerRadius: CGFloat
    var externalFocus: FocusState<Bool>.Binding?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @State private var hovering = false
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var enabled

    private var isInputFocused: Bool {
        externalFocus?.wrappedValue ?? focused
    }

    func body(content: Content) -> some View {
        let effectiveRadius = config.scaledRadius(cornerRadius)
        content
            .textFieldStyle(.plain)
            .focused(externalFocus ?? $focused)
            .focusEffectDisabled()
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .lgSubtleFill(radius: cornerRadius)
            .overlay {
                RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                    .strokeBorder(
                        hovering && enabled ? theme.selectionStroke : Color.clear,
                        lineWidth: config.borderWidth(1)
                    )
                    .allowsHitTesting(false)
            }
            .lgInputFocusRing(
                cornerRadius: effectiveRadius,
                lineWidth: config.borderWidth(1),
                isFocused: isInputFocused && enabled
            )
            .onHover { hovering = $0 }
    }
}

public extension View {
    /// Gives a SwiftUI `Menu` trigger keyboard focusability and role feedback.
    /// Do not attach to native `Picker` controls whose system focus ring cannot be suppressed.
    func lgMenuTrigger(cornerRadius: CGFloat = LG.Radius.sm) -> some View {
        modifier(LGMenuTriggerModifier(cornerRadius: cornerRadius))
    }

    /// Single crisp focus ring shown for both mouse and keyboard focus on editable inputs.
    func lgInputFocusRing(
        cornerRadius: CGFloat,
        lineWidth: CGFloat = 1,
        isFocused: Bool,
        tint: Color? = nil
    ) -> some View {
        modifier(LGFocusRingOverlay(cornerRadius: cornerRadius, lineWidth: lineWidth, isFocused: isFocused, tint: tint))
    }

    /// Frosted glass bordered input styling replacing default rounded-border text fields.
    func lgBorderedInput(
        cornerRadius: CGFloat = LG.Radius.sm,
        externalFocus: FocusState<Bool>.Binding? = nil
    ) -> some View {
        modifier(LGBorderedInputModifier(cornerRadius: cornerRadius, externalFocus: externalFocus))
    }
}
