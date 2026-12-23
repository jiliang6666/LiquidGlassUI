import SwiftUI

/// Numeric badge capsule supporting solid high-contrast and soft tinted styles.
public struct LGBadge: View {
    public enum Style: Sendable {
        case solid
        case soft
    }

    public let count: Int
    public var maxVisible: Int
    public var tint: Color?
    public var style: Style
    public var cornerRadius: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        count: Int,
        maxVisible: Int = 99,
        tint: Color? = nil,
        style: Style = .solid,
        cornerRadius: CGFloat? = nil
    ) {
        self.count = count
        self.maxVisible = maxVisible
        self.tint = tint
        self.style = style
        self.cornerRadius = cornerRadius
    }

    private var text: String {
        count > maxVisible ? "\(maxVisible)+" : "\(count)"
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.danger)
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        Text(text)
            .font(.system(size: config.scaledFont(10), weight: .semibold, design: .rounded).monospacedDigit())
            .foregroundStyle(style == .solid ? .white : resolvedTint)
            .padding(.horizontal, count >= 10 ? 6 : 5)
            .padding(.vertical, 1.5)
            .background {
                if let radius = explicitRadius {
                    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                    shape
                        .fill(style == .solid ? resolvedTint : resolvedTint.opacity(0.14))
                        .overlay {
                            if style == .soft {
                                shape.strokeBorder(resolvedTint.opacity(0.24), lineWidth: config.borderWidth(0.5))
                            }
                        }
                } else {
                    Capsule()
                        .fill(style == .solid ? resolvedTint : resolvedTint.opacity(0.14))
                        .overlay {
                            if style == .soft {
                                Capsule().strokeBorder(resolvedTint.opacity(0.24), lineWidth: config.borderWidth(0.5))
                            }
                        }
                }
            }
            .fixedSize()
    }
}

private struct LGDotBadgeView: View {
    let tint: Color?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides

    var body: some View {
        Circle()
            .fill(overrides.resolvedTint(explicit: tint, fallback: theme.danger))
            .frame(width: 8, height: 8)
            .offset(x: 3, y: -3)
            .accessibilityHidden(true)
    }
}

public extension View {
    /// Attaches a floating numeric badge or indicator dot to the trailing top edge.
    func lgBadge(
        count: Int,
        maxVisible: Int = 99,
        tint: Color? = nil,
        dotOnly: Bool = false,
        cornerRadius: CGFloat? = nil
    ) -> some View {
        overlay(alignment: .topTrailing) {
            if count > 0 {
                if dotOnly {
                    LGDotBadgeView(tint: tint)
                } else {
                    LGBadge(count: count, maxVisible: maxVisible, tint: tint, cornerRadius: cornerRadius)
                        .offset(x: 8, y: -7)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}
