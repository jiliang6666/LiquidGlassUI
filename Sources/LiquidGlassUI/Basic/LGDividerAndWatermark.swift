import SwiftUI

/// Standardized SF Symbol wrapper supporting size ladder, tinted wells, and accessibility labels.
public struct LGIcon: View {
    public enum Size: CGFloat, CaseIterable, Sendable {
        case xs = 12
        case sm = 14
        case md = 18
        case lg = 24
        case xl = 32
    }

    public enum Style: Sendable {
        case plain
        case well(cornerRadius: CGFloat = 8)
        case circle
    }

    public let systemName: String
    public var size: Size
    public var weight: Font.Weight
    public var tint: Color?
    public var style: Style
    public var accessibilityLabel: String?

    @Environment(\.lgThemeTokens) private var theme

    public init(
        _ systemName: String,
        size: Size = .md,
        weight: Font.Weight = .medium,
        tint: Color? = nil,
        style: Style = .plain,
        accessibilityLabel: String? = nil
    ) {
        self.systemName = systemName
        self.size = size
        self.weight = weight
        self.tint = tint
        self.style = style
        self.accessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        let color = tint ?? theme.icon
        let glyph = Image(systemName: systemName)
            .font(.system(size: size.rawValue, weight: weight))
            .foregroundStyle(color)

        Group {
            switch style {
            case .plain:
                glyph
            case .well(let cornerRadius):
                let dim = size.rawValue * 1.85
                glyph
                    .frame(width: dim, height: dim)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(color.opacity(0.24), lineWidth: 0.6)
                    }
            case .circle:
                let dim = size.rawValue * 1.85
                glyph
                    .frame(width: dim, height: dim)
                    .background(color.opacity(0.12), in: Circle())
                    .overlay {
                        Circle().strokeBorder(color.opacity(0.24), lineWidth: 0.6)
                    }
            }
        }
        .accessibilityHidden(accessibilityLabel == nil)
        .modifier(LGIconAccessibilityLabel(label: accessibilityLabel))
    }
}

private struct LGIconAccessibilityLabel: ViewModifier {
    let label: String?
    @ViewBuilder
    func body(content: Content) -> some View {
        if let label { content.accessibilityLabel(label) } else { content }
    }
}

/// Enhanced divider supporting horizontal/vertical orientation, dashed/dotted strokes, and embedded labels.
public struct LGDivider: View {
    public enum Orientation: Sendable {
        case horizontal
        case vertical
    }

    public enum LineStyle: Sendable {
        case solid
        case dashed
        case dotted
    }

    public enum LabelPosition: Sendable {
        case leading
        case center
        case trailing
    }

    public var orientation: Orientation
    public var lineStyle: LineStyle
    public var label: String?
    public var labelPosition: LabelPosition
    public var opacity: Double

    @Environment(\.lgThemeTokens) private var theme

    public init(
        orientation: Orientation = .horizontal,
        lineStyle: LineStyle = .solid,
        label: String? = nil,
        labelPosition: LabelPosition = .center,
        opacity: Double = 0.45
    ) {
        self.orientation = orientation
        self.lineStyle = lineStyle
        self.label = label
        self.labelPosition = labelPosition
        self.opacity = opacity
    }

    public var body: some View {
        if orientation == .vertical {
            lineView.frame(width: 0.75)
        } else if let label, !label.isEmpty {
            HStack(spacing: LG.Space.sm) {
                if labelPosition != .leading {
                    lineView.frame(maxWidth: labelPosition == .trailing ? .infinity : nil)
                }
                Text(label)
                    .font(LG.Font.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize()
                if labelPosition != .trailing {
                    lineView.frame(maxWidth: labelPosition == .leading ? .infinity : nil)
                }
            }
        } else {
            lineView.frame(height: 0.75)
        }
    }

    @ViewBuilder
    private var lineView: some View {
        switch lineStyle {
        case .solid:
            Rectangle().fill(theme.border.opacity(opacity))
        case .dashed, .dotted:
            GeometryReader { proxy in
                Path { path in
                    if orientation == .horizontal {
                        path.move(to: CGPoint(x: 0, y: proxy.size.height / 2))
                        path.addLine(to: CGPoint(x: proxy.size.width, y: proxy.size.height / 2))
                    } else {
                        path.move(to: CGPoint(x: proxy.size.width / 2, y: 0))
                        path.addLine(to: CGPoint(x: proxy.size.width / 2, y: proxy.size.height))
                    }
                }
                .stroke(
                    theme.border.opacity(opacity),
                    style: StrokeStyle(
                        lineWidth: 0.8,
                        lineCap: .round,
                        dash: lineStyle == .dashed ? [5, 4] : [1, 4]
                    )
                )
            }
            .frame(
                width: orientation == .vertical ? 1 : nil,
                height: orientation == .horizontal ? 1 : nil
            )
        }
    }
}

/// Repeating diagonal watermark overlay.
public struct LGWatermark: View {
    public let text: String
    public var angleDegrees: Double
    public var opacity: Double
    public var spacingX: CGFloat
    public var spacingY: CGFloat
    public var fontSize: CGFloat

    public init(
        _ text: String,
        angleDegrees: Double = -22,
        opacity: Double = 0.08,
        spacingX: CGFloat = 180,
        spacingY: CGFloat = 110,
        fontSize: CGFloat = 14
    ) {
        self.text = text
        self.angleDegrees = angleDegrees
        self.opacity = opacity
        self.spacingX = max(80, spacingX)
        self.spacingY = max(50, spacingY)
        self.fontSize = fontSize
    }

    public var body: some View {
        GeometryReader { proxy in
            let cols = max(1, Int(ceil(proxy.size.width / spacingX)) + 2)
            let rows = max(1, Int(ceil(proxy.size.height / spacingY)) + 2)
            Canvas { context, _ in
                let resolved = context.resolve(
                    Text(text)
                        .font(.system(size: fontSize, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.primary.opacity(opacity))
                )
                for row in -1..<rows {
                    for col in -1..<cols {
                        var copy = context
                        let x = CGFloat(col) * spacingX + (row % 2 == 0 ? 0 : spacingX * 0.5)
                        let y = CGFloat(row) * spacingY
                        copy.translateBy(x: x, y: y)
                        copy.rotate(by: .degrees(angleDegrees))
                        copy.draw(resolved, at: .zero)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

public extension View {
    func lgWatermark(_ text: String, opacity: Double = 0.08, angleDegrees: Double = -22) -> some View {
        overlay { LGWatermark(text, angleDegrees: angleDegrees, opacity: opacity) }
    }
}
