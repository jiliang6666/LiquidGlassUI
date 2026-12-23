import SwiftUI

/// General-purpose glass accordion/disclosure card with animated chevron and Reduce Motion support.
public struct LGDisclosureCard<Accessory: View, Content: View>: View {
    public let title: String
    public var subtitle: String?
    public var systemImage: String?
    @Binding public var isExpanded: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var accessory: () -> Accessory
    @ViewBuilder public var content: () -> Content

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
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
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let cardConfig: LGComponentConfig = {
            var next = config
            next.customCardRadius = explicitRadius
            return next
        }()
        let scale = overrides.resolvedAnimationScale()
        let contentAnimation: Animation? = (reduceMotion || config.motion == .instant || scale == 0)
            ? nil
            : (scale == 1 ? LG.Motion.content : LG.Motion.content.speed(1 / scale))
        let cardContent = VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: LG.Space.sm) {
                LGFocusButton(
                    cornerRadius: LG.Radius.sm,
                    accessibilityText: isExpanded
                        ? LGStrings.formatted("lg.section.collapse", defaultValue: "收起%@", title)
                        : LGStrings.formatted("lg.section.expand", defaultValue: "展开%@", title),
                    liftsOnHover: false,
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
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .accessibilityValue(
                    isExpanded
                        ? LGStrings.text("lg.common.expanded", defaultValue: "已展开")
                        : LGStrings.text("lg.common.collapsed", defaultValue: "已收起")
                )

                accessory()
            }

            if isExpanded {
                LGSoftDivider()
                    .padding(.vertical, LG.Space.sm)
                content()
                    .transition(.opacity)
            }
        }
        .padding(contentInsets)

        Group {
            if explicitRadius != nil {
                cardContent.background {
                    Color.clear.lgCard(radius: LG.Radius.md, tint: tint)
                        .environment(\.lgComponentConfig, cardConfig)
                }
            } else {
                cardContent.lgCard(radius: LG.Radius.md, tint: tint)
            }
        }
        .animation(contentAnimation, value: isExpanded)
    }
}
