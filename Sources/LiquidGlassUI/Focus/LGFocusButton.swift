import LiquidGlassCore
import SwiftUI

/// Compact toolbar button metrics ensuring uniform hit areas and selected fills.
public struct LGFocusChrome: Sendable {
    public var selected: Bool
    public var cornerRadius: CGFloat
    public var minWidth: CGFloat
    public var minHeight: CGFloat

    public init(
        selected: Bool = false,
        cornerRadius: CGFloat = LG.Radius.sm,
        minWidth: CGFloat = 32,
        minHeight: CGFloat = 30
    ) {
        self.selected = selected
        self.cornerRadius = cornerRadius
        self.minWidth = minWidth
        self.minHeight = minHeight
    }

    public static let toolbarAction = LGFocusChrome(cornerRadius: LG.Radius.sm, minWidth: 58, minHeight: 28)
    public static let toolbarIconAction = LGFocusChrome(cornerRadius: LG.Radius.sm, minWidth: 28, minHeight: 28)
}

private struct LGFocusChromeStyle: ButtonStyle {
    let chrome: LGFocusChrome?
    let kind: LGButtonKind
    let size: LGButtonSize
    let tint: Color?
    let customStyle: (any ButtonStyle)?
    let interaction: LGInteractionRole
    let selected: Bool
    let cornerRadius: CGFloat
    let scalesCornerRadius: Bool
    let lineWidth: CGFloat
    let hovered: Bool
    let focused: Bool
    let focusVisible: Bool
    let liftsOnHover: Bool
    let parentHandlesFeedback: Bool
    let showsHoverFill: Bool?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var effectiveTint: Color? {
        tint ?? overrides.tint
    }

    private var effectiveSize: LGButtonSize {
        guard size == .regular, let overrideSize = overrides.controlSize else { return size }
        switch overrideSize {
        case .small: return .small
        case .regular: return .regular
        case .large: return .large
        }
    }

    private func resolvedCorner(_ base: CGFloat) -> CGFloat {
        guard scalesCornerRadius else { return max(0, base) }
        if base >= 900 { return base }
        return overrides.resolvedCornerRadius(base: base, config: config)
    }

    func makeBody(configuration: Configuration) -> some View {
        let resolvedRadius = chrome.map { resolvedCorner($0.cornerRadius) } ?? resolvedCorner(cornerRadius)
        let state = LGInteractionState(
            isEnabled: enabled,
            hovered: hovered,
            pressed: configuration.isPressed,
            focused: focused,
            focusVisible: focusVisible
        )
        let paintsOwnSurfaceHover = customStyle == nil && chrome == nil && (kind == .bordered || kind == .prominent)
        let resolvedShowsHoverFill = showsHoverFill ?? !paintsOwnSurfaceHover
        content(configuration: configuration)
            .modifier(
                LGInteractionFeedback(
                    role: interaction,
                    state: state,
                    cornerRadius: resolvedRadius,
                    lineWidth: config.borderWidth(lineWidth),
                    liftsOnHover: liftsOnHover,
                    parentHandlesFeedback: parentHandlesFeedback,
                    showsHoverFill: resolvedShowsHoverFill,
                    tint: effectiveTint
                )
            )
    }

    @ViewBuilder
    private func content(configuration: Configuration) -> some View {
        if let customStyle {
            erasedBody(customStyle, configuration: configuration)
        } else if let chrome {
            chromeContent(configuration: configuration, chrome: chrome)
        } else {
            kindContent(configuration: configuration)
        }
    }

    private func erasedBody<Style: ButtonStyle>(_ style: Style, configuration: Configuration) -> AnyView {
        AnyView(style.makeBody(configuration: configuration))
    }

    private func chromeContent(configuration: Configuration, chrome: LGFocusChrome) -> some View {
        let radius = resolvedCorner(chrome.cornerRadius)
        return configuration.label
            .frame(minWidth: chrome.minWidth, minHeight: chrome.minHeight)
            .padding(.horizontal, 1)
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(chrome.selected || selected ? theme.selectionFill : .clear)
            }
            .opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && enabled && !reduceMotion && config.motion != .instant ? 0.97 : 1)
    }

    @ViewBuilder
    private func kindContent(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && enabled
        let isHovered = hovered && enabled
        let radius = resolvedCorner(cornerRadius)
        let resolvedSize = effectiveSize
        let resolvedTint = effectiveTint
        let hPad = config.scaledSpace(resolvedSize.horizontalPadding)
        let vPad = config.scaledSpace(resolvedSize.verticalPadding)
        let overrideHeight: CGFloat? = overrides.controlHeight.map {
            overrides.resolvedControlHeight(explicit: $0, fallback: 28)
        }
        let animatePress = pressed && !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
        Group {
            switch kind {
            case .plain:
                configuration.label
                    .opacity(pressed ? 0.72 : 1)
            case .borderless:
                configuration.label
                    .padding(.horizontal, config.scaledSpace(8))
                    .padding(.vertical, config.scaledSpace(4))
                    .opacity(pressed ? 0.7 : 1)
            case .bordered:
                configuration.label
                    .padding(.horizontal, hPad)
                    .padding(.vertical, overrideHeight == nil ? vPad : 0)
                    .frame(minHeight: overrideHeight)
                    .background {
                        LGButtonGlassSurface(
                            kind: .bordered,
                            cornerRadius: radius,
                            tint: resolvedTint,
                            theme: theme,
                            isDark: scheme == .dark,
                            reduceTransparency: reduceTransparency,
                            isHovered: isHovered,
                            isPressed: pressed,
                            borderWidthScale: config.borderWidthScale,
                            shadowIntensity: config.shadowIntensity
                        )
                    }
                    .opacity(pressed ? 0.78 : 1)
                    .scaleEffect(animatePress ? 0.98 : 1)
            case .prominent:
                configuration.label
                    .foregroundStyle(
                        LGButtonGlassSurface.prominentForeground(
                            tint: resolvedTint,
                            theme: theme,
                            isDark: scheme == .dark,
                            reduceTransparency: reduceTransparency
                        )
                    )
                    .padding(.horizontal, hPad)
                    .padding(.vertical, overrideHeight == nil ? vPad : 0)
                    .frame(minHeight: overrideHeight)
                    .background {
                        LGButtonGlassSurface(
                            kind: .prominent,
                            cornerRadius: radius,
                            tint: resolvedTint,
                            theme: theme,
                            isDark: scheme == .dark,
                            reduceTransparency: reduceTransparency,
                            isHovered: isHovered,
                            isPressed: pressed,
                            borderWidthScale: config.borderWidthScale,
                            shadowIntensity: config.shadowIntensity
                        )
                    }
                    .opacity(pressed ? 0.78 : 1)
                    .scaleEffect(animatePress ? 0.98 : 1)
            }
        }
        .opacity(enabled ? 1 : 0.45)
    }
}

