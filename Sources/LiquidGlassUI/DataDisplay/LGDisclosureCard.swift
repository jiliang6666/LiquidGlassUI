import SwiftUI

/// General-purpose glass accordion/disclosure card with animated chevron, full-width header hover, and Reduce Motion support.
public struct LGDisclosureCard<Accessory: View, Content: View>: View {
    public let title: String
    public var subtitle: String?
    public var systemImage: String?
    @Binding public var isExpanded: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var accessory: () -> Accessory
    @ViewBuilder public var content: () -> Content

    @State private var isHeaderHovered = false
    @State private var isHeaderFocused = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgFocusVisible) private var focusVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        isExpanded: Binding<Bool>,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder accessory: @escaping () -> Accessory = { EmptyView() },
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        _isExpanded = isExpanded
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.accessory = accessory
        self.content = content
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let pad = config.scaledSpace(LG.Space.md)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        let radiusResolution = LGTaskProgressMath.resolvedCardRadius(
            explicit: cornerRadius,
            override: overrides.cornerRadius,
            base: LG.Radius.md,
            config: config
        )
        let effectiveRadius = radiusResolution.effectiveRadius
        let cardConfig: LGComponentConfig = {
            guard let custom = radiusResolution.explicitOverride else { return config }
            var next = config
            next.customCardRadius = custom
            return next
        }()
        let scale = overrides.resolvedAnimationScale()
        let allowsMotion = !reduceMotion && config.motion != .instant && scale > 0
        let contentAnimation: Animation? = allowsMotion
            ? (scale == 1 ? LG.Motion.content : LG.Motion.content.speed(1 / scale))
            : nil
        let hoverAnimation: Animation? = allowsMotion
            ? LGMotion.easeOut(overrides.scaledDuration(0.14))
            : nil
        let showHeaderFocus = isHeaderFocused && focusVisible

        let cardContent = VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: LG.Space.sm) {
                LGFocusButton(
                    cornerRadius: effectiveRadius,
                    accessibilityText: isExpanded
                        ? LGStrings.formatted("lg.section.collapse", defaultValue: "收起%@", title)
                        : LGStrings.formatted("lg.section.expand", defaultValue: "展开%@", title),
                    interaction: .row,
                    liftsOnHover: false,
                    parentHandlesFeedback: true,
                    onFocusChange: { isHeaderFocused = $0 },
                    scalesCornerRadius: false,
                    action: {
                        withAnimation(contentAnimation) {
                            isExpanded.toggle()
                        }
                    }
                ) { _ in
                    HStack(spacing: LG.Space.sm) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.icon)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .frame(width: 14, height: 14)
                        if let systemImage {
                            Image(systemName: systemImage)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(resolvedTint)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title)
                                .font(.system(size: config.scaledFont(13), weight: .semibold, design: config.fontDesign))
                                .foregroundStyle(.primary)
                            if let subtitle, !subtitle.isEmpty {
                                Text(subtitle)
                                    .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: LG.Space.sm)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .accessibilityValue(
                    isExpanded
                        ? LGStrings.text("lg.common.expanded", defaultValue: "已展开")
                        : LGStrings.text("lg.common.collapsed", defaultValue: "已收起")
                )

                accessory()
            }
            .padding(.top, contentInsets.top)
            .padding(.bottom, isExpanded ? max(LG.Space.sm, contentInsets.top * 0.85) : contentInsets.bottom)
            .padding(.leading, contentInsets.leading)
            .padding(.trailing, contentInsets.trailing)
            .contentShape(Rectangle())
            .background {
                let headerFill: Color = if showHeaderFocus {
                    theme.focusRing.opacity(0.14)
                } else if isHeaderHovered {
                    theme.selectionFill.opacity(0.50)
                } else {
                    .clear
                }
                Rectangle()
                    .fill(headerFill)
                    .allowsHitTesting(false)
            }
            .animation(hoverAnimation, value: isHeaderHovered)
            .animation(hoverAnimation, value: showHeaderFocus)
            .onHover { isHeaderHovered = $0 }

            if isExpanded {
                LGSoftDivider()
                    .padding(.horizontal, contentInsets.leading)
                content()
                    .padding(.top, LG.Space.sm)
                    .padding(.leading, contentInsets.leading)
                    .padding(.trailing, contentInsets.trailing)
                    .padding(.bottom, contentInsets.bottom)
                    .transition(.opacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous))

        Group {
            if radiusResolution.explicitOverride != nil {
                cardContent.background {
                    Color.clear.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint)
                        .environment(\.lgComponentConfig, cardConfig)
                }
            } else {
                cardContent.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint)
            }
        }
        .animation(contentAnimation, value: isExpanded)
    }
}
