import LiquidGlassCore
import SwiftUI

// MARK: - Segmented Control

/// Pure navigation math for `LGSegmentedControl`.
public enum LGSegmentedMath {
    /// Returns the next enabled value in `options` moving by `delta` (`-1` or `+1`) with wrap-around.
    public static func stepValue<Value: Hashable>(
        from current: Value,
        delta: Int,
        options: [(value: Value, isDisabled: Bool)]
    ) -> Value? {
        let enabled = options.filter { !$0.isDisabled }
        guard !enabled.isEmpty else { return nil }
        guard let index = enabled.firstIndex(where: { $0.value == current }) else {
            return enabled.first?.value
        }
        let next = (index + delta % enabled.count + enabled.count) % enabled.count
        return enabled[next].value
    }
}

/// Option descriptor for `LGSegmentedControl`.
public struct LGSegmentedOption<Value: Hashable & Sendable>: Identifiable, Hashable, Sendable {
    public let value: Value
    public let label: String
    public var systemImage: String?
    public var isDisabled: Bool

    public var id: Value { value }

    public init(value: Value, label: String, systemImage: String? = nil, isDisabled: Bool = false) {
        self.value = value
        self.label = label
        self.systemImage = systemImage
        self.isDisabled = isDisabled
    }
}

/// Content-layer segmented control with sliding glass indicator, size ladder, icons, disabled options,
/// and keyboard arrow navigation.
public struct LGSegmentedControl<Value: Hashable & Sendable>: View {
    public enum ShapeKind: String, CaseIterable, Sendable {
        case rounded
        case pill
    }

    public let options: [LGSegmentedOption<Value>]
    @Binding public var selection: Value
    public var controlSize: LGControlSize?
    public var shape: ShapeKind
    public var fullWidth: Bool
    public var tint: Color?

