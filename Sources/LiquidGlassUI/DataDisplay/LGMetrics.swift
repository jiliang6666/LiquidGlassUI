import SwiftUI

/// Compact dot + label + animated numeric counter pill.
public struct LGStatPill: View {
    public let count: Int
    public let label: String
    public let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(count: Int, label: String, color: Color) {
        self.count = count
        self.label = label
        self.color = color
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var countAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.easeOut(overrides.scaledDuration(0.22))
    }

    public var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(count > 0 ? color : Color.secondary.opacity(0.35))
                .frame(width: 6, height: 6)
            Text(label).foregroundStyle(.secondary)
            Text("\(count)")
                .monospacedDigit()
                .fontWeight(.semibold)
                .foregroundStyle(count > 0 ? color : .secondary)
                .contentTransition(allowsMotion ? .numericText(value: Double(count)) : .identity)
                .animation(countAnimation, value: count)
        }
        .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
        .fixedSize()
        .lineLimit(1)
        .padding(.vertical, 2)
    }
}

/// Overview metric tile with rounded monospaced digits and card/inline container options.
public struct LGMetricTile: View {
    public enum Container: Sendable {
        case card
        case inline
    }

    public let label: String
    public let value: String
    public var color: Color
    public var systemImage: String?
    public var tint: Color?
    public var container: Container
    public var valueSize: CGFloat
    public var valueWeight: Font.Weight
    public var labelWeight: Font.Weight
    public var contentSpacing: CGFloat
    public var labelSpacing: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        label: String,
        value: String,
        color: Color = .primary,
        systemImage: String? = nil,
        tint: Color? = nil,
        container: Container = .card,
        valueSize: CGFloat = 27,
        valueWeight: Font.Weight = .light,
        labelWeight: Font.Weight = .semibold,
        contentSpacing: CGFloat = LG.Space.xxs,
        labelSpacing: CGFloat = 5
    ) {
        self.label = label
        self.value = value
        self.color = color
        self.systemImage = systemImage
        self.tint = tint
        self.container = container
        self.valueSize = valueSize
        self.valueWeight = valueWeight
        self.labelWeight = labelWeight
        self.contentSpacing = contentSpacing
        self.labelSpacing = labelSpacing
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var valueAnimation: Animation? {
        guard allowsMotion else { return nil }
        let scale = overrides.resolvedAnimationScale()
        return .spring(
            response: max(0.18, config.motion.response * 1.2) * scale,
            dampingFraction: config.motion.damping
        )
    }

    public var body: some View {
        switch container {
        case .card:
            content
                .padding(.horizontal, config.scaledSpace(LG.Space.md))
                .padding(.vertical, config.scaledSpace(LG.Space.sm + 2))
                .lgCard(radius: LG.Radius.md, tint: tint ?? overrides.tint)
        case .inline:
            content
        }
    }

    private var content: some View {
        let metricDesign: Font.Design = config.fontDesign == .default ? .rounded : config.fontDesign
        return VStack(alignment: .leading, spacing: contentSpacing) {
            HStack(spacing: labelSpacing) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: config.scaledFont(10), weight: .semibold))
                        .accessibilityHidden(true)
                }
                Text(label)
                    .font(.system(size: config.scaledFont(11), weight: labelWeight, design: config.fontDesign))
            }
            .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: config.scaledFont(valueSize), weight: valueWeight, design: metricDesign))
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(allowsMotion ? .numericText() : .identity)
                .animation(valueAnimation, value: value)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public struct LGMetric: Identifiable {
    public let id: String
    public let label: String
    public let value: String
    public var tint: Color
    public var detail: String?
    public var fraction: Double?

    public init(
        id: String? = nil,
        label: String,
        value: String,
        tint: Color = .primary,
        detail: String? = nil,
        fraction: Double? = nil
    ) {
        self.id = id ?? label
        self.label = label
        self.value = value
        self.tint = tint
        self.detail = detail
        self.fraction = fraction
    }
}

/// Quiet horizontal metric strip sharing one frosted panel and hairline dividers.
public struct LGMetricBand: View {
    public let metrics: [LGMetric]
    public var showsDividers: Bool

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(metrics: [LGMetric], showsDividers: Bool = true) {
        self.metrics = metrics
        self.showsDividers = showsDividers
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var valueAnimation: Animation? {
        guard allowsMotion else { return nil }
        let scale = overrides.resolvedAnimationScale()
        return .spring(
            response: max(0.18, config.motion.response * 1.2) * scale,
            dampingFraction: config.motion.damping
        )
    }

    public var body: some View {
        let metricDesign: Font.Design = config.fontDesign == .default ? .rounded : config.fontDesign
        HStack(spacing: 0) {
            ForEach(Array(metrics.enumerated()), id: \.element.id) { index, metric in
                VStack(alignment: .leading, spacing: 4) {
                    Text(metric.label)
                        .font(.system(size: config.scaledFont(10), weight: .medium, design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(metric.value)
                        .font(.system(size: config.scaledFont(21), weight: .semibold, design: metricDesign))
                        .monospacedDigit()
                        .foregroundStyle(metric.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(allowsMotion ? .numericText() : .identity)
                        .animation(valueAnimation, value: metric.value)
                    if let detail = metric.detail {
                        Text(detail)
                            .font(.system(size: config.scaledFont(10), design: config.fontDesign))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    if let fraction = metric.fraction {
                        LGGradientProgressBar(fraction: fraction, height: 4, glow: false, tint: metric.tint)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 11)

                if showsDividers, index < metrics.count - 1 {
                    Rectangle()
                        .fill(theme.border.opacity(0.6))
                        .frame(width: 0.5, height: 38)
                }
            }
        }
        .padding(.vertical, 10)
        .lgPanelGlass(radius: LG.Radius.md)
    }
}
