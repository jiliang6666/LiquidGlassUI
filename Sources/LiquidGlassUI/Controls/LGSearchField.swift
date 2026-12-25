import LiquidGlassCore
import SwiftUI

public enum LGSearchFieldStyle: Sendable {
    case standard
    case compact

    var cornerRadius: CGFloat {
        switch self {
        case .standard: 10
        case .compact: 7
        }
    }

    var innerSpacing: CGFloat {
        switch self {
        case .standard: 9
        case .compact: 6
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .standard: 12
        case .compact: 8
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .standard: 0
        case .compact: 6
        }
    }

    var height: CGFloat? {
        switch self {
        case .standard: LG.Layout.controlHeight
        case .compact: nil
        }
    }

    var minimumWidth: CGFloat? {
        switch self {
        case .standard: 150
        case .compact: nil
        }
    }

    var clearButtonKind: LGButtonKind {
        switch self {
        case .standard: .plain
        case .compact: .borderless
        }
    }
}

/// Shared frosted search field with icon, clear button, Escape-to-clear, and optional trailing accessory.
public struct LGSearchField<Accessory: View>: View {
    public let placeholder: String
    @Binding public var text: String
    public var identifier: String
    public var style: LGSearchFieldStyle
    public var externalFocus: FocusState<Bool>.Binding?
    public var onSubmit: () -> Void
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?
    public let accessory: Accessory

    @FocusState private var internalFocus: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        placeholder: String,
        text: Binding<String>,
        identifier: String = "lg.search",
        style: LGSearchFieldStyle = .standard,
        externalFocus: FocusState<Bool>.Binding? = nil,
        onSubmit: @escaping () -> Void = {},
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() }
    ) {
        self.placeholder = placeholder
        _text = text
        self.identifier = identifier
        self.style = style
        self.externalFocus = externalFocus
        self.onSubmit = onSubmit
        self.height = height
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.accessory = accessory()
    }

    private var isFocused: Bool { externalFocus?.wrappedValue ?? internalFocus }

    public var body: some View {
        if Accessory.self == EmptyView.self {
            inputSurface
        } else {
            HStack(spacing: LG.Space.sm) {
                inputSurface
                accessory
            }
        }
    }

    private var inputSurface: some View {
        let iconAccent = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let resolvedHeight: CGFloat? = {
            if let baseHeight = style.height {
                return overrides.resolvedControlHeight(explicit: height, fallback: config.scaledSpace(baseHeight))
            }
            if let requested = height ?? overrides.controlHeight {
                return overrides.resolvedControlHeight(explicit: requested, fallback: config.scaledSpace(LG.Layout.controlHeight))
            }
            return nil
        }()
        let verticalPadding = resolvedHeight == nil ? config.scaledSpace(style.verticalPadding) : 0
        let defaultInsets = EdgeInsets(
            top: verticalPadding,
            leading: config.scaledSpace(style.horizontalPadding),
            bottom: verticalPadding,
            trailing: config.scaledSpace(style.horizontalPadding)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return HStack(spacing: style.innerSpacing) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(isFocused ? iconAccent : Color.secondary)
            ZStack(alignment: .trailing) {
                TextField(placeholder, text: $text)
                    .textFieldStyle(.plain)
                    .focused(externalFocus ?? $internalFocus)
                    .accessibilityLabel(placeholder)
                    .accessibilityIdentifier(identifier)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    .onSubmit { onSubmit() }
                    #if os(macOS)
                    .onExitCommand { text = "" }
                    #endif
                    .padding(.trailing, text.isEmpty ? 0 : 20)
                if !text.isEmpty {
                    let clearText = LGStrings.text("lg.search.clear", defaultValue: "清除搜索")
                    LGFocusButton(
                        accessibilityText: clearText,
                        kind: style.clearButtonKind,
                        action: {
                            text = ""
                            if let externalFocus {
                                externalFocus.wrappedValue = true
                            } else {
                                internalFocus = true
                            }
                        }
                    ) { _ in
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .fixedSize()
                    .lgTooltip(clearText)
                }
            }
        }
        .font(.system(size: config.scaledFont(12), design: config.fontDesign))
        .padding(insets)
        .frame(minWidth: style.minimumWidth, minHeight: resolvedHeight, maxHeight: resolvedHeight)
        .modifier(
            LGSearchFieldSurface(
                style: style,
                active: isFocused,
                cornerRadiusOverride: cornerRadius,
                tint: tint
            )
        )
    }
}

private struct LGSearchFieldSurface: ViewModifier {
    let style: LGSearchFieldStyle
    let active: Bool
    let cornerRadiusOverride: CGFloat?
    let tint: Color?
    @State private var hovered = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        switch style {
        case .standard:
            content.lgControlSurface(
                active: active,
                cornerRadius: style.cornerRadius,
                cornerRadiusOverride: cornerRadiusOverride,
                tint: tint
            )
        case .compact:
            let effectiveRadius = overrides.resolvedCornerRadius(
                explicit: cornerRadiusOverride,
                base: style.cornerRadius,
                config: config
            )
            let resolvedAccent = tint ?? overrides.tint
            let hasRadiusOverride = cornerRadiusOverride != nil || overrides.cornerRadius != nil
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            let isHovered = hovered && isEnabled
            let animatesHover = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
            let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            let hoveredContent = content.background {
                if isHovered {
                    shape
                        .fill(
                            resolvedAccent?.opacity(scheme == .dark ? 0.14 : 0.08)
                                ?? theme.selectionFill.opacity(0.45)
                        )
                        .allowsHitTesting(false)
                }
            }
            Group {
                if hasRadiusOverride {
                    hoveredContent.background { compactSubtleBackground(radius: effectiveRadius) }
                } else {
                    hoveredContent.lgSubtleFill(radius: style.cornerRadius)
                }
            }
            .overlay {
                shape
                    .strokeBorder(
                        isHovered
                            ? (usesGlass
                                ? (resolvedAccent ?? theme.accent).opacity(scheme == .dark ? 0.36 : 0.24)
                                : (resolvedAccent?.opacity(0.60) ?? theme.selectionStroke))
                            : .clear,
                        lineWidth: config.borderWidth(usesGlass ? 0.65 : 0.75)
                    )
                    .allowsHitTesting(false)
            }
            .lgInputFocusRing(
                cornerRadius: effectiveRadius,
                lineWidth: config.borderWidth(1),
                isFocused: active,
                tint: resolvedAccent
            )
            .onHover { hovered = $0 }
            .animation(animatesHover ? LG.Motion.hover : nil, value: isHovered)
        }
    }

    @ViewBuilder
    private func compactSubtleBackground(radius: CGFloat) -> some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if usesGlass {
            shape
                .fill(
                    scheme == .dark
                        ? AnyShapeStyle(Color.white.opacity(0.11 - 0.06 * t))
                        : AnyShapeStyle(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.38 - 0.22 * t),
                                    theme.windowBase.opacity(0.26 - 0.16 * t),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay {
                    shape.strokeBorder(
                        scheme == .dark
                            ? AnyShapeStyle(Color.white.opacity(0.16))
                            : AnyShapeStyle(
                                LinearGradient(
                                    colors: [.white.opacity(0.60), .black.opacity(0.10)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            ),
                        lineWidth: config.borderWidth(0.6)
                    )
                }
        } else {
            shape
                .fill(theme.windowBase.opacity(reduceTransparency ? 1 : (0.62 - 0.36 * t)))
                .overlay { shape.strokeBorder(theme.border.opacity(0.3), lineWidth: config.borderWidth(0.5)) }
        }
    }
}
