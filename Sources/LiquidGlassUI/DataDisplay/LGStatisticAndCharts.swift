import LiquidGlassCore
import SwiftUI

/// Rich statistical card with prefix/suffix, delta trend pill, and optional embedded sparkline.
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

    @Environment(\.lgThemeTokens) private var theme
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
    }

    public var body: some View {
        let accent = tint ?? theme.accent
        VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack {
                Text(title)
                    .font(LG.Font.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                if let trend { trendBadge(trend) }
            }

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                if let prefix {
                    Text(prefix).font(LG.Font.callout).foregroundStyle(.secondary)
                }
                Text(value)
                    .font(.system(size: 26, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let suffix {
                    Text(suffix).font(LG.Font.caption).foregroundStyle(.secondary)
                }
            }

            if let sparkline, sparkline.count >= 2 {
                LGSparkline(values: sparkline, tint: accent)
                    .frame(height: 28)
            }
        }
        .padding(LG.Space.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lgCard(radius: LG.Radius.md, tint: tint)
    }

    @ViewBuilder
    private func trendBadge(_ trend: Trend) -> some View {
        let (symbol, text, color): (String, String, Color) = switch trend {
        case .up(let label): ("arrow.up.right", label, theme.success)
        case .down(let label): ("arrow.down.right", label, theme.danger)
        case .flat(let label): ("minus", label, .secondary)
        }
        LGStatusChip(text: text, tint: color, systemImage: symbol, compact: true)
    }
}

/// Live countdown statistic displaying remaining hours, minutes, and seconds.
public struct LGCountdown: View {
    public let title: String
    public let targetDate: Date
    public var onFinish: (() -> Void)?

    @State private var didFinish = false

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

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = Self.remainingSeconds(until: targetDate, now: context.date)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(LG.Font.caption).foregroundStyle(.secondary)
                Text(Self.formatted(remaining))
                    .font(.system(size: 22, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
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
