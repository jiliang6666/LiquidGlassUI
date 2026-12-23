import SwiftUI

/// Complete typographic hierarchy for LiquidGlassUI apps, respecting `LGComponentConfig` font design & scale.
public enum LGTextStyle: String, CaseIterable, Sendable {
    case display
    case title1
    case title2
    case title3
    case headline
    case body
    case callout
    case subheadline
    case footnote
    case caption
    case overline
    case code
    case metricLarge
    case metric
    case metricSmall
    /// 17pt lead paragraph / card title.
    case lead
    /// 13pt dense UI label (sidebar, toolbar, table rows).
    case ui
    /// 11pt micro label (badges, key caps) — the readable-size floor.
    case micro

    public var baseSize: CGFloat {
        switch self {
        case .display: 34
        case .title1: 26
        case .title2: 20
        case .title3: 17
        case .headline: 14
        case .body: 13
        case .callout: 12
        case .subheadline: 12
        case .footnote: 11.5
        case .caption: 11
        case .overline: 11
        case .code: 12
        case .lead: 17
        case .ui: 13
        case .micro: 11
        case .metricLarge: 30
        case .metric: 22
        case .metricSmall: 16
        }
    }

    public var defaultWeight: Font.Weight {
        switch self {
        case .display: .bold
        case .title1, .title2, .title3, .headline, .overline, .lead: .semibold
        case .callout, .metricLarge, .metric, .metricSmall: .medium
        case .body, .subheadline, .footnote, .caption, .code, .ui, .micro: .regular
        }
    }

    /// Optical line-height multiple: large type is tight, body is comfortable (HIG optical typography).
    public var lineHeightMultiple: CGFloat {
        switch self {
        case .display: 1.12
        case .title1, .title2: 1.25
        case .title3, .lead: 1.35
        case .headline, .body, .subheadline: 1.5
        case .callout, .ui, .footnote, .caption, .code: 1.45
        case .overline, .micro: 1.35
        case .metricLarge, .metric, .metricSmall: 1.15
        }
    }

    /// Extra leading in points derived from the line-height multiple (system leading already covers ~1.2).
    public var defaultLineSpacing: CGFloat {
        max(0, baseSize * (lineHeightMultiple - 1.2))
    }

    /// Tracking in em: large titles tighten, micro text opens up to avoid glyph sticking.
    public var trackingEm: CGFloat {
        switch self {
        case .display: -0.03
        case .title1: -0.02
        case .title2, .title3, .lead: -0.015
        case .overline: 0.06
        case .caption, .footnote: 0.01
        case .micro: 0.02
        default: 0
        }
    }

    /// Tracking in points for the style's base size.
    public var defaultTracking: CGFloat { trackingEm * baseSize }

    public var usesMonospacedDigits: Bool {
        switch self {
        case .metricLarge, .metric, .metricSmall: true
        default: false
        }
    }

    /// Smallest size ever rendered, regardless of `fontScale`.
    public static let minimumReadableSize: CGFloat = 11

    public func font(design: Font.Design? = nil, scale: CGFloat = 1.0, weight: Font.Weight? = nil) -> Font {
        let resolvedDesign: Font.Design = switch self {
        case .code: .monospaced
        case .display, .metricLarge, .metric, .metricSmall: design ?? .rounded
        default: design ?? .default
        }
        let base = Font.system(size: max(LGTextStyle.minimumReadableSize, baseSize * scale), weight: weight ?? defaultWeight, design: resolvedDesign)
        return usesMonospacedDigits ? base.monospacedDigit() : base
    }
}

/// Semantic text color role aligned with Apple HIG contrast hierarchy.
public enum LGTextTone: Sendable {
    case primary
    case secondary
    case tertiary
    case accent
    case info
    case success
    case warning
    case danger
    case inverse
    case custom(Color)
}

/// Typography-aware text component applying consistent sizing, tracking, line spacing, and tone.
public struct LGText: View {
    public let content: String
    public var style: LGTextStyle
    public var tone: LGTextTone
    public var weight: Font.Weight?
    public var lineLimit: Int?
    public var isUppercased: Bool
    public var isStrikethrough: Bool
    public var isUnderlined: Bool
    public var isSelectable: Bool
    public var fontDesignOverride: Font.Design?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ content: String,
        style: LGTextStyle = .body,
        tone: LGTextTone = .primary,
        weight: Font.Weight? = nil,
        lineLimit: Int? = nil,
        isUppercased: Bool = false,
        isStrikethrough: Bool = false,
        isUnderlined: Bool = false,
        isSelectable: Bool = false,
        fontDesignOverride: Font.Design? = nil
    ) {
        self.content = content
        self.style = style
        self.tone = tone
        self.weight = weight
        self.lineLimit = lineLimit
        self.isUppercased = isUppercased
        self.isStrikethrough = isStrikethrough
        self.isUnderlined = isUnderlined
        self.isSelectable = isSelectable
        self.fontDesignOverride = fontDesignOverride
    }

    private var resolvedColor: Color {
        switch tone {
        case .primary: .primary
        case .secondary: .secondary
        case .tertiary: Color.primary.opacity(0.45)
        case .accent: theme.accent
        case .info: theme.info
        case .success: theme.success
        case .warning: theme.warning
        case .danger: theme.danger
        case .inverse: .white
        case .custom(let color): color
        }
    }

    public var body: some View {
        let baseText = Text(isUppercased ? content.uppercased() : content)
            .font(style.font(design: fontDesignOverride ?? config.fontDesign, scale: config.fontScale, weight: weight))
            .foregroundStyle(resolvedColor)
            .tracking(style.defaultTracking * config.fontScale)
            .lineSpacing(style.defaultLineSpacing)
            .lineLimit(lineLimit)
            .strikethrough(isStrikethrough)
            .underline(isUnderlined)
            .animation(reduceMotion ? nil : config.motion.animation, value: config.fontScale)
            .modifier(LGOptionalHeaderTrait(isHeader: [.display, .title1, .title2, .title3].contains(style)))

        if isSelectable {
            baseText.textSelection(.enabled)
        } else {
            baseText
        }
    }
}

