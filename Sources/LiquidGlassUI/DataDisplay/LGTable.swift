import SwiftUI

/// Subtle glass container wrapping structured table headers and rows.
public struct LGTableSurface<Content: View>: View {
    public var cornerRadius: CGFloat?
    public var tint: Color?
    @ViewBuilder public var content: () -> Content

    public init(
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.content = content
    }

    public var body: some View {
        content().lgTableBackground(cornerRadius: cornerRadius, tint: tint)
    }
}

public struct LGTableHeaderRow<Content: View>: View {
    public var tint: Color?
    public var height: CGFloat?
    @ViewBuilder public var content: () -> Content
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        tint: Color? = nil,
        height: CGFloat? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.tint = tint
        self.height = height
        self.content = content
    }

    public var body: some View {
        let explicitTint = tint ?? overrides.tint
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: max(24, config.scaledSpace(28)))
        content()
            .font(.system(size: config.scaledFont(10.5), weight: .semibold, design: config.fontDesign))
            .foregroundStyle(.secondary)
            .padding(.horizontal, config.scaledSpace(LG.Space.md))
            .frame(height: resolvedHeight)
            .background {
                Rectangle().fill(explicitTint.map { $0.opacity(theme.isDark ? 0.14 : 0.09) } ?? theme.selectionFill.opacity(0.42))
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(theme.border.opacity(0.55)).frame(height: config.borderWidth(0.5))
            }
    }
}

public struct LGRowDivider: View {
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config

    public init() {}

    public var body: some View {
        Rectangle()
            .fill(theme.border.opacity(0.45))
            .frame(height: config.borderWidth(0.5))
    }
}

private struct LGTableBackgroundModifier: ViewModifier {
    var cornerRadius: CGFloat?
    var tint: Color?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.lg, config: config)
        let explicitTint = tint ?? overrides.tint
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
        content
            .background {
                if usesGlass {
                    shape
                        .fill(
                            LinearGradient(
                                colors: theme.isDark
                                    ? [theme.windowBase.opacity(0.42), theme.windowBase.opacity(0.28)]
                                    : [Color.white.opacity(0.44), theme.windowBase.opacity(0.28)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay {
                            shape.fill(
                                LinearGradient(
                                    colors: [.white.opacity(theme.isDark ? 0.08 : 0.36), .clear],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                            )
                            .allowsHitTesting(false)
                        }
                } else {
                    shape.fill(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.82))
                }
            }
            .background {
                if let explicitTint {
                    shape.fill(explicitTint.opacity(theme.isDark ? 0.08 : 0.05))
                }
            }
            .overlay {
                shape
                    .strokeBorder(
                        usesGlass
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: theme.isDark
                                        ? [.white.opacity(0.24), .white.opacity(0.06)]
                                        : [.white.opacity(0.84), .white.opacity(0.28), .black.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            : AnyShapeStyle(theme.border.opacity(0.72)),
                        lineWidth: config.borderWidth(usesGlass ? 0.65 : 0.5)
                    )
                    .allowsHitTesting(false)
            }
            .clipShape(shape)
    }
}

public extension View {
    func lgTableBackground(cornerRadius: CGFloat? = nil, tint: Color? = nil) -> some View {
        modifier(LGTableBackgroundModifier(cornerRadius: cornerRadius, tint: tint))
    }
}