/// Primary button entry point disabling harsh system focus rings and routing hover, press,
/// and keyboard focus through `LGInteractionFeedback` while preserving native accessibility.
public struct LGFocusButton<Label: View>: View {
    public var cornerRadius: CGFloat
    public var scalesCornerRadius: Bool
    public var lineWidth: CGFloat
    public var isEnabled: Bool
    public var accessibilityText: String?
    public var interaction: LGInteractionRole
    public var selected: Bool
    public var liftsOnHover: Bool
    public var parentHandlesFeedback: Bool
    public var showsHoverFill: Bool?
    public var chrome: LGFocusChrome?
    public var kind: LGButtonKind
    public var customStyle: (any ButtonStyle)?
    public var size: LGButtonSize
    public var tint: Color?
    public var focus: FocusState<Bool>.Binding?
    public var onFocusChange: ((Bool) -> Void)?
    public let action: () -> Void
    @ViewBuilder public let label: (Bool) -> Label

    @FocusState private var localFocused: Bool
    @State private var hovered = false
    @Environment(\.isEnabled) private var parentEnabled
    @Environment(\.lgFocusVisible) private var focusVisible

    public init(
        cornerRadius: CGFloat = LG.Radius.sm,
        lineWidth: CGFloat = 1,
        isEnabled: Bool = true,
        accessibilityText: String? = nil,
        interaction: LGInteractionRole = .button,
        selected: Bool = false,
        liftsOnHover: Bool = true,
        parentHandlesFeedback: Bool = false,
        chrome: LGFocusChrome? = nil,
        kind: LGButtonKind = .plain,
        customStyle: (any ButtonStyle)? = nil,
        size: LGButtonSize = .regular,
        tint: Color? = nil,
        focus: FocusState<Bool>.Binding? = nil,
        onFocusChange: ((Bool) -> Void)? = nil,
        scalesCornerRadius: Bool = true,
        showsHoverFill: Bool? = nil,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping (Bool) -> Label
    ) {
        self.cornerRadius = cornerRadius
        self.scalesCornerRadius = scalesCornerRadius
        self.lineWidth = lineWidth
        self.isEnabled = isEnabled
        self.accessibilityText = accessibilityText
        self.interaction = interaction
        self.selected = selected
        self.liftsOnHover = liftsOnHover
        self.parentHandlesFeedback = parentHandlesFeedback
        self.showsHoverFill = showsHoverFill
        self.chrome = chrome
        self.kind = kind
        self.customStyle = customStyle
        self.size = size
        self.tint = tint
        self.focus = focus
        self.onFocusChange = onFocusChange
        self.action = action
        self.label = label
    }

    private var isFocused: Bool { focus?.wrappedValue ?? localFocused }
    private var enabled: Bool { isEnabled && parentEnabled }

    public var body: some View {
        let elevatesCard = interaction == .card && liftsOnHover && enabled && (hovered || (isFocused && focusVisible))
        Button(action: action) {
            label(hovered && enabled)
        }
        .buttonStyle(
            LGFocusChromeStyle(
                chrome: chrome,
                kind: kind,
                size: size,
                tint: tint,
                customStyle: customStyle,
                interaction: interaction,
                selected: selected,
                cornerRadius: cornerRadius,
                scalesCornerRadius: scalesCornerRadius,
                lineWidth: lineWidth,
                hovered: hovered,
                focused: isFocused,
                focusVisible: focusVisible,
                liftsOnHover: liftsOnHover,
                parentHandlesFeedback: parentHandlesFeedback,
                showsHoverFill: showsHoverFill
            )
        )
        .focusable(enabled)
        .focused(focus ?? $localFocused)
        .focusEffectDisabled()
        .disabled(!isEnabled)
        .onHover { next in
            if next {
                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                if !hovered { hovered = true }
            } else if hovered {
                hovered = false
            }
        }
        .onChange(of: isFocused) { _, value in onFocusChange?(value) }
        .zIndex(elevatesCard ? 2 : 0)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .modifier(LGOptionalAccessibilityLabel(text: accessibilityText))
    }
}

private struct LGOptionalAccessibilityLabel: ViewModifier {
    let text: String?

    func body(content: Content) -> some View {
        if let text, !text.isEmpty {
            content.accessibilityLabel(text)
        } else {
            content
        }
    }
}
