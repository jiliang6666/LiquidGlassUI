import SwiftUI

/// Gradient progress bar with optional ambient accent glow.
public struct LGGradientProgressBar: View {
    public var fraction: Double
    public var height: CGFloat
    public var glow: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(fraction: Double, height: CGFloat = 8, glow: Bool = true, tint: Color? = nil, cornerRadius: CGFloat? = nil) {
        self.fraction = fraction
        self.height = height
        self.glow = glow
        self.tint = tint
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let explicitTint = tint ?? overrides.tint
        let resolvedAccent = explicitTint ?? theme.accent
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let scale = overrides.resolvedAnimationScale()
        let anim: Animation? = (reduceMotion || config.motion == .instant || scale == 0)
            ? nil
            : (scale == 1 ? config.motion.animation : config.motion.animation.speed(1 / scale))
        GeometryReader { proxy in
            let width = proxy.size.width
            let clamped = fraction.isFinite ? min(max(fraction, 0), 1) : 0
            ZStack(alignment: .leading) {
                if let radius = explicitRadius {
                    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                    shape.fill(Color.primary.opacity(0.10))
                    shape
                        .fill(explicitTint.map { AnyShapeStyle(LinearGradient(colors: [$0.opacity(0.85), $0], startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(theme.accentGradient))
                        .frame(width: clamped > 0 ? max(width * clamped, min(height, width)) : 0)
                        .shadow(color: resolvedAccent.opacity(glow ? 0.45 * config.shadowIntensity : 0), radius: glow ? 6 : 0, y: glow ? 2 : 0)
                } else {
                    Capsule().fill(Color.primary.opacity(0.10))
                    Capsule()
                        .fill(explicitTint.map { AnyShapeStyle(LinearGradient(colors: [$0.opacity(0.85), $0], startPoint: .leading, endPoint: .trailing)) } ?? AnyShapeStyle(theme.accentGradient))
                        .frame(width: clamped > 0 ? max(width * clamped, height) : 0)
                        .shadow(color: resolvedAccent.opacity(glow ? 0.45 * config.shadowIntensity : 0), radius: glow ? 6 : 0, y: glow ? 2 : 0)
                }
            }
            .animation(anim, value: clamped)
        }
        .frame(height: height)
        .accessibilityValue("\(Int((min(max(fraction.isFinite ? fraction : 0, 0), 1) * 100).rounded()))%")
    }
}

/// Determinate or indeterminate circular progress ring.
public struct LGProgressRing: View {
    public let progress: Double?
    public var size: CGFloat
    public var lineWidth: CGFloat
    public var label: String?
    public var tint: Color?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotating = false

    public init(progress: Double?, size: CGFloat = 18, lineWidth: CGFloat = 2, label: String? = nil, tint: Color? = nil) {
        self.progress = progress
        self.size = size
        self.lineWidth = lineWidth
        self.label = label
        self.tint = tint
    }

    public var body: some View {
        let clamped = progress.map { $0.isFinite ? min(max($0, 0), 1) : 0 }
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let scale = overrides.resolvedAnimationScale()
        let disableMotion = reduceMotion || scale == 0
        Group {
            if let clamped {
                ZStack {
                    Circle().inset(by: lineWidth / 2).stroke(resolvedTint.opacity(0.18), lineWidth: lineWidth)
                    Circle()
                        .inset(by: lineWidth / 2)
                        .trim(from: 0, to: clamped)
                        .stroke(resolvedTint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .animation(disableMotion ? nil : .easeInOut(duration: overrides.scaledDuration(0.25)), value: clamped)
            } else {
                ZStack {
                    Circle().inset(by: lineWidth / 2).stroke(resolvedTint.opacity(0.18), lineWidth: lineWidth)
                    Circle()
                        .inset(by: lineWidth / 2)
                        .trim(from: 0, to: 0.25)
                        .stroke(resolvedTint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .rotationEffect(.degrees(rotating ? 270 : -90))
                        .animation(
                            disableMotion ? nil : .linear(duration: overrides.scaledDuration(1.0)).repeatForever(autoreverses: false),
                            value: rotating
                        )
                }
                .onAppear { rotating = !disableMotion }
                .onDisappear { rotating = false }
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label ?? LGStrings.text("lg.progress.loading", defaultValue: "正在加载"))
        .accessibilityValue(
            clamped.map { "\(Int(($0 * 100).rounded()))%" }
                ?? LGStrings.text("lg.progress.indeterminate", defaultValue: "等待进度")
        )
    }
}

/// Opacity-only pulsing border glow indicating an active background job.
public struct LGPulsingGlow: View {
    public var color: Color?
    public var cornerRadius: CGFloat {
        didSet { explicitCornerRadius = cornerRadius }
    }
    public var lineWidth: CGFloat
    private var explicitCornerRadius: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    public init(color: Color? = nil, cornerRadius: CGFloat? = nil, lineWidth: CGFloat = 1.5) {
        self.color = color
        self.cornerRadius = cornerRadius ?? LG.Radius.md
        self.explicitCornerRadius = cornerRadius
        self.lineWidth = lineWidth
    }

    public var body: some View {
        let resolvedColor = overrides.resolvedTint(explicit: color, fallback: theme.accent)
        let resolvedRadius = overrides.resolvedCornerRadius(explicit: explicitCornerRadius, base: cornerRadius, config: config)
        let scale = overrides.resolvedAnimationScale()
        let disableMotion = reduceMotion || scale == 0
        RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
            .strokeBorder(resolvedColor, lineWidth: config.borderWidth(lineWidth))
            .blur(radius: 4)
            .opacity(pulsing ? 0.85 : 0.12)
            .animation(
                disableMotion ? nil : .easeInOut(duration: overrides.scaledDuration(2.0)).repeatForever(autoreverses: true),
                value: pulsing
            )
            .onAppear { pulsing = true }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
