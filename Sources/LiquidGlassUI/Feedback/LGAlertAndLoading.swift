import LiquidGlassCore
import SwiftUI

/// Dismissible alert banner supporting soft, filled, and outlined visual variants.
public struct LGAlert: View {
    public enum Variant: Sendable {
        case soft
        case filled
        case outlined
    }

    public let title: String
    public var description: String?
    public var tone: LGStatusTone
    public var variant: Variant
    public var closable: Bool
    public var onClose: (() -> Void)?

    @State private var dismissed = false
    @Environment(\.lgThemeTokens) private var theme

    public init(
        title: String,
        description: String? = nil,
        tone: LGStatusTone = .info,
        variant: Variant = .soft,
        closable: Bool = false,
        onClose: (() -> Void)? = nil
    ) {
        self.title = title
        self.description = description
        self.tone = tone
        self.variant = variant
        self.closable = closable
        self.onClose = onClose
    }

    public var body: some View {
        Group {
            if !dismissed {
                let color = theme.statusColor(for: tone)
                let isFilled = variant == .filled
                HStack(alignment: .top, spacing: LG.Space.sm) {
                    Image(systemName: tone.lgSymbolName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isFilled ? .white : color)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(LG.Font.callout.weight(.semibold))
                            .foregroundStyle(isFilled ? .white : .primary)
                        if let description, !description.isEmpty {
                            Text(description)
                                .font(LG.Font.caption)
                                .foregroundStyle(isFilled ? Color.white.opacity(0.9) : .secondary)
                        }
                    }
                    Spacer(minLength: LG.Space.sm)
                    if closable {
                        LGIconButton(
                            systemImage: "xmark",
                            label: LGStrings.text("lg.common.close", defaultValue: "关闭"),
                            tooltip: "",
                            tint: isFilled ? .white : .secondary,
                            size: 20
                        ) {
                            dismissed = true
                            onClose?()
                        }
                    }
                }
                .padding(.horizontal, LG.Space.md)
                .padding(.vertical, LG.Space.sm + 2)
                .background {
                    RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
                        .fill(isFilled ? color : (variant == .outlined ? Color.clear : color.opacity(theme.isDark ? 0.16 : 0.09)))
                        .overlay {
                            RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
                                .strokeBorder(color.opacity(variant == .outlined ? 0.65 : 0.22), lineWidth: variant == .outlined ? 1 : 0.6)
                        }
                }
                .transition(.opacity)
            }
        }
        .onChange(of: "\(tone.rawValue)|\(title)|\(description ?? "")") { _, _ in
            if dismissed { dismissed = false }
        }
    }
}

/// Visual indicator style for `.lgLoading(...)`.
public enum LGLoadingStyle: Sendable {
    case ring
    case dots
    case orb
}

private struct LGLoadingOverlayModifier: ViewModifier {
    let isLoading: Bool
    let message: String?
    let style: LGLoadingStyle
    let showAfter: Duration
    let cornerRadius: CGFloat

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var pulse = false
    /// Becomes true only after `showAfter`, so loads shorter than the threshold never flash a spinner.
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .disabled(isVisible)
            .accessibilityHidden(isVisible)
            .overlay {
                if isVisible {
                    ZStack {
                        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                        Rectangle()
                            .fill(
                                usesGlass
                                    ? AnyShapeStyle(.ultraThinMaterial)
                                    : AnyShapeStyle(theme.windowBase.opacity(reduceTransparency ? 1.0 : 0.88))
                            )
                            .overlay {
                                if usesGlass {
                                    theme.windowBase.opacity(0.35)
                                }
                            }
                        VStack(spacing: LG.Space.sm) {
                            indicator
                            if let message, !message.isEmpty {
                                Text(message)
                                    .font(LG.Font.callout)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .padding(.horizontal, LG.Space.xl)
                        .padding(.vertical, LG.Space.lg)
                        .lgPopoverGlass(radius: LG.Radius.lg)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: config.scaledRadius(cornerRadius), style: .continuous))
                    .transition(.opacity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(message ?? LGStrings.text("lg.progress.loading", defaultValue: "正在加载"))
                }
            }
            .animation(reduceMotion ? nil : LGMotion.exit, value: isVisible)
            .task(id: isLoading) {
                if isLoading {
                    if showAfter > .zero {
                        try? await Task.sleep(for: showAfter)
                    }
                    guard !Task.isCancelled else { return }
                    isVisible = true
                } else {
                    isVisible = false
                }
            }
    }

    @ViewBuilder
    private var indicator: some View {
        switch style {
        case .ring:
            LGProgressRing(progress: nil, size: 28, lineWidth: 2.5, label: message)
        case .dots:
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { idx in
                    Circle()
                        .fill(theme.accent)
                        .frame(width: 8, height: 8)
                        .scaleEffect(pulse ? 1.0 : 0.55)
                        .opacity(pulse ? 1.0 : 0.4)
                        .animation(
                            reduceMotion ? nil : .easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(Double(idx) * 0.16),
                            value: pulse
                        )
                }
            }
            .onAppear { pulse = true }
            .onDisappear { pulse = false }
        case .orb:
            Circle()
                .fill(RadialGradient(colors: [theme.accent, theme.accentSecondary.opacity(0.2)], center: .center, startRadius: 2, endRadius: 18))
                .frame(width: 32, height: 32)
                .scaleEffect(pulse ? 1.12 : 0.85)
                .opacity(pulse ? 0.95 : 0.55)
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: pulse)
                .onAppear { pulse = true }
                .onDisappear { pulse = false }
        }
    }
}

public extension View {
    /// Frosted non-colliding loading overlay.
    /// - Parameters:
    ///   - showAfter: Anti-flicker threshold; shorter loads never show the overlay (default 300 ms).
    ///   - cornerRadius: Clips the scrim to a rounded host such as a card.
    func lgLoading(
        _ isLoading: Bool,
        message: String? = nil,
        style: LGLoadingStyle = .ring,
        showAfter: Duration = .milliseconds(300),
        cornerRadius: CGFloat = 0
    ) -> some View {
        modifier(LGLoadingOverlayModifier(
            isLoading: isLoading,
            message: message,
            style: style,
            showAfter: showAfter,
            cornerRadius: cornerRadius
        ))
    }
}
