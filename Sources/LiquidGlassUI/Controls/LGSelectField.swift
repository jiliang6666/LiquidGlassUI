import SwiftUI

/// Generic option item for `LGSelectField`.
public struct LGSelectOption<Value: Hashable & Sendable>: Identifiable, Hashable, Sendable {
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

/// Fully custom themed dropdown selector matching text-field surface, height, and focus ring.
/// Supports generic `Hashable` values and keyboard navigation inside the glass popover.
public struct LGSelectField<Value: Hashable & Sendable>: View {
    public let options: [LGSelectOption<Value>]
    @Binding public var selection: Value
    public var placeholder: String
    public var height: CGFloat?
    public var minWidth: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgFocusVisible) private var focusVisible
    @Environment(\.isEnabled) private var isEnabled
    @State private var isOpen = false
    @State private var hovered = false
    @State private var measuredListHeight: CGFloat = 0
    @FocusState private var focused: Bool

    public init(
        options: [LGSelectOption<Value>],
        selection: Binding<Value>,
        placeholder: String? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        self.options = options
        _selection = selection
        self.placeholder = placeholder ?? LGStrings.text("lg.common.selectPlaceholder", defaultValue: "请选择")
        self.height = height
        self.minWidth = minWidth
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    private var selectedOption: LGSelectOption<Value>? {
        options.first { $0.value == selection }
    }

    public var body: some View {
        #if os(iOS)
        let baseBodySize: CGFloat = 14
        let baseCalloutSize: CGFloat = 13
        #else
        let baseBodySize: CGFloat = 13
        let baseCalloutSize: CGFloat = 12
        #endif
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let surfaceTint = tint ?? overrides.tint
        let effectiveAccent = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let effectiveHeight: CGFloat? = (height ?? overrides.controlHeight).map {
            overrides.resolvedControlHeight(explicit: $0, fallback: config.scaledSpace(LG.Layout.controlHeight))
        }
        let effectiveMinWidth: CGFloat? = minWidth.map { $0.isFinite ? max(0, $0) : 0 }
        let verticalPadding = effectiveHeight == nil ? config.scaledSpace(8) : 0
        let defaultInsets = EdgeInsets(
            top: verticalPadding,
            leading: config.scaledSpace(11),
            bottom: verticalPadding,
            trailing: config.scaledSpace(11)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)
        let rowRadius = config.scaledRadius(LG.Radius.sm)

        return Button {
            if isEnabled { isOpen.toggle() }
        } label: {
            HStack(spacing: config.scaledSpace(6)) {
                if let icon = selectedOption?.systemImage {
                    Image(systemName: icon)
                        .font(.system(size: config.scaledFont(12), weight: .medium))
                        .foregroundStyle(theme.icon)
                }
                Text(selectedOption?.label ?? placeholder)
                    .font(.system(size: config.scaledFont(baseBodySize), design: config.fontDesign))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(insets)
            .frame(minWidth: effectiveMinWidth, minHeight: effectiveHeight)
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .focusable(isEnabled)
        .focused($focused)
        .focusEffectDisabled()
        .lgControlSurface(
            active: ((focused && focusVisible) || isOpen) && isEnabled,
            cornerRadius: LG.Radius.sm,
            cornerRadiusOverride: cornerRadius,
            tint: surfaceTint
        )
        .onHover { hovered = $0 && isEnabled }
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            let maxPopoverHeight: CGFloat = 280
            let estimatedHeight = min(maxPopoverHeight, CGFloat(max(1, options.count)) * 32 + config.scaledSpace(12))
            let resolvedHeight = measuredListHeight > 0 ? min(measuredListHeight, maxPopoverHeight) : estimatedHeight
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(options) { option in
                        let isSelected = option.value == selection
                        LGFocusButton(
                            cornerRadius: rowRadius,
                            isEnabled: !option.isDisabled,
                            accessibilityText: option.label,
                            interaction: .row,
                            selected: isSelected,
                            liftsOnHover: false,
                            scalesCornerRadius: false,
                            action: {
                                selection = option.value
                                isOpen = false
                            }
                        ) { rowHovered in
                            let rowFill: Color = {
                                if let surfaceTint {
                                    return isSelected
                                        ? surfaceTint.opacity(theme.isDark ? 0.22 : 0.14)
                                        : (rowHovered ? surfaceTint.opacity(theme.isDark ? 0.14 : 0.09) : .clear)
                                }
                                return isSelected ? theme.selectionFill : (rowHovered ? theme.selectionFill.opacity(0.58) : .clear)
                            }()
                            HStack(spacing: config.scaledSpace(8)) {
                                if let icon = option.systemImage {
                                    Image(systemName: icon)
                                        .font(.system(size: config.scaledFont(12), weight: .medium))
                                        .foregroundStyle(isSelected ? effectiveAccent : theme.icon)
                                        .frame(width: 16)
                                }
                                Text(option.label)
                                    .font(.system(size: config.scaledFont(baseCalloutSize), weight: isSelected ? .semibold : .regular, design: config.fontDesign))
                                Spacer(minLength: 12)
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(effectiveAccent)
                                }
                            }
                            .padding(.horizontal, config.scaledSpace(10))
                            .padding(.vertical, config.scaledSpace(6))
                            .background(
                                rowFill,
                                in: RoundedRectangle(cornerRadius: rowRadius, style: .continuous)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: rowRadius, style: .continuous))
                        }
                        .opacity(option.isDisabled ? 0.4 : 1)
                    }
                }
                .padding(config.scaledSpace(6))
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    if abs(measuredListHeight - height) > 0.5 {
                        measuredListHeight = height
                    }
                }
            }
            .frame(minWidth: max(180, effectiveMinWidth ?? 0), idealHeight: resolvedHeight, maxHeight: maxPopoverHeight)
            .fixedSize(horizontal: false, vertical: measuredListHeight > 0 && measuredListHeight <= maxPopoverHeight)
            .lgPopoverBody()
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(selectedOption?.label ?? placeholder)
        .accessibilityAddTraits(.isButton)
        #if os(macOS)
        .onKeyPress(.downArrow) {
            guard isEnabled else { return .ignored }
            moveSelection(by: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            guard isEnabled else { return .ignored }
            moveSelection(by: -1)
            return .handled
        }
        .onKeyPress(.return) {
            guard isEnabled else { return .ignored }
            isOpen.toggle()
            return .handled
        }
        .onKeyPress(.escape) {
            guard isOpen else { return .ignored }
            isOpen = false
            return .handled
        }
        #endif
    }

    private func moveSelection(by delta: Int) {
        let enabledOptions = options.filter { !$0.isDisabled }
        guard !enabledOptions.isEmpty else { return }
        guard let currentIndex = enabledOptions.firstIndex(where: { $0.value == selection }) else {
            selection = enabledOptions[0].value
            return
        }
        let nextIndex = (currentIndex + delta + enabledOptions.count) % enabledOptions.count
        selection = enabledOptions[nextIndex].value
    }
}