private struct LGOptionalHeaderTrait: ViewModifier {
    let isHeader: Bool
    @ViewBuilder
    func body(content: Content) -> some View {
        if isHeader {
            content.accessibilityAddTraits(.isHeader)
        } else {
            content
        }
    }
}

/// Interactive hyperlink with hover underline, accent tint, and optional external icon.
public struct LGLink: View {
    public let title: String
    public var url: URL?
    public var tone: LGTextTone
    public var showsExternalIcon: Bool
    public var underlineAlways: Bool
    public var action: (() -> Void)?

    @Environment(\.openURL) private var openURL
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        url: URL? = nil,
        tone: LGTextTone = .accent,
        showsExternalIcon: Bool = false,
        underlineAlways: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.url = url
        self.tone = tone
        self.showsExternalIcon = showsExternalIcon
        self.underlineAlways = underlineAlways
        self.action = action
    }

    public var body: some View {
        LGFocusButton(
            cornerRadius: 4,
            isEnabled: isEnabled,
            accessibilityText: title,
            liftsOnHover: false,
            action: {
                if let action {
                    action()
                } else if let url {
                    openURL(url)
                }
            }
        ) { hovered in
            HStack(spacing: 4) {
                LGText(
                    title,
                    style: .callout,
                    tone: tone,
                    isUnderlined: underlineAlways || hovered
                )
                if showsExternalIcon {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 1)
            .contentShape(Rectangle())
        }
    }
}

/// Reusable elevation and border styling tokens (Basic -> Border / Shadow specification).
public enum LGElevation: String, CaseIterable, Sendable {
    case flat
    case hairline
    case raised
    case floating
    case glow
}

private struct LGElevationModifier: ViewModifier {
    let elevation: LGElevation
    let cornerRadius: CGFloat
    let tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let isDark = scheme == .dark
        let radius = config.scaledRadius(cornerRadius)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let s = config.shadowIntensity

        switch elevation {
        case .flat:
            content
        case .hairline:
            content.overlay {
                shape.strokeBorder(theme.border.opacity(isDark ? 0.65 : 0.75), lineWidth: config.borderWidth(0.6))
                    .allowsHitTesting(false)
            }
        case .raised:
            content
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(isDark ? 0.24 : 0.80), .black.opacity(isDark ? 0.16 : 0.06)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: config.borderWidth(0.65)
                    )
                    .allowsHitTesting(false)
                }
                .shadow(color: .black.opacity((isDark ? 0.28 : 0.09) * s), radius: 8, y: 3)
        case .floating:
            content
                .overlay {
                    shape.strokeBorder(.white.opacity(isDark ? 0.28 : 0.72), lineWidth: config.borderWidth(0.75))
                        .allowsHitTesting(false)
                }
                .shadow(color: .black.opacity((isDark ? 0.42 : 0.16) * s), radius: 22, y: 10)
        case .glow:
            let color = tint ?? theme.accent
            content
                .overlay {
                    shape.strokeBorder(color.opacity(0.45), lineWidth: config.borderWidth(0.9))
                        .allowsHitTesting(false)
                }
                .shadow(color: color.opacity((isDark ? 0.38 : 0.24) * s), radius: 16, y: 4)
        }
    }
}

public extension View {
    func lgElevation(_ elevation: LGElevation, cornerRadius: CGFloat = LG.Radius.md, tint: Color? = nil) -> some View {
        modifier(LGElevationModifier(elevation: elevation, cornerRadius: cornerRadius, tint: tint))
    }

    /// Applies the full LiquidGlassUI typography specification to any text view.
    func lgTypography(_ style: LGTextStyle, weight: Font.Weight? = nil) -> some View {
        modifier(LGTypographyModifier(style: style, weight: weight))
    }
}

private struct LGTypographyModifier: ViewModifier {
    let style: LGTextStyle
    let weight: Font.Weight?
    @Environment(\.lgComponentConfig) private var config

    func body(content: Content) -> some View {
        content
            .font(style.font(design: config.fontDesign, scale: config.fontScale, weight: weight))
            .tracking(style.defaultTracking * config.fontScale)
            .lineSpacing(style.defaultLineSpacing)
    }
}