    @Namespace private var thumbSpace
    @FocusState private var isFocused: Bool
    @State private var hoveredValue: Value?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgFocusVisible) private var focusVisible
    @Environment(\.isEnabled) private var isEnabled

    public init(
        options: [LGSegmentedOption<Value>],
        selection: Binding<Value>,
        controlSize: LGControlSize? = nil,
        shape: ShapeKind = .rounded,
        fullWidth: Bool = false,
        tint: Color? = nil
    ) {
        self.options = options
        _selection = selection
        self.controlSize = controlSize
        self.shape = shape
        self.fullWidth = fullWidth
        self.tint = tint
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var slideAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return LGMotion.drawerCurve(0.22 * scale)
    }

    public var body: some View {
        let itemHeight = config.scaledSpace(resolvedSize.segmentHeight)
        let padding: CGFloat = 3
        let outerRadius: CGFloat = shape == .pill
            ? (itemHeight + padding * 2) / 2
            : overrides.resolvedCornerRadius(fallback: config.scaledRadius(LG.Radius.sm + 2))
        let innerRadius: CGFloat = shape == .pill
            ? itemHeight / 2
            : LGConcentric.radius(outer: outerRadius, padding: padding)
        let outerShape = RoundedRectangle(cornerRadius: outerRadius, style: .continuous)

        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        return HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                let isSelected = option.value == selection
                let disabled = option.isDisabled || !isEnabled
                let nextSelected = index + 1 < options.count && options[index + 1].value == selection
                let showDivider = index < options.count - 1 && !isSelected && !nextSelected

                Button {
                    guard !disabled else { return }
                    withAnimation(slideAnimation) {
                        selection = option.value
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let systemImage = option.systemImage {
                            Image(systemName: systemImage)
                                .font(.system(size: config.scaledFont(resolvedSize.fontSize - 1), weight: isSelected ? .semibold : .medium))
                        }
                        Text(option.label)
                            .font(.system(size: config.scaledFont(resolvedSize.fontSize - 0.5), weight: isSelected ? .semibold : .medium, design: config.fontDesign))
                            .lineLimit(1)
                    }
                    .foregroundStyle(
                        disabled
                            ? Color.primary.opacity(0.32)
                            : (isSelected ? (tint != nil || overrides.tint != nil ? resolvedTint : Color.primary) : Color.secondary)
                    )
                    .padding(.horizontal, config.scaledSpace(resolvedSize == .small ? 9 : (resolvedSize == .large ? 14 : 11)))
                    .frame(maxWidth: fullWidth ? .infinity : nil)
                    .frame(height: itemHeight)
                    .background {
                        if isSelected {
                            thumbBackground(radius: innerRadius)
                                .matchedGeometryEffect(id: "lg.kit.segment.thumb", in: thumbSpace)
                        } else if hoveredValue == option.value && !disabled {
                            RoundedRectangle(cornerRadius: innerRadius, style: .continuous)
                                .fill(theme.selectionFill.opacity(0.45))
                        }
                    }
                    .animation(
                        (!reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0)
                            ? LG.Motion.hover
                            : nil,
                        value: hoveredValue == option.value
                    )
                    .contentShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(disabled)
                .onHover { isHovering in
                    hoveredValue = isHovering ? option.value : (hoveredValue == option.value ? nil : hoveredValue)
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])

                if showDivider {
                    Rectangle()
                        .fill(usesGlass ? Color.white.opacity(scheme == .dark ? 0.14 : 0.38) : theme.border.opacity(0.6))
                        .frame(width: 0.5, height: itemHeight * 0.52)
                        .allowsHitTesting(false)
                }
            }
        }
        .padding(padding)
        .background(
            usesGlass
                ? (scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.24))
                : Color.primary.opacity(scheme == .dark ? 0.11 : 0.06),
            in: outerShape
        )
        .overlay {
            outerShape
                .strokeBorder(
                    usesGlass
                        ? (scheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.55))
                        : theme.border.opacity(scheme == .dark ? 0.55 : 0.45),
                    lineWidth: config.borderWidth(0.55)
                )
                .allowsHitTesting(false)
        }
        .lgInputFocusRing(
            cornerRadius: outerRadius,
            lineWidth: config.borderWidth(1.0),
            isFocused: isFocused && focusVisible && isEnabled,
            tint: tint ?? overrides.tint
        )
        .focusable(isEnabled)
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) {
            stepSelection(-1)
        }
        .onKeyPress(.rightArrow) {
            stepSelection(1)
        }
        .opacity(isEnabled ? 1 : 0.55)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func thumbBackground(radius: CGFloat) -> some View {
        let thumbShape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let hasCustomTint = tint != nil || overrides.tint != nil
        if theme.usesDynamicGlass(reduceTransparency: reduceTransparency) {
            thumbShape
                .fill(
                    hasCustomTint
                        ? AnyShapeStyle(resolvedTint.opacity(scheme == .dark ? 0.24 : 0.15))
                        : AnyShapeStyle(
                            LinearGradient(
                                colors: scheme == .dark
                                    ? [Color.white.opacity(0.18), Color.white.opacity(0.10)]
                                    : [Color.white.opacity(0.88), Color.white.opacity(0.66)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay {
                    thumbShape.strokeBorder(
                        hasCustomTint ? resolvedTint.opacity(0.36) : Color.white.opacity(scheme == .dark ? 0.22 : 0.80),
                        lineWidth: config.borderWidth(0.65)
                    )
                }
                .shadow(color: .black.opacity((scheme == .dark ? 0.24 : 0.08) * config.shadowIntensity), radius: 3.5, y: 1)
        } else {
            thumbShape
                .fill(hasCustomTint ? resolvedTint.opacity(scheme == .dark ? 0.22 : 0.13) : (scheme == .dark ? Color.white.opacity(0.14) : theme.windowBase))
                .overlay {
                    thumbShape.strokeBorder(
                        hasCustomTint ? resolvedTint.opacity(0.34) : theme.border.opacity(scheme == .dark ? 0.55 : 0.40),
                        lineWidth: config.borderWidth(0.6)
                    )
                }
                .shadow(color: .black.opacity((scheme == .dark ? 0.20 : 0.07) * config.shadowIntensity), radius: 2.5, y: 1)
        }
    }

    private func stepSelection(_ delta: Int) -> KeyPress.Result {
        guard isEnabled else { return .ignored }
        let pairs = options.map { ($0.value, $0.isDisabled) }
        guard let next = LGSegmentedMath.stepValue(from: selection, delta: delta, options: pairs) else {
            return .ignored
        }
        withAnimation(slideAnimation) {
            selection = next
        }
        return .handled
    }
}

// MARK: - Toggle Button & Toggle Group

/// Standalone toggle button expressing a pressed/active state via tinted surface and accessibility traits.
public struct LGToggleButton: View {
    @Binding public var isOn: Bool
    public var title: String?
    public var systemImage: String?
    public var accessibilityLabelText: String
    public var controlSize: LGControlSize?
    public var tint: Color?
    public var isPill: Bool

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isEnabled) private var isEnabled

    public init(
        isOn: Binding<Bool>,
        title: String? = nil,
        systemImage: String? = nil,
        accessibilityLabel: String? = nil,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil,
        isPill: Bool = false
    ) {
        _isOn = isOn
        self.title = title
        self.systemImage = systemImage
        self.accessibilityLabelText = accessibilityLabel ?? title ?? systemImage ?? ""
        self.controlSize = controlSize
        self.tint = tint
        self.isPill = isPill
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    public var body: some View {
        let height = config.scaledSpace(resolvedSize.inputHeight)
        let radius: CGFloat = isPill ? height / 2 : overrides.resolvedCornerRadius(fallback: config.scaledRadius(LG.Radius.sm))
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let iconOnly = (title == nil || title?.isEmpty == true)

        LGFocusButton(
            cornerRadius: radius,
            accessibilityText: accessibilityLabelText,
            interaction: .tab,
            selected: isOn,
            liftsOnHover: false,
            tint: tint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: { isOn.toggle() }
        ) { hovered in
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(resolvedSize.fontSize), weight: isOn ? .semibold : .medium))
                }
                if let title, !title.isEmpty {
                    Text(title)
                        .font(.system(size: config.scaledFont(resolvedSize.fontSize - 0.5), weight: isOn ? .semibold : .medium, design: config.fontDesign))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(isOn ? resolvedTint : (hovered ? Color.primary : Color.secondary))
            .padding(.horizontal, iconOnly ? 0 : config.scaledSpace(10))
            .frame(minWidth: height, minHeight: height)
            .background {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                if isOn {
                    shape.fill(resolvedTint.opacity(scheme == .dark ? 0.24 : 0.14))
                } else if usesGlass {
                    shape.fill(
                        LinearGradient(
                            colors: scheme == .dark
                                ? [Color.white.opacity(hovered ? 0.14 : 0.09), Color.white.opacity(hovered ? 0.08 : 0.04)]
                                : [Color.white.opacity(hovered ? 0.62 : 0.44), theme.windowBase.opacity(hovered ? 0.34 : 0.22)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                } else {
                    shape.fill(hovered ? theme.selectionFill.opacity(0.58) : Color.primary.opacity(scheme == .dark ? 0.05 : 0.03))
                }
            }
            .overlay {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                shape.strokeBorder(
                    isOn
                        ? resolvedTint.opacity(usesGlass ? 0.36 : 0.42)
                        : (usesGlass ? Color.white.opacity(scheme == .dark ? 0.18 : 0.62) : theme.border.opacity(0.65)),
                    lineWidth: config.borderWidth(usesGlass ? 0.65 : 0.7)
                )
            }
            .contentShape(shape)
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .opacity(isEnabled ? 1 : 0.45)
    }
}

/// Option descriptor for `LGToggleGroup`.
public struct LGToggleOption<Value: Hashable & Sendable>: Identifiable, Hashable, Sendable {
    public let value: Value
    public var title: String?
    public var systemImage: String?
    public var accessibilityLabel: String
    public var isDisabled: Bool

    public var id: Value { value }

    public init(
        value: Value,
        title: String? = nil,
        systemImage: String? = nil,
        accessibilityLabel: String? = nil,
        isDisabled: Bool = false
    ) {
        self.value = value
        self.title = title
        self.systemImage = systemImage
        self.accessibilityLabel = accessibilityLabel ?? title ?? systemImage ?? "\(value)"
        self.isDisabled = isDisabled
    }
}

/// Single-select or multi-select toggle button bar supporting horizontal/vertical orientation
/// and connected or separated chip layouts.
public struct LGToggleGroup<Value: Hashable & Sendable>: View {
    public enum Orientation: String, CaseIterable, Sendable {
        case horizontal
        case vertical
    }

    public enum LayoutStyle: String, CaseIterable, Sendable {
        case attached
        case separated
    }

    private enum SelectionBinding {
        case singleOptional(Binding<Value?>, allowsEmpty: Bool)
        case singleRequired(Binding<Value>)
        case multiple(Binding<Set<Value>>)
    }

    public let options: [LGToggleOption<Value>]
    private let binding: SelectionBinding
    public var controlSize: LGControlSize?
    public var tint: Color?
    public var orientation: Orientation
    public var layoutStyle: LayoutStyle

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isEnabled) private var isEnabled

    /// Multi-select toggle group (e.g. Bold / Italic / Underline).
    public init(
        options: [LGToggleOption<Value>],
        selection: Binding<Set<Value>>,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil,
        orientation: Orientation = .horizontal,
        layoutStyle: LayoutStyle = .attached
    ) {
        self.options = options
        self.binding = .multiple(selection)
        self.controlSize = controlSize
        self.tint = tint
        self.orientation = orientation
        self.layoutStyle = layoutStyle
    }

    /// Single-select toggle group with optional deselection.
    public init(
        options: [LGToggleOption<Value>],
        selection: Binding<Value?>,
        allowsEmptySelection: Bool = true,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil,
        orientation: Orientation = .horizontal,
        layoutStyle: LayoutStyle = .attached
    ) {
        self.options = options
        self.binding = .singleOptional(selection, allowsEmpty: allowsEmptySelection)
        self.controlSize = controlSize
        self.tint = tint
        self.orientation = orientation
        self.layoutStyle = layoutStyle
    }

    /// Single-select toggle group with non-optional selection (e.g. text alignment).
    public init(
        options: [LGToggleOption<Value>],
        selection: Binding<Value>,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil,
        orientation: Orientation = .horizontal,
        layoutStyle: LayoutStyle = .attached
    ) {
        self.options = options
        self.binding = .singleRequired(selection)
        self.controlSize = controlSize
        self.tint = tint
        self.orientation = orientation
        self.layoutStyle = layoutStyle
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private func isSelected(_ value: Value) -> Bool {
        switch binding {
        case .singleOptional(let b, _): b.wrappedValue == value
        case .singleRequired(let b): b.wrappedValue == value
        case .multiple(let b): b.wrappedValue.contains(value)
        }
    }

    private func toggle(_ value: Value) {
        switch binding {
        case .singleOptional(let b, let allowsEmpty):
            if b.wrappedValue == value {
                if allowsEmpty { b.wrappedValue = nil }
            } else {
                b.wrappedValue = value
            }
        case .singleRequired(let b):
            b.wrappedValue = value
        case .multiple(let b):
            if b.wrappedValue.contains(value) {
                b.wrappedValue.remove(value)
            } else {
                b.wrappedValue.insert(value)
            }
        }
    }

    public var body: some View {
        let itemHeight = config.scaledSpace(resolvedSize.segmentHeight + 4)
        let outerRadius = overrides.resolvedCornerRadius(fallback: config.scaledRadius(LG.Radius.sm + 2))
        let innerRadius = LGConcentric.radius(outer: outerRadius, padding: 3)

        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        return Group {
            switch layoutStyle {
            case .attached:
                let outerShape = RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                groupContainer(spacing: 2) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        attachedCell(option, height: itemHeight, radius: innerRadius)
                        if index < options.count - 1 {
                            if orientation == .horizontal {
                                Rectangle()
                                    .fill(usesGlass ? Color.white.opacity(scheme == .dark ? 0.14 : 0.38) : theme.border.opacity(0.45))
                                    .frame(width: 0.5, height: itemHeight * 0.52)
                            } else {
                                Rectangle()
                                    .fill(usesGlass ? Color.white.opacity(scheme == .dark ? 0.14 : 0.38) : theme.border.opacity(0.45))
                                    .frame(height: 0.5)
                            }
                        }
                    }
                }
                .padding(3)
                .background(
                    usesGlass
                        ? (scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.24))
                        : Color.primary.opacity(scheme == .dark ? 0.10 : 0.05),
                    in: outerShape
                )
                .overlay {
                    outerShape.strokeBorder(
                        usesGlass
                            ? (scheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.55))
                            : theme.border.opacity(0.6),
                        lineWidth: config.borderWidth(0.6)
                    )
                    .allowsHitTesting(false)
                }
            case .separated:
                groupContainer(spacing: config.scaledSpace(LG.Space.xs)) {
                    ForEach(options) { option in
                        separatedCell(option, height: itemHeight)
                    }
                }
            }
        }
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func groupContainer<Content: View>(spacing: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        switch orientation {
        case .horizontal:
            HStack(spacing: spacing) { content() }
        case .vertical:
            VStack(alignment: .leading, spacing: spacing) { content() }
        }
    }

    private func attachedCell(_ option: LGToggleOption<Value>, height: CGFloat, radius: CGFloat) -> some View {
        let selected = isSelected(option.value)
        let disabled = option.isDisabled || !isEnabled
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let iconOnly = (option.title == nil || option.title?.isEmpty == true)

        return LGFocusButton(
            cornerRadius: radius,
            isEnabled: !disabled,
            accessibilityText: option.accessibilityLabel,
            interaction: .tab,
            selected: selected,
            liftsOnHover: false,
            tint: tint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: { toggle(option.value) }
        ) { hovered in
            optionLabel(option, selected: selected, hovered: hovered, disabled: disabled)
                .padding(.horizontal, iconOnly ? 0 : config.scaledSpace(9))
                .frame(minWidth: height, minHeight: height)
                .frame(maxWidth: orientation == .vertical ? .infinity : nil, alignment: orientation == .vertical ? .leading : .center)
                .background(
                    selected
                        ? resolvedTint.opacity(scheme == .dark ? 0.26 : 0.16)
                        : (hovered && !disabled ? theme.selectionFill.opacity(0.58) : Color.clear),
                    in: shape
                )
                .overlay {
                    if selected {
                        shape.strokeBorder(resolvedTint.opacity(0.36), lineWidth: config.borderWidth(0.6))
                    }
                }
                .contentShape(shape)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func separatedCell(_ option: LGToggleOption<Value>, height: CGFloat) -> some View {
        let selected = isSelected(option.value)
        let disabled = option.isDisabled || !isEnabled
        let radius = height / 2
        let shape = Capsule()
        let iconOnly = (option.title == nil || option.title?.isEmpty == true)

        return LGFocusButton(
            cornerRadius: radius,
            isEnabled: !disabled,
            accessibilityText: option.accessibilityLabel,
            interaction: .tab,
            selected: selected,
            liftsOnHover: false,
            tint: tint,
            scalesCornerRadius: false,
            showsHoverFill: false,
            action: { toggle(option.value) }
        ) { hovered in
            optionLabel(option, selected: selected, hovered: hovered, disabled: disabled)
                .padding(.horizontal, iconOnly ? 0 : config.scaledSpace(10))
                .frame(minWidth: height, minHeight: height)
                .background {
                    let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                    if selected {
                        shape.fill(resolvedTint.opacity(scheme == .dark ? 0.24 : 0.14))
                    } else if usesGlass {
                        shape.fill(
                            LinearGradient(
                                colors: scheme == .dark
                                    ? [Color.white.opacity(hovered && !disabled ? 0.14 : 0.09), Color.white.opacity(hovered && !disabled ? 0.08 : 0.04)]
                                    : [Color.white.opacity(hovered && !disabled ? 0.62 : 0.44), theme.windowBase.opacity(hovered && !disabled ? 0.34 : 0.22)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    } else {
                        shape.fill(hovered && !disabled ? theme.selectionFill.opacity(0.58) : theme.windowBase.opacity(scheme == .dark ? 0.45 : 0.65))
                    }
                }
                .overlay {
                    let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                    shape.strokeBorder(
                        selected
                            ? resolvedTint.opacity(usesGlass ? 0.36 : 0.42)
                            : (usesGlass ? Color.white.opacity(scheme == .dark ? 0.18 : 0.62) : theme.border.opacity(0.7)),
                        lineWidth: config.borderWidth(0.6)
                    )
                }
                .contentShape(shape)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func optionLabel(_ option: LGToggleOption<Value>, selected: Bool, hovered: Bool, disabled: Bool) -> some View {
        HStack(spacing: 5) {
            if let systemImage = option.systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: config.scaledFont(resolvedSize.fontSize - 0.5), weight: selected ? .semibold : .medium))
            }
            if let title = option.title, !title.isEmpty {
                Text(title)
                    .font(.system(size: config.scaledFont(resolvedSize.fontSize - 0.5), weight: selected ? .semibold : .medium, design: config.fontDesign))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(
            disabled
                ? Color.primary.opacity(0.32)
                : (selected ? resolvedTint : (hovered ? Color.primary : Color.secondary))
        )
    }
}

// MARK: - MultiSelect

/// Option descriptor for `LGMultiSelect`.
public struct LGMultiSelectOption<Value: Hashable & Sendable>: Identifiable, Hashable, Sendable {
    public let value: Value
    public let label: String
    public var subtitle: String?
    public var systemImage: String?
    public var tint: Color?
    public var isDisabled: Bool

    public var id: Value { value }

    public init(
        value: Value,
        label: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        tint: Color? = nil,
        isDisabled: Bool = false
    ) {
        self.value = value
        self.label = label
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.tint = tint
        self.isDisabled = isDisabled
    }
}

/// Searchable multi-selection dropdown with removable tag pills, `+N` overflow collapse,
/// select-all / clear-all footer, and `.lgPopoverBody()` styling.
public struct LGMultiSelect<Value: Hashable & Sendable>: View {
    public let options: [LGMultiSelectOption<Value>]
    @Binding public var selection: [Value]
    public var placeholder: String?
    public var searchPlaceholder: String?
    public var maxDisplayedTags: Int
    public var maxSelections: Int?
    public var controlSize: LGControlSize?
    public var tint: Color?

    @State private var isOpen = false
    @State private var searchQuery = ""
    @FocusState private var searchFocused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        options: [LGMultiSelectOption<Value>],
        selection: Binding<[Value]>,
        placeholder: String? = nil,
        searchPlaceholder: String? = nil,
        maxDisplayedTags: Int = 3,
        maxSelections: Int? = nil,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil
    ) {
        self.options = options
        _selection = selection
        self.placeholder = placeholder
        self.searchPlaceholder = searchPlaceholder
        self.maxDisplayedTags = max(1, maxDisplayedTags)
        self.maxSelections = maxSelections.map { max(1, $0) }
        self.controlSize = controlSize
        self.tint = tint
    }

    public init(
        options: [LGMultiSelectOption<Value>],
        selection: Binding<Set<Value>>,
        placeholder: String? = nil,
        searchPlaceholder: String? = nil,
        maxDisplayedTags: Int = 3,
        maxSelections: Int? = nil,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil
    ) {
        self.init(
            options: options,
            selection: Binding(
                get: { options.map(\.value).filter { selection.wrappedValue.contains($0) } },
                set: { selection.wrappedValue = Set($0) }
            ),
            placeholder: placeholder,
            searchPlaceholder: searchPlaceholder,
            maxDisplayedTags: maxDisplayedTags,
            maxSelections: maxSelections,
            controlSize: controlSize,
            tint: tint
        )
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var selectedOptions: [LGMultiSelectOption<Value>] {
        selection.compactMap { value in options.first { $0.value == value } }
    }

    private var filteredOptions: [LGMultiSelectOption<Value>] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return options }
        return options.filter { option in
            option.label.localizedCaseInsensitiveContains(query)
                || (option.subtitle?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    private var canSelectMore: Bool {
        maxSelections.map { selection.count < $0 } ?? true
    }

    public var body: some View {
        let minHeight = config.scaledSpace(resolvedSize.inputHeight)
        let radius = overrides.resolvedCornerRadius(fallback: LG.Radius.sm)
        let placeholderText = placeholder ?? LGStrings.text("lg.kit.multiSelect.placeholder", defaultValue: "选择一项或多项…")
        let visibleTags = Array(selectedOptions.prefix(maxDisplayedTags))
        let hiddenCount = max(0, selectedOptions.count - visibleTags.count)

        HStack(spacing: LG.Space.xs) {
            if visibleTags.isEmpty {
                Text(placeholderText)
                    .font(.system(size: config.scaledFont(resolvedSize.fontSize), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                LGFlowLayout(horizontalSpacing: 5, verticalSpacing: 4) {
                    ForEach(visibleTags) { option in
                        LGTag(
                            option.label,
                            systemImage: option.systemImage,
                            tint: option.tint ?? resolvedTint,
                            onRemove: isEnabled ? {
                                selection.removeAll { $0 == option.value }
                            } : nil
                        )
                    }
                    if hiddenCount > 0 {
                        Text("+\(hiddenCount)")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(resolvedTint)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(resolvedTint.opacity(theme.isDark ? 0.20 : 0.12), in: Capsule())
                    }
                }
            }

            Spacer(minLength: 4)

            if !selection.isEmpty && isEnabled {
                LGIconButton(
                    systemImage: "xmark.circle.fill",
                    label: LGStrings.text("lg.kit.multiSelect.clearAll", defaultValue: "清空全部"),
                    tooltip: "",
                    size: 18
                ) {
                    selection.removeAll()
                }
            }

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, config.scaledSpace(10))
        .padding(.vertical, config.scaledSpace(5))
        .frame(minHeight: minHeight)
        .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .lgControlSurface(active: isOpen && isEnabled, cornerRadius: radius)
        .opacity(isEnabled ? 1 : 0.5)
        .onTapGesture {
            if isEnabled { isOpen.toggle() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(placeholderText)
        .accessibilityValue(selectedOptions.map(\.label).joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            popoverContent
                .lgPopoverBody()
        }
        .onChange(of: isOpen) { _, open in
            if open {
                searchFocused = true
            } else {
                searchQuery = ""
            }
        }
    }

    private var popoverContent: some View {
        let selectAllTitle = LGStrings.text("lg.kit.multiSelect.selectAll", defaultValue: "全选")
        let clearAllTitle = LGStrings.text("lg.kit.multiSelect.clearAll", defaultValue: "清空全部")
        let emptyTitle = LGStrings.text("lg.kit.multiSelect.noMatches", defaultValue: "无匹配选项")

        return VStack(spacing: 0) {
            LGSearchField(
                placeholder: searchPlaceholder ?? LGStrings.text("lg.kit.multiSelect.search", defaultValue: "搜索选项…"),
                text: $searchQuery,
                identifier: "lg.kit.multiSelect.search",
                style: .compact,
                externalFocus: $searchFocused
            )
            .padding(LG.Space.sm)

            LGSoftDivider()

            if filteredOptions.isEmpty {
                Text(emptyTitle)
                    .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(filteredOptions) { option in
                            let isSelected = selection.contains(option.value)
                            let lockedByCap = !isSelected && !canSelectMore
                            let rowDisabled = option.isDisabled || lockedByCap

                            LGFocusButton(
                                cornerRadius: LG.Radius.xs,
                                isEnabled: !rowDisabled,
                                accessibilityText: option.label,
                                interaction: .row,
                                selected: isSelected,
                                liftsOnHover: false,
                                action: {
                                    toggleOption(option.value)
                                }
                            ) { hovered in
                                HStack(spacing: LG.Space.sm) {
                                    LGCheckboxTrack(isOn: isSelected)
                                    if let systemImage = option.systemImage {
                                        Image(systemName: systemImage)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(option.tint ?? (isSelected ? resolvedTint : theme.icon))
                                            .frame(width: 16)
                                    }
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(option.label)
                                            .font(.system(size: config.scaledFont(12), weight: isSelected ? .semibold : .regular, design: config.fontDesign))
                                            .foregroundStyle(.primary)
                                        if let subtitle = option.subtitle, !subtitle.isEmpty {
                                            Text(subtitle)
                                                .font(.system(size: config.scaledFont(10.5), design: config.fontDesign))
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer(minLength: 8)
                                }
                                .padding(.horizontal, LG.Space.sm)
                                .padding(.vertical, 6)
                                .background(
                                    isSelected
                                        ? (option.tint ?? resolvedTint).opacity(theme.isDark ? 0.16 : 0.10)
                                        : (hovered ? theme.selectionFill.opacity(0.58) : Color.clear),
                                    in: RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous)
                                )
                                .contentShape(Rectangle())
                            }
                            .opacity(rowDisabled ? 0.42 : 1)
                        }
                    }
                    .padding(LG.Space.xs)
                }
                .frame(maxHeight: 220)
            }

            LGSoftDivider()

            HStack(spacing: LG.Space.sm) {
                Button(selectAllTitle) {
                    selectAllVisible()
                }
                .buttonStyle(.plain)
                .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                .foregroundStyle(resolvedTint)
                .disabled(filteredOptions.allSatisfy(\.isDisabled))

                Spacer()

                Text(LGStrings.formatted("lg.kit.multiSelect.selectedCount", defaultValue: "已选 %lld 项", selection.count))
                    .font(.system(size: config.scaledFont(10.5), design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(.secondary)

                Button(clearAllTitle) {
                    selection.removeAll()
                }
                .buttonStyle(.plain)
                .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                .foregroundStyle(selection.isEmpty ? Color.secondary.opacity(0.5) : theme.danger)
                .disabled(selection.isEmpty)
            }
            .padding(.horizontal, LG.Space.md)
            .padding(.vertical, LG.Space.sm)
        }
        .frame(width: 280)
    }

    private func toggleOption(_ value: Value) {
        if let idx = selection.firstIndex(of: value) {
            selection.remove(at: idx)
        } else if canSelectMore {
            selection.append(value)
        }
    }

    private func selectAllVisible() {
        for option in filteredOptions where !option.isDisabled {
            guard !selection.contains(option.value) else { continue }
            guard canSelectMore else { break }
            selection.append(option.value)
        }
    }
}

// MARK: - Date Range Picker

/// Normalized inclusive calendar date range (`start <= end`).
public struct LGDateRange: Equatable, Hashable, Sendable {
    public var start: Date
    public var end: Date

    public init(start: Date, end: Date) {
        if start <= end {
            self.start = start
            self.end = end
        } else {
            self.start = end
            self.end = start
        }
    }
}

/// Built-in quick presets for `LGDateRangePicker`.
public enum LGDateRangePreset: String, CaseIterable, Identifiable, Sendable {
    case today
    case last7Days
    case last30Days
    case thisMonth

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: LGStrings.text("lg.kit.dateRange.today", defaultValue: "今天")
        case .last7Days: LGStrings.text("lg.kit.dateRange.last7Days", defaultValue: "最近 7 天")
        case .last30Days: LGStrings.text("lg.kit.dateRange.last30Days", defaultValue: "最近 30 天")
        case .thisMonth: LGStrings.text("lg.kit.dateRange.thisMonth", defaultValue: "本月")
        }
    }

    /// Resolves this preset to a normalized start-of-day date range relative to `reference`.
    public func resolve(relativeTo reference: Date = Date(), calendar: Calendar = .current) -> LGDateRange {
        let today = calendar.startOfDay(for: reference)
        switch self {
        case .today:
            return LGDateRange(start: today, end: today)
        case .last7Days:
            let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
            return LGDateRange(start: start, end: today)
        case .last30Days:
            let start = calendar.date(byAdding: .day, value: -29, to: today) ?? today
            return LGDateRange(start: start, end: today)
        case .thisMonth:
            let start = calendar.date(from: calendar.dateComponents([.year, .month], from: today)) ?? today
            return LGDateRange(start: start, end: today)
        }
    }
}

/// Pure day-granularity range helpers shared by `LGDateRangePicker` and unit tests.
public enum LGDateRangeMath {
    /// Normalizes two dates to start-of-day ordering (`start <= end`).
    public static func normalized(start: Date, end: Date, calendar: Calendar = .current) -> LGDateRange {
        let a = calendar.startOfDay(for: start)
        let b = calendar.startOfDay(for: end)
        return LGDateRange(start: a, end: b)
    }

    /// Returns `true` when `day` falls inclusively within `range` at day granularity.
    public static func contains(_ day: Date, in range: LGDateRange, calendar: Calendar = .current) -> Bool {
        let target = calendar.startOfDay(for: day)
        let lo = calendar.startOfDay(for: range.start)
        let hi = calendar.startOfDay(for: range.end)
        return target >= lo && target <= hi
    }

    /// Returns `true` when `day` is either the start or end day of `range`.
    public static func isBoundary(_ day: Date, in range: LGDateRange, calendar: Calendar = .current) -> Bool {
        calendar.isDate(day, inSameDayAs: range.start) || calendar.isDate(day, inSameDayAs: range.end)
    }
}

/// Two-month calendar date range picker with hover span preview, quick presets, clear action,
/// adaptive side-by-side / stacked layout, and `.lgPopoverBody()`.
public struct LGDateRangePicker: View {
    @Binding public var range: LGDateRange?
    public var placeholder: String?
    public var presets: [LGDateRangePreset]
    public var minimumDate: Date?
    public var maximumDate: Date?
    public var controlSize: LGControlSize?
    public var tint: Color?

    @State private var isOpen = false
    @State private var displayedMonth: Date
    @State private var draftStart: Date?
    @State private var hoveredDay: Date?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.isEnabled) private var isEnabled
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    public init(
        range: Binding<LGDateRange?>,
        placeholder: String? = nil,
        presets: [LGDateRangePreset] = LGDateRangePreset.allCases,
        minimumDate: Date? = nil,
        maximumDate: Date? = nil,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil
    ) {
        _range = range
        self.placeholder = placeholder
        self.presets = presets
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        self.controlSize = controlSize
        self.tint = tint
        let anchor = range.wrappedValue?.start ?? Date()
        let comps = Calendar.current.dateComponents([.year, .month], from: anchor)
        _displayedMonth = State(initialValue: Calendar.current.date(from: comps) ?? anchor)
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var secondMonth: Date {
        calendar.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
    }

    private var activePreviewRange: LGDateRange? {
        if let draftStart {
            if let hoveredDay {
                return LGDateRangeMath.normalized(start: draftStart, end: hoveredDay, calendar: calendar)
            }
            return LGDateRangeMath.normalized(start: draftStart, end: draftStart, calendar: calendar)
        }
        return range
    }

    private var formattedTriggerText: String {
        guard let range else {
            return placeholder ?? LGStrings.text("lg.kit.dateRange.placeholder", defaultValue: "选择日期范围")
        }
        let style = Date.FormatStyle(locale: locale, calendar: calendar).year().month(.twoDigits).day(.twoDigits)
        return "\(range.start.formatted(style)) – \(range.end.formatted(style))"
    }

    private var isCompactLayout: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    private func isDisabled(_ day: Date) -> Bool {
        if let minimumDate, calendar.compare(day, to: minimumDate, toGranularity: .day) == .orderedAscending {
            return true
        }
        if let maximumDate, calendar.compare(day, to: maximumDate, toGranularity: .day) == .orderedDescending {
            return true
        }
        return false
    }

    public var body: some View {
        let minHeight = config.scaledSpace(resolvedSize.inputHeight)
        let radius = overrides.resolvedCornerRadius(fallback: LG.Radius.sm)

        HStack(spacing: LG.Space.sm) {
            Image(systemName: "calendar")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.icon)

            Text(formattedTriggerText)
                .font(.system(size: config.scaledFont(resolvedSize.fontSize - 0.5), design: config.fontDesign).monospacedDigit())
                .foregroundStyle(range == nil ? .secondary : .primary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if range != nil && isEnabled {
                LGIconButton(
                    systemImage: "xmark.circle.fill",
                    label: LGStrings.text("lg.kit.dateRange.clear", defaultValue: "清除日期范围"),
                    tooltip: "",
                    size: 18
                ) {
                    range = nil
                    draftStart = nil
                }
            }
        }
        .padding(.horizontal, config.scaledSpace(10))
        .frame(minWidth: 210, minHeight: minHeight)
        .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .lgControlSurface(active: isOpen && isEnabled, cornerRadius: radius)
        .opacity(isEnabled ? 1 : 0.5)
        .onTapGesture {
            if isEnabled { isOpen.toggle() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(placeholder ?? LGStrings.text("lg.kit.dateRange.placeholder", defaultValue: "选择日期范围"))
        .accessibilityValue(formattedTriggerText)
        .accessibilityAddTraits(.isButton)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            popoverBody
                .lgPopoverBody()
        }
        .onChange(of: isOpen) { _, open in
            if open {
                if let start = range?.start {
                    let comps = calendar.dateComponents([.year, .month], from: start)
                    displayedMonth = calendar.date(from: comps) ?? start
                }
            } else {
                draftStart = nil
                hoveredDay = nil
            }
        }
        .onChange(of: range) { _, next in
            if let start = next?.start {
                let comps = calendar.dateComponents([.year, .month], from: start)
                displayedMonth = calendar.date(from: comps) ?? start
            }
        }
    }

    private var popoverBody: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            // Quick preset bar
            if !presets.isEmpty {
                LGGroup(spacing: .xs, wrap: true) {
                    ForEach(presets) { preset in
                        LGPillButton(preset.title, tone: .neutral) {
                            let raw = preset.resolve(calendar: calendar)
                            var clampedStart = raw.start
                            var clampedEnd = raw.end
                            if let minD = minimumDate.map({ calendar.startOfDay(for: $0) }) {
                                clampedStart = max(clampedStart, minD)
                                clampedEnd = max(clampedEnd, minD)
                            }
                            if let maxD = maximumDate.map({ calendar.startOfDay(for: $0) }) {
                                clampedStart = min(clampedStart, maxD)
                                clampedEnd = min(clampedEnd, maxD)
                            }
                            let resolved = LGDateRangeMath.normalized(start: clampedStart, end: clampedEnd, calendar: calendar)
                            range = resolved
                            draftStart = nil
                            hoveredDay = nil
                            let comps = calendar.dateComponents([.year, .month], from: resolved.start)
                            displayedMonth = calendar.date(from: comps) ?? resolved.start
                            isOpen = false
                        }
                    }
                    if range != nil || draftStart != nil {
                        LGPillButton(LGStrings.text("lg.kit.dateRange.clearAction", defaultValue: "清除"), tone: .danger) {
                            range = nil
                            draftStart = nil
                            hoveredDay = nil
                        }
                    }
                }
                LGSoftDivider()
            }

            // Month navigation header
            HStack {
                LGIconButton(
                    systemImage: "chevron.backward",
                    label: LGStrings.text("lg.calendar.previousMonth", defaultValue: "上个月"),
                    tooltip: "",
                    size: 24
                ) {
                    shiftMonths(-1)
                }
                Spacer()
                if draftStart != nil {
                    Text(LGStrings.text("lg.kit.dateRange.pickEnd", defaultValue: "请选择结束日期"))
                        .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                        .foregroundStyle(resolvedTint)
                }
                Spacer()
                LGIconButton(
                    systemImage: "chevron.forward",
                    label: LGStrings.text("lg.calendar.nextMonth", defaultValue: "下个月"),
                    tooltip: "",
                    size: 24
                ) {
                    shiftMonths(1)
                }
            }

            if isCompactLayout {
                VStack(spacing: LG.Space.md) {
                    monthGrid(displayedMonth)
                    LGSoftDivider()
                    monthGrid(secondMonth)
                }
            } else {
                HStack(alignment: .top, spacing: LG.Space.lg) {
                    monthGrid(displayedMonth)
                    LGSoftVerticalDivider()
                    monthGrid(secondMonth)
                }
            }
        }
        .padding(LG.Space.md)
    }

    private func monthGrid(_ month: Date) -> some View {
        let cells = LGCalendarMath.monthCells(for: month, calendar: calendar)
        let symbols = LGCalendarMath.orderedWeekdaySymbols(calendar: calendar)
        let cellSize = config.scaledSpace(28)
        let title = month.formatted(Date.FormatStyle(locale: locale, calendar: calendar).year().month(.wide))

        return VStack(spacing: LG.Space.sm) {
            Text(title)
                .font(.system(size: config.scaledFont(12), weight: .semibold, design: config.fontDesign).monospacedDigit())
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 3) {
                ForEach(Array(symbols.enumerated()), id: \.offset) { _, sym in
                    Text(sym)
                        .font(.system(size: config.scaledFont(10), weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(height: 20)
                        .accessibilityHidden(true)
                }

                ForEach(Array(cells.enumerated()), id: \.offset) { _, maybeDay in
                    if let day = maybeDay {
                        rangeDayCell(day, size: cellSize)
                    } else {
                        Color.clear.frame(height: cellSize)
                    }
                }
            }
        }
        .frame(width: config.scaledSpace(224))
    }

    private func rangeDayCell(_ day: Date, size: CGFloat) -> some View {
        let disabled = isDisabled(day)
        let preview = activePreviewRange
        let inRange = preview.map { LGDateRangeMath.contains(day, in: $0, calendar: calendar) } ?? false
        let isStart = preview.map { calendar.isDate(day, inSameDayAs: $0.start) } ?? false
        let isEnd = preview.map { calendar.isDate(day, inSameDayAs: $0.end) } ?? false
        let isBoundary = isStart || isEnd
        let isToday = calendar.isDateInToday(day)
        let isSingleDay = isStart && isEnd

        return Button {
            guard !disabled else { return }
            selectDay(day)
        } label: {
            ZStack {
                if inRange && !isSingleDay {
                    HStack(spacing: 0) {
                        Rectangle().fill(isStart ? Color.clear : resolvedTint.opacity(theme.isDark ? 0.22 : 0.14))
                        Rectangle().fill(isEnd ? Color.clear : resolvedTint.opacity(theme.isDark ? 0.22 : 0.14))
                    }
                    .frame(height: size - 4)
                }

                Text("\(calendar.component(.day, from: day))")
                    .font(.system(size: config.scaledFont(11.5), weight: (isBoundary || isToday) ? .semibold : .regular, design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(
                        isBoundary
                            ? Color.white
                            : (isToday ? resolvedTint : (disabled ? Color.primary.opacity(0.32) : Color.primary))
                    )
                    .frame(width: size - 2, height: size - 2)
                    .background {
                        if isBoundary {
                            Circle().fill(resolvedTint)
                        } else if isToday {
                            Circle().strokeBorder(resolvedTint.opacity(0.55), lineWidth: 1)
                        }
                    }
            }
            .frame(maxWidth: .infinity)
            .frame(height: size)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .onHover { hovering in
            if hovering && !disabled {
                hoveredDay = day
            } else if hoveredDay.map({ calendar.isDate($0, inSameDayAs: day) }) == true {
                hoveredDay = nil
            }
        }
        .accessibilityLabel(day.formatted(Date.FormatStyle(date: .complete, time: .omitted, locale: locale, calendar: calendar)))
        .accessibilityAddTraits(isBoundary ? .isSelected : [])
    }

    private func selectDay(_ day: Date) {
        let clean = calendar.startOfDay(for: day)
        if let start = draftStart {
            range = LGDateRangeMath.normalized(start: start, end: clean, calendar: calendar)
            draftStart = nil
            hoveredDay = nil
            isOpen = false
        } else {
            draftStart = clean
            hoveredDay = clean
        }
    }

    private func shiftMonths(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
        }
    }
}

// MARK: - Segmented Time Input

/// Value type representing wall-clock time (`00:00:00` – `23:59:59`) with 12h/24h conversion
/// and wrap-around arithmetic.
public struct LGTimeValue: Equatable, Hashable, Sendable {
    public var hour: Int
    public var minute: Int
    public var second: Int

    public init(hour: Int = 9, minute: Int = 0, second: Int = 0) {
        self.hour = Self.wrap(hour, modulo: 24)
        self.minute = Self.wrap(minute, modulo: 60)
        self.second = Self.wrap(second, modulo: 60)
    }

    public init(date: Date, calendar: Calendar = .current) {
        let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
        self.init(hour: comps.hour ?? 0, minute: comps.minute ?? 0, second: comps.second ?? 0)
    }

    /// 12-hour clock display hour in `1...12`.
    public var hour12: Int {
        let rem = hour % 12
        return rem == 0 ? 12 : rem
    }

    /// `true` for PM (`12...23`), `false` for AM (`0...11`).
    public var isPM: Bool {
        hour >= 12
    }

    /// Returns a copy with AM/PM toggled (`+12` or `-12` hours).
    public func togglingMeridiem() -> LGTimeValue {
        LGTimeValue(hour: (hour + 12) % 24, minute: minute, second: second)
    }

    /// Returns a copy setting the 12-hour value (`1...12`) while preserving AM/PM.
    public func settingHour12(_ newHour12: Int, isPM: Bool? = nil) -> LGTimeValue {
        let clamped = max(1, min(12, newHour12))
        let pm = isPM ?? self.isPM
        let h24: Int = switch (clamped, pm) {
        case (12, false): 0
        case (12, true): 12
        case (let h, true): h + 12
        case (let h, false): h
        }
        return LGTimeValue(hour: h24, minute: minute, second: second)
    }

    /// Adjusts individual fields with independent wrap-around (`23 + 1 -> 0`, `0 - 1 -> 23`, etc.).
    public func adjusting(hour dHour: Int = 0, minute dMinute: Int = 0, second dSecond: Int = 0) -> LGTimeValue {
        LGTimeValue(
            hour: Self.wrap(hour + dHour, modulo: 24),
            minute: Self.wrap(minute + dMinute, modulo: 60),
            second: Self.wrap(second + dSecond, modulo: 60)
        )
    }

    /// Formats the time as `HH:mm`, `HH:mm:ss`, `hh:mm AM`, or `hh:mm:ss PM`.
    public func formatted(showsSeconds: Bool = false, uses24Hour: Bool = true) -> String {
        let h = uses24Hour ? hour : hour12
        let base = showsSeconds
            ? String(format: "%02d:%02d:%02d", h, minute, second)
            : String(format: "%02d:%02d", h, minute)
        if uses24Hour {
            return base
        }
        return "\(base) \(isPM ? "PM" : "AM")"
    }

    private static func wrap(_ value: Int, modulo: Int) -> Int {
        let r = value % modulo
        return r < 0 ? r + modulo : r
    }
}

/// Segmented numeric time input (`HH : MM [: SS] [AM/PM]`) supporting direct digit typing,
/// `↑`/`↓` wrap-around stepping, `←`/`→` segment navigation, and a quick popover picker.
public struct LGTimeInput: View {
    public enum Segment: Int, CaseIterable, Hashable, Sendable {
        case hour
        case minute
        case second
        case meridiem
    }

    @Binding public var value: LGTimeValue
    public var showsSeconds: Bool
    public var uses24Hour: Bool
    public var controlSize: LGControlSize?
    public var tint: Color?

    @State private var activeSegment: Segment? = nil
    @State private var digitBuffer: String = ""
    @State private var isPopoverOpen = false
    @FocusState private var isFocused: Bool

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgFocusVisible) private var focusVisible
    @Environment(\.isEnabled) private var isEnabled

    public init(
        value: Binding<LGTimeValue>,
        showsSeconds: Bool = false,
        uses24Hour: Bool = true,
        controlSize: LGControlSize? = nil,
        tint: Color? = nil
    ) {
        _value = value
        self.showsSeconds = showsSeconds
        self.uses24Hour = uses24Hour
        self.controlSize = controlSize
        self.tint = tint
    }

    private var resolvedSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: .regular)
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(explicit: tint, fallback: theme.accent)
    }

    private var availableSegments: [Segment] {
        var list: [Segment] = [.hour, .minute]
        if showsSeconds { list.append(.second) }
        if !uses24Hour { list.append(.meridiem) }
        return list
    }

    public var body: some View {
        let minHeight = config.scaledSpace(resolvedSize.inputHeight)
        let radius = overrides.resolvedCornerRadius(fallback: LG.Radius.sm)

        HStack(spacing: 3) {
            segmentPill(
                String(format: "%02d", uses24Hour ? value.hour : value.hour12),
                segment: .hour,
                label: LGStrings.text("lg.kit.timeInput.hour", defaultValue: "小时")
            )
            colonSeparator
            segmentPill(
                String(format: "%02d", value.minute),
                segment: .minute,
                label: LGStrings.text("lg.kit.timeInput.minute", defaultValue: "分钟")
            )
            if showsSeconds {
                colonSeparator
                segmentPill(
                    String(format: "%02d", value.second),
                    segment: .second,
                    label: LGStrings.text("lg.kit.timeInput.second", defaultValue: "秒")
                )
            }
            if !uses24Hour {
                segmentPill(
                    value.isPM
                        ? LGStrings.text("lg.kit.timeInput.pm", defaultValue: "下午")
                        : LGStrings.text("lg.kit.timeInput.am", defaultValue: "上午"),
                    segment: .meridiem,
                    label: LGStrings.text("lg.kit.timeInput.meridiem", defaultValue: "上午/下午")
                )
                .padding(.leading, 3)
            }

            Spacer(minLength: 6)

            LGIconButton(
                systemImage: "clock",
                label: LGStrings.text("lg.kit.timeInput.openPicker", defaultValue: "打开时间选择器"),
                tooltip: "",
                size: 20
            ) {
                isPopoverOpen.toggle()
            }
            .popover(isPresented: $isPopoverOpen, arrowEdge: .bottom) {
                quickPickerPopover
                    .lgPopoverBody()
            }
        }
        .padding(.horizontal, config.scaledSpace(9))
        .frame(minHeight: minHeight)
        .lgControlSurface(active: ((isFocused && (focusVisible || activeSegment != nil)) || isPopoverOpen) && isEnabled, cornerRadius: radius)
        .focusable(isEnabled)
        .focused($isFocused)
        .focusEffectDisabled()
        .onChange(of: isFocused) { _, focused in
            if focused && focusVisible && activeSegment == nil {
                activeSegment = .hour
            } else if !focused {
                activeSegment = nil
                digitBuffer = ""
            }
        }
        .onKeyPress(.upArrow) {
            adjustActiveSegment(by: 1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            adjustActiveSegment(by: -1)
            return .handled
        }
        .onKeyPress(.leftArrow) {
            moveSegment(by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            moveSegment(by: 1)
            return .handled
        }
        .onKeyPress(characters: .decimalDigits) { press in
            handleDigitInput(press.characters)
        }
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(LGStrings.text("lg.kit.timeInput.label", defaultValue: "时间输入"))
        .accessibilityValue(value.formatted(showsSeconds: showsSeconds, uses24Hour: uses24Hour))
    }

    private var colonSeparator: some View {
        Text(":")
            .font(.system(size: config.scaledFont(resolvedSize.fontSize), weight: .semibold).monospacedDigit())
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }

    private func segmentPill(_ text: String, segment: Segment, label: String) -> some View {
        let selected = isFocused && activeSegment == segment
        return Button {
            guard isEnabled else { return }
            isFocused = true
            digitBuffer = ""
            if segment == .meridiem && activeSegment == .meridiem {
                value = value.togglingMeridiem()
            }
            activeSegment = segment
        } label: {
            Text(text)
                .font(.system(size: config.scaledFont(resolvedSize.fontSize), weight: selected ? .semibold : .medium, design: config.fontDesign).monospacedDigit())
                .foregroundStyle(selected ? .white : .primary)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    selected ? resolvedTint : Color.clear,
                    in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) \(text)")
    }

    private func moveSegment(by delta: Int) {
        let segs = availableSegments
        guard !segs.isEmpty else { return }
        digitBuffer = ""
        guard let current = activeSegment, let idx = segs.firstIndex(of: current) else {
            activeSegment = segs.first
            return
        }
        let next = (idx + delta + segs.count) % segs.count
        activeSegment = segs[next]
    }

    private func adjustActiveSegment(by delta: Int) {
        guard isEnabled else { return }
        let segment = activeSegment ?? .hour
        activeSegment = segment
        digitBuffer = ""
        switch segment {
        case .hour:
            value = value.adjusting(hour: delta)
        case .minute:
            value = value.adjusting(minute: delta)
        case .second:
            value = value.adjusting(second: delta)
        case .meridiem:
            value = value.togglingMeridiem()
        }
    }

    private func handleDigitInput(_ chars: String) -> KeyPress.Result {
        guard isEnabled, let digit = chars.first, digit.isASCII, digit.isNumber else { return .ignored }
        let segment = activeSegment ?? .hour
        activeSegment = segment
        guard segment != .meridiem else { return .ignored }

        let nextBuffer = digitBuffer.count >= 2 ? String(digit) : digitBuffer + String(digit)
        guard let number = Int(nextBuffer) else { return .ignored }

        switch segment {
        case .hour:
            if uses24Hour {
                let clamped = min(23, number)
                value = LGTimeValue(hour: clamped, minute: value.minute, second: value.second)
                if nextBuffer.count == 2 || number > 2 {
                    digitBuffer = ""
                    moveSegment(by: 1)
                } else {
                    digitBuffer = nextBuffer
                }
            } else {
                let clamped = max(1, min(12, number == 0 ? 12 : number))
                value = value.settingHour12(clamped)
                if nextBuffer.count == 2 || number > 1 {
                    digitBuffer = ""
                    moveSegment(by: 1)
                } else {
                    digitBuffer = nextBuffer
                }
            }
        case .minute:
            let clamped = min(59, number)
            value = LGTimeValue(hour: value.hour, minute: clamped, second: value.second)
            if nextBuffer.count == 2 || number > 5 {
                digitBuffer = ""
                if showsSeconds || !uses24Hour { moveSegment(by: 1) }
            } else {
                digitBuffer = nextBuffer
            }
        case .second:
            let clamped = min(59, number)
            value = LGTimeValue(hour: value.hour, minute: value.minute, second: clamped)
            if nextBuffer.count == 2 || number > 5 {
                digitBuffer = ""
                if !uses24Hour { moveSegment(by: 1) }
            } else {
                digitBuffer = nextBuffer
            }
        case .meridiem:
            break
        }
        return .handled
    }

    private var quickPickerPopover: some View {
        let hourBinding = Binding<Int>(
            get: { uses24Hour ? value.hour : value.hour12 },
            set: { newVal in
                if uses24Hour {
                    value = LGTimeValue(hour: newVal, minute: value.minute, second: value.second)
                } else {
                    value = value.settingHour12(newVal)
                }
            }
        )
        let minuteBinding = Binding<Int>(
            get: { value.minute },
            set: { value = LGTimeValue(hour: value.hour, minute: $0, second: value.second) }
        )
        let secondBinding = Binding<Int>(
            get: { value.second },
            set: { value = LGTimeValue(hour: value.hour, minute: value.minute, second: $0) }
        )

        return VStack(alignment: .leading, spacing: LG.Space.md) {
            HStack(spacing: LG.Space.sm) {
                LGStepper(value: hourBinding, in: uses24Hour ? 0...23 : 1...12, unitSuffix: "h")
                LGStepper(value: minuteBinding, in: 0...59, unitSuffix: "m")
                if showsSeconds {
                    LGStepper(value: secondBinding, in: 0...59, unitSuffix: "s")
                }
            }

            if !uses24Hour {
                LGSegmentedControl(
                    options: [
                        LGSegmentedOption(value: false, label: LGStrings.text("lg.kit.timeInput.am", defaultValue: "上午")),
                        LGSegmentedOption(value: true, label: LGStrings.text("lg.kit.timeInput.pm", defaultValue: "下午")),
                    ],
                    selection: Binding(
                        get: { value.isPM },
                        set: { pm in
                            if pm != value.isPM {
                                value = value.togglingMeridiem()
                            }
                        }
                    ),
                    controlSize: .small,
                    fullWidth: true
                )
            }

            LGSoftDivider()

            HStack(spacing: LG.Space.xs) {
                LGPillButton(LGStrings.text("lg.kit.timeInput.now", defaultValue: "现在"), tone: .accent) {
                    value = LGTimeValue(date: Date())
                }
                LGPillButton("09:00", tone: .neutral) {
                    value = LGTimeValue(hour: 9, minute: 0, second: 0)
                }
                LGPillButton("12:00", tone: .neutral) {
                    value = LGTimeValue(hour: 12, minute: 0, second: 0)
                }
                LGPillButton("18:00", tone: .neutral) {
                    value = LGTimeValue(hour: 18, minute: 0, second: 0)
                }
            }
        }
        .padding(LG.Space.md)
    }
}
