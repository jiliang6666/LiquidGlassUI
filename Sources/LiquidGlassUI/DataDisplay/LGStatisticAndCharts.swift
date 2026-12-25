import LiquidGlassCore
import SwiftUI

/// Rich statistical card with prefix/suffix, delta trend pill, hover specular lift, and optional embedded sparkline.
public struct LGStatistic: View {
    public enum Trend: Sendable {
        case up(String)
        case down(String)
        case flat(String)
    }

    public let title: String
    public let value: String
    public var prefix: String?
    public var suffix: String?
    public var trend: Trend?
    public var sparkline: [Double]?
    public var tint: Color?
    public var animatesOnAppear: Bool

    private let numericValue: Double?
    private let numericPrecision: Int

    @State private var isHovered = false

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        title: String,
        value: String,
        prefix: String? = nil,
        suffix: String? = nil,
        trend: Trend? = nil,
        sparkline: [Double]? = nil,
        tint: Color? = nil
    ) {
        self.title = title
        self.value = value
        self.prefix = prefix
        self.suffix = suffix
        self.trend = trend
        self.sparkline = sparkline
        self.tint = tint
        self.numericValue = nil
        self.numericPrecision = 0
        self.animatesOnAppear = false
    }

    /// Convenience numeric initializer enabling smooth tabular rolling transitions with optional count-up on appear.
    public init(
        title: String,
        value: Double,
        precision: Int = 0,
        prefix: String? = nil,
        suffix: String? = nil,
        trend: Trend? = nil,
        sparkline: [Double]? = nil,
        tint: Color? = nil,
        animatesOnAppear: Bool = false
    ) {
        self.title = title
        self.value = LGRollingNumber.format(value, precision: precision)
        self.prefix = prefix
        self.suffix = suffix
        self.trend = trend
        self.sparkline = sparkline
        self.tint = tint
        self.numericValue = value
        self.numericPrecision = max(0, min(8, precision))
        self.animatesOnAppear = animatesOnAppear
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var valueAnimation: Animation? {
        guard allowsMotion else { return nil }
        let scale = overrides.resolvedAnimationScale()
        return .spring(
            response: max(0.18, config.motion.response * 1.25) * scale,
            dampingFraction: config.motion.damping
        )
    }

    private var hoverAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.easeOut(overrides.scaledDuration(0.18))
    }

    public var body: some View {
        let accent = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let pad = config.scaledSpace(LG.Space.md)
        let insets = overrides.resolvedContentInsets(
            fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad)
        )
        let radiusResolution = LGTaskProgressMath.resolvedCardRadius(
            explicit: nil,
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
        let metricDesign: Font.Design = config.fontDesign == .default ? .rounded : config.fontDesign

        let cardBody = VStack(alignment: .leading, spacing: config.scaledSpace(LG.Space.sm)) {
            HStack(alignment: .center, spacing: LG.Space.xs) {
                Text(title)
                    .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: LG.Space.xs)
                if let trend { trendBadge(trend) }
            }

            if let numericValue {
                LGRollingNumber(
                    value: numericValue,
                    precision: numericPrecision,
                    prefix: prefix,
                    suffix: suffix,
                    font: .system(size: config.scaledFont(26), weight: .semibold, design: metricDesign),
                    tint: .primary,
                    animatesOnAppear: animatesOnAppear
                )
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    if let prefix, !prefix.isEmpty {
                        Text(prefix)
                            .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                            .foregroundStyle(.secondary)
                    }
                    Text(value)
                        .font(.system(size: config.scaledFont(26), weight: .semibold, design: metricDesign).monospacedDigit())
                        .foregroundStyle(.primary)
                        .contentTransition(allowsMotion ? .numericText() : .identity)
                        .animation(valueAnimation, value: value)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if let suffix, !suffix.isEmpty {
                        Text(suffix)
                            .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let sparkline, sparkline.count >= 2 {
                LGSparkline(values: sparkline, tint: accent, highlightsLast: true)
                    .frame(height: 28)
            }
        }
        .padding(insets)
        .frame(maxWidth: .infinity, alignment: .leading)

        Group {
            if radiusResolution.explicitOverride != nil {
                cardBody.background {
                    Color.clear.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint, elevated: isHovered)
                        .environment(\.lgComponentConfig, cardConfig)
                }
            } else {
                cardBody.lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint, elevated: isHovered)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.30 : 0.78),
                            Color.clear,
                        ],
                        startPoint: .top,
                        endPoint: .center
                    ),
                    lineWidth: config.borderWidth(0.8)
                )
                .opacity(isHovered ? 1 : 0)
                .allowsHitTesting(false)
        }
        .offset(y: isHovered && allowsMotion ? -1.5 : 0)
        .animation(hoverAnimation, value: isHovered)
        .onHover { next in
            if next {
                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                if !isHovered { isHovered = true }
            } else if isHovered {
                isHovered = false
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func trendBadge(_ trend: Trend) -> some View {
        switch trend {
        case .up(let label):
            LGStatusChip(text: label, tint: theme.success, systemImage: "arrow.up.right", compact: true)
        case .down(let label):
            LGStatusChip(text: label, tint: theme.danger, systemImage: "arrow.down.right", compact: true)
        case .flat(let label):
            HStack(spacing: 4) {
                Image(systemName: "minus")
                    .font(.system(size: config.scaledFont(9), weight: .semibold))
                Text(label).lineLimit(1)
            }
            .font(.system(size: config.scaledFont(10), weight: .medium, design: config.fontDesign))
            .foregroundStyle(Color.primary.opacity(scheme == .dark ? 0.78 : 0.68))
            .padding(.horizontal, config.scaledSpace(6.5))
            .padding(.vertical, config.scaledSpace(2.5))
            .background {
                Capsule()
                    .fill(scheme == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.62))
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                scheme == .dark ? Color.white.opacity(0.20) : Color.black.opacity(0.10),
                                lineWidth: config.borderWidth(0.55)
                            )
                    }
            }
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Live countdown statistic displaying remaining hours, minutes, and seconds with smooth downward numeric transitions.
public struct LGCountdown: View {
    public let title: String
    public let targetDate: Date
    public var onFinish: (() -> Void)?

    @State private var didFinish = false

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(title: String, targetDate: Date, onFinish: (() -> Void)? = nil) {
        self.title = title
        self.targetDate = targetDate
        self.onFinish = onFinish
    }

    /// Whole seconds remaining, rounded up so the display and `onFinish` never run ahead of the clock.
    static func remainingSeconds(until target: Date, now: Date) -> Int {
        max(0, Int(ceil(target.timeIntervalSince(now))))
    }

    static func formatted(_ remaining: Int) -> String {
        String(format: "%02d:%02d:%02d", remaining / 3600, (remaining % 3600) / 60, remaining % 60)
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var tickAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.easeOut(overrides.scaledDuration(0.22))
    }

    public var body: some View {
        let metricDesign: Font.Design = config.fontDesign == .default ? .rounded : config.fontDesign
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = Self.remainingSeconds(until: targetDate, now: context.date)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                    .foregroundStyle(.secondary)
                Text(Self.formatted(remaining))
                    .font(.system(size: config.scaledFont(22), weight: .semibold, design: metricDesign).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(allowsMotion ? .numericText(countsDown: true) : .identity)
                    .animation(tickAnimation, value: remaining)
            }
            .accessibilityElement(children: .combine)
            .onChange(of: remaining, initial: true) { _, value in
                if value == 0 {
                    if !didFinish {
                        didFinish = true
                        onFinish?()
                    }
                } else {
                    didFinish = false
                }
            }
        }
    }
}
