import SwiftUI

/// Unified empty/unavailable state combining haloed icon, title, message, and optional action.
public struct LGEmptyState<Actions: View>: View {
    public enum Style: Sendable {
        case standard
        case compact
    }

    public let systemImage: String
    public let title: String
    public var messages: [String]
    public var accent: Color?
    public var style: Style
    public var cardWrapped: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var actions: () -> Actions

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    public init(
        systemImage: String,
        title: String,
        messages: [String] = [],
        accent: Color? = nil,
        style: Style = .standard,
        cardWrapped: Bool = false,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.systemImage = systemImage
        self.title = title
        self.messages = messages
        self.accent = accent
        self.style = style
        self.cardWrapped = cardWrapped
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.actions = actions
    }

    public var body: some View {
        let resolvedAccent = overrides.resolvedTint(explicit: tint ?? accent, fallback: theme.accent)
        let haloSize: CGFloat = style == .compact ? 76 : 124
        let iconSize: CGFloat = style == .compact ? 28 : 42
        let pad = config.scaledSpace(style == .compact ? LG.Space.lg : LG.Space.xl)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        let scale = overrides.resolvedAnimationScale()
        let disableMotion = reduceMotion || scale == 0
        let appearAnimation: Animation = (scale == 1 ? LG.Motion.content : LG.Motion.content.speed(1 / scale))
            .delay(overrides.scaledDuration(0.04))
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let cardConfig: LGComponentConfig = {
            var next = config
            next.customCardRadius = explicitRadius
            return next
        }()

        let bodyContent = VStack(spacing: style == .compact ? LG.Space.sm : LG.Space.lg) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [resolvedAccent.opacity(0.28), resolvedAccent.opacity(0.02)],
                            center: .center,
                            startRadius: 0,
                            endRadius: haloSize * 0.52
                        )
                    )
                    .frame(width: haloSize, height: haloSize)
                Image(systemName: systemImage)
                    .font(.system(size: iconSize, weight: .light))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(resolvedAccent)
            }
            .accessibilityHidden(true)

            VStack(spacing: style == .compact ? LG.Space.xxs : LG.Space.xs) {
                Text(title)
                    .font(.system(size: config.scaledFont(style == .compact ? 15 : 17), weight: .semibold, design: config.fontDesign))
                    .multilineTextAlignment(.center)
                ForEach(messages, id: \.self) { message in
                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: config.scaledFont(style == .compact ? 11 : 12), design: config.fontDesign))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
            }

            actions()
        }
        .padding(contentInsets)
        .frame(maxWidth: .infinity)
        .opacity(appeared || disableMotion ? 1 : 0)
        .scaleEffect(appeared || disableMotion ? 1 : 0.96)
        .onAppear {
            if disableMotion {
                appeared = true
            } else {
                withAnimation(appearAnimation) { appeared = true }
            }
        }

        Group {
            if cardWrapped {
                if explicitRadius != nil {
                    bodyContent.background {
                        Color.clear.lgCard()
                            .environment(\.lgComponentConfig, cardConfig)
                    }
                } else {
                    bodyContent.lgCard()
                }
            } else {
                bodyContent.frame(maxHeight: .infinity)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

public extension LGEmptyState where Actions == EmptyView {
    init(
        systemImage: String,
        title: String,
        messages: [String] = [],
        accent: Color? = nil,
        style: Style = .standard,
        cardWrapped: Bool = false,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.init(
            systemImage: systemImage,
            title: title,
            messages: messages,
            accent: accent,
            style: style,
            cardWrapped: cardWrapped,
            tint: tint,
            cornerRadius: cornerRadius,
            actions: { EmptyView() }
        )
    }
}

/// Drop-in `ContentUnavailableView`-compatible wrapper sharing the LiquidGlassUI halo styling.
public struct LGUnavailableView<Label: View, Description: View, Actions: View>: View {
    @ViewBuilder public let label: () -> Label
    @ViewBuilder public let description: () -> Description
    @ViewBuilder public let actions: () -> Actions

    public init(
        @ViewBuilder label: @escaping () -> Label,
        @ViewBuilder description: @escaping () -> Description,
        @ViewBuilder actions: @escaping () -> Actions
    ) {
        self.label = label
        self.description = description
        self.actions = actions
    }

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public var body: some View {
        let pad = config.scaledSpace(LG.Space.xl)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        VStack(spacing: LG.Space.md) {
            label().labelStyle(LGUnavailableLabelStyle())
            description()
                .font(.system(size: config.scaledFont(13), design: config.fontDesign))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            actions()
        }
        .padding(contentInsets)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
    }
}

public extension LGUnavailableView where Actions == EmptyView {
    init(
        @ViewBuilder label: @escaping () -> Label,
        @ViewBuilder description: @escaping () -> Description
    ) {
        self.init(label: label, description: description, actions: { EmptyView() })
    }
}

public extension LGUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text, Actions == EmptyView {
    init(_ title: String, systemImage: String, description: Text? = nil) {
        self.init(
            label: { SwiftUI.Label(title, systemImage: systemImage) },
            description: { description ?? Text("") },
            actions: { EmptyView() }
        )
    }
}

public struct LGUnavailableLabelStyle: LabelStyle {
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        let resolvedAccent = overrides.resolvedTint(fallback: theme.accent)
        VStack(spacing: LG.Space.md) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [resolvedAccent.opacity(0.26), resolvedAccent.opacity(0.02)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 40
                        )
                    )
                    .frame(width: 76, height: 76)
                configuration.icon
                    .font(.system(size: 28, weight: .light))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(resolvedAccent)
            }
            .accessibilityHidden(true)
            configuration.title
                .font(.system(size: config.scaledFont(17), weight: .semibold, design: config.fontDesign))
                .multilineTextAlignment(.center)
        }
    }
}
