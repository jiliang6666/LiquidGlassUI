import SwiftUI

/// Visual tone for floating dynamic glass controls (HUDs, toasts, navigation pills).
public enum LGFloatingGlassTone: Sendable {
    /// Locked dark glass preserving white icon/text contrast over bright imagery or video.
    case darkOverlay
    /// Follows current light/dark theme (e.g., floating toasts).
    case adaptive
    /// Crystal-clear navigation/toolbar capsule glass.
    case chrome
}

/// Groups adjacent floating glass pills inside one compositing container to avoid double-sampling.
public struct LGGlassEffectContainer<Content: View>: View {
    public var spacing: CGFloat?
    @ViewBuilder public let content: () -> Content

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgThemeTokens) private var theme

    public init(spacing: CGFloat? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        if #available(macOS 26.0, iOS 26.0, *), theme.usesDynamicGlass(reduceTransparency: reduceTransparency) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

private struct LGFloatingGlassModifier<GlassShape: InsettableShape>: ViewModifier {
    let shape: GlassShape
    let tone: LGFloatingGlassTone
    let tint: Color?
    let interactive: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgThemeTokens) private var theme

    func body(content: Content) -> some View {
        if #available(macOS 26.0, iOS 26.0, *), theme.usesDynamicGlass(reduceTransparency: reduceTransparency) {
            let glass = resolvedGlass
            switch tone {
            case .darkOverlay:
                content
                    .glassEffect(glass, in: shape)
                    .environment(\.colorScheme, .dark)
            case .adaptive, .chrome:
                content
                    .glassEffect(glass, in: shape)
            }
        } else if tone == .darkOverlay {
            content
                .background { fallbackBackground }
                .environment(\.colorScheme, .dark)
        } else {
            content.background { fallbackBackground }
        }
    }

    @available(macOS 26.0, iOS 26.0, *)
    private var resolvedGlass: Glass {
        let base: Glass = switch tone {
        case .darkOverlay:
            .regular.tint(tint ?? .black.opacity(0.22))
        case .adaptive:
            if let tint { .regular.tint(tint) } else { .regular }
        case .chrome:
            .clear.tint(tint ?? theme.selectionFill.opacity(scheme == .dark ? 0.16 : 0.22))
        }
        return interactive ? base.interactive() : base
    }

    @ViewBuilder
    private var fallbackBackground: some View {
        switch tone {
        case .darkOverlay:
            shape
                .fill(Color.black.opacity(reduceTransparency ? 0.94 : 0.72))
                .overlay {
                    if let tint { shape.fill(tint.opacity(0.20)) }
                }
                .overlay {
                    shape.strokeBorder(.white.opacity(0.16), lineWidth: 0.75)
                }
        case .adaptive:
            shape
                .fill(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.92))
                .overlay {
                    if let tint { shape.fill(tint.opacity(scheme == .dark ? 0.14 : 0.08)) }
                }
                .overlay {
                    shape.strokeBorder(theme.border, lineWidth: 0.8)
                }
        case .chrome:
            shape
                .fill(reduceTransparency ? theme.windowBase : theme.selectionFill.opacity(0.62))
                .overlay {
                    shape.strokeBorder(theme.border, lineWidth: 0.5)
                }
        }
    }
}

public extension View {
    func lgFloatingGlass<GlassShape: InsettableShape>(
        in shape: GlassShape,
        tone: LGFloatingGlassTone = .darkOverlay,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(LGFloatingGlassModifier(shape: shape, tone: tone, tint: tint, interactive: interactive))
    }

    func lgFloatingGlass(
        tone: LGFloatingGlassTone = .darkOverlay,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        lgFloatingGlass(in: Capsule(), tone: tone, tint: tint, interactive: interactive)
    }
}
