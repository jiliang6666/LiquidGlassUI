import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

/// Grouped settings container card matching the optical glass language without live blur nesting.
public struct LGSettingsSectionCard<Content: View>: View {
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let pad = config.scaledSpace(LG.Space.md)
        let radius = config.scaledRadius(LG.Radius.lg)
        Group {
            if usesGlass {
                content
                    .padding(pad)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lgCard(radius: LG.Radius.lg)
            } else {
                content
                    .padding(pad)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        theme.windowBase.opacity(reduceTransparency ? 1 : 0.88),
                        in: RoundedRectangle(cornerRadius: radius, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(theme.border.opacity(0.35), lineWidth: config.borderWidth(0.5))
                    }
            }
        }
    }
}

/// Two-column aligned settings form row (fixed label column + fixed control width on desktop).
public struct LGSettingsFormRow<Label: View, Control: View>: View {
    public let alignment: VerticalAlignment
    public let labelWidth: CGFloat
    public let controlWidth: CGFloat
    public let labelTopPadding: CGFloat
    public let verticalPadding: CGFloat
    private let label: Label
    private let control: Control

    public init(
        alignment: VerticalAlignment = .center,
        labelWidth: CGFloat = LGSettingsFormMetrics.defaultLabelColumn,
        controlWidth: CGFloat = LGSettingsFormMetrics.defaultInputWidth,
        labelTopPadding: CGFloat = 0,
        verticalPadding: CGFloat = 0,
        @ViewBuilder label: () -> Label,
        @ViewBuilder control: () -> Control
    ) {
        self.alignment = alignment
        self.labelWidth = labelWidth
        self.controlWidth = controlWidth
        self.labelTopPadding = labelTopPadding
        self.verticalPadding = verticalPadding
        self.label = label()
        self.control = control()
    }

    public var body: some View {
        #if os(macOS)
        HStack(alignment: alignment, spacing: LG.Space.lg) {
            label
                .frame(width: labelWidth, alignment: .leading)
                .padding(.top, labelTopPadding)
            control
                .frame(width: controlWidth, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, verticalPadding)
        #else
        VStack(alignment: .leading, spacing: LG.Space.sm) {
            label
            control
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, verticalPadding)
        #endif
    }
}

/// Sentence-case settings subsection heading paired with an accent symbol.
public struct LGSettingsSubsectionHeading: View {
    public let title: String
    public var systemImage: String?
    public var fillsWidth: Bool
    @Environment(\.lgThemeTokens) private var theme

    public init(title: String, systemImage: String? = nil, fillsWidth: Bool = true) {
        self.title = title
        self.systemImage = systemImage
        self.fillsWidth = fillsWidth
    }

    public var body: some View {
        HStack(spacing: LG.Space.sm) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(LG.Font.body.weight(.semibold))
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)
            if fillsWidth {
                Spacer(minLength: 0)
            }
        }
    }
}

/// Collapsible settings section with rotating chevron, optional count capsule, and trailing accessory.
public struct LGSettingsCollapsibleSection<Content: View, Accessory: View>: View {
    public let title: String
    public var systemImage: String?
    public var count: Int?
    public let isExpanded: Bool
    public let onToggle: () -> Void
    private let accessory: Accessory
    private let content: Content

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        title: String,
        systemImage: String? = nil,
        count: Int? = nil,
        isExpanded: Bool,
        onToggle: @escaping () -> Void,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.count = count
        self.isExpanded = isExpanded
        self.onToggle = onToggle
        self.accessory = accessory()
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if isExpanded {
                content
                    .padding(.top, 10)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : LG.Motion.content, value: isExpanded)
    }

    private var header: some View {
        HStack(spacing: LG.Space.sm) {
            LGFocusButton(
                accessibilityText: isExpanded
                    ? LGStrings.formatted("lg.section.collapse", defaultValue: "收起%@", title)
                    : LGStrings.formatted("lg.section.expand", defaultValue: "展开%@", title),
                kind: .borderless,
                size: .small,
                action: onToggle
            ) { _ in
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(theme.icon)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .animation(reduceMotion ? nil : LG.Motion.content, value: isExpanded)
                    .frame(width: 14, height: 14)
                    .contentShape(Rectangle())
            }
            .accessibilityValue(
                isExpanded
                    ? LGStrings.text("lg.common.expanded", defaultValue: "已展开")
                    : LGStrings.text("lg.common.collapsed", defaultValue: "已收起")
            )

            LGSettingsSubsectionHeading(title: title, systemImage: systemImage, fillsWidth: false)

            if let count {
                Text("\(count)")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.primary.opacity(0.055), in: Capsule())
            }

            Spacer(minLength: LG.Space.sm)
            accessory
        }
    }
}

public extension LGSettingsCollapsibleSection where Accessory == EmptyView {
    init(
        title: String,
        systemImage: String? = nil,
        count: Int? = nil,
        isExpanded: Bool,
        onToggle: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title,
            systemImage: systemImage,
            count: count,
            isExpanded: isExpanded,
            onToggle: onToggle,
            accessory: { EmptyView() },
            content: content
        )
    }
}
