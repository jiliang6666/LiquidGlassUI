import SwiftUI

/// Accessible single-selection radio group styled with the shared focus and accent system.
public struct LGRadioGroup<Value: Hashable & Sendable>: View {
    public enum Axis: Sendable {
        case vertical
        case horizontal
    }

    public let options: [LGSelectOption<Value>]
    @Binding public var selection: Value
    public var axis: Axis
    public var tint: Color?
    public var indicatorSize: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        options: [LGSelectOption<Value>],
        selection: Binding<Value>,
        axis: Axis = .vertical,
        tint: Color? = nil,
        indicatorSize: CGFloat? = nil
    ) {
        self.options = options
        _selection = selection
        self.axis = axis
        self.tint = tint
        self.indicatorSize = indicatorSize
    }

    public var body: some View {
        let content = Group {
            if axis == .vertical {
                VStack(alignment: .leading, spacing: config.scaledSpace(LG.Space.xs)) { items }
            } else {
                HStack(spacing: config.scaledSpace(LG.Space.md)) { items }
            }
        }
        content.accessibilityElement(children: .contain)
    }

    private var items: some View {
        #if os(iOS)
        let baseBodySize: CGFloat = 14
        #else
        let baseBodySize: CGFloat = 13
        #endif
        let effectiveTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let defaultIndicator: CGFloat = switch overrides.resolvedControlSize(fallback: .regular) {
        case .small: 14
        case .regular: 16
        case .large: 19
        }
        let outerSize = indicatorSize.map { $0.isFinite ? max(10, $0) : defaultIndicator } ?? defaultIndicator
        let innerSize = outerSize * 0.5
        let rowRadius = overrides.resolvedCornerRadius(base: LG.Radius.sm, config: config)
        let defaultInsets = EdgeInsets(
            top: config.scaledSpace(5),
            leading: config.scaledSpace(LG.Space.sm),
            bottom: config.scaledSpace(5),
            trailing: config.scaledSpace(LG.Space.sm)
        )
        let rowInsets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return ForEach(options) { option in
            let isSelected = option.value == selection
            LGFocusButton(
                cornerRadius: rowRadius,
                isEnabled: !option.isDisabled,
                accessibilityText: option.label,
                interaction: .feature,
                selected: isSelected,
                liftsOnHover: false,
                scalesCornerRadius: false,
                action: { selection = option.value }
            ) { _ in
                HStack(spacing: config.scaledSpace(LG.Space.sm)) {
                    ZStack {
                        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                        if usesGlass && !isSelected {
                            Circle()
                                .fill(Color.white.opacity(theme.isDark ? 0.08 : 0.44))
                                .frame(width: outerSize, height: outerSize)
                        }
                        Circle()
                            .strokeBorder(
                                isSelected
                                    ? effectiveTint
                                    : (usesGlass ? Color.white.opacity(theme.isDark ? 0.28 : 0.72) : theme.border),
                                lineWidth: config.borderWidth(isSelected ? 1.6 : (usesGlass ? 0.85 : 1.2))
                            )
                            .frame(width: outerSize, height: outerSize)
                        if isSelected {
                            Circle()
                                .fill(effectiveTint)
                                .frame(width: innerSize, height: innerSize)
                        }
                    }
                    .accessibilityHidden(true)

                    Text(option.label)
                        .font(.system(size: config.scaledFont(baseBodySize), weight: isSelected ? .medium : .regular, design: config.fontDesign))
                        .foregroundStyle(option.isDisabled ? Color.primary.opacity(0.35) : .primary)
                    if axis == .vertical {
                        Spacer(minLength: 0)
                    }
                }
                .padding(rowInsets)
                .contentShape(RoundedRectangle(cornerRadius: rowRadius, style: .continuous))
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}
