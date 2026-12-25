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
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(fraction: Double, height: CGFloat = 8, glow: Bool = true, tint: Color? = nil, cornerRadius: CGFloat? = nil) {
        self.fraction = fraction
        self.height = height
        self.glow = glow
        self.tint = tint
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let explicitTint = tint ?? overrides.tint
        let resolvedColor = explicitTint ?? theme.accent
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark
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
                    barContent(
                        shape: RoundedRectangle(cornerRadius: radius, style: .continuous),
                        width: width,
                        clamped: clamped,
                        explicitTint: explicitTint,
                        resolvedColor: resolvedColor,
                        usesGlass: usesGlass,
                        isDark: isDark
                    )
                } else {
                    barContent(
                        shape: Capsule(),
                        width: width,
                        clamped: clamped,
                        explicitTint: explicitTint,
                        resolvedColor: resolvedColor,
                        usesGlass: usesGlass,
                        isDark: isDark
                    )
                }
            }
            .animation(anim, value: clamped)
        }
        .frame(height: height)
        .accessibilityValue("\(Int((min(max(fraction.isFinite ? fraction : 0, 0), 1) * 100).rounded()))%")
    }

    @ViewBuilder
    private func barContent<S: InsettableShape>(
        shape: S,
        width: CGFloat,
        clamped: Double,
        explicitTint: Color?,
        resolvedColor: Color,
        usesGlass: Bool,
        isDark: Bool
    ) -> some View {
        let fillWidth = clamped > 0 ? max(width * clamped, min(height, width)) : 0
        if usesGlass {
            // Clean, quiet frosted capsule track
            shape
                .fill(isDark ? Color.white.opacity(0.11) : Color.primary.opacity(0.075))
                .overlay {
                    shape
                        .strokeBorder(
                            Color.white.opacity(isDark ? 0.14 : 0.48),
                            lineWidth: config.borderWidth(0.5)
                        )
                        .allowsHitTesting(false)
                }

            // Pure jewel-clear aurora gradient fill with whisper-soft top hairline and diffused glow
            let fillStyle: AnyShapeStyle = explicitTint.map { c in
                AnyShapeStyle(LinearGradient(colors: [c.opacity(0.80), c], startPoint: .leading, endPoint: .trailing))
            } ?? AnyShapeStyle(LinearGradient(colors: [theme.accentSecondary, theme.accent], startPoint: .leading, endPoint: .trailing))

            shape
                .fill(fillStyle)
                .overlay {
                    shape
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(isDark ? 0.28 : 0.45), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.5
                        )
                        .allowsHitTesting(false)
                }
                .frame(width: fillWidth)
                .opacity(clamped > 0 ? 1 : 0)
                .shadow(
                    color: glow ? resolvedColor.opacity(0.42 * config.shadowIntensity) : .clear,
                    radius: glow ? 7 : 0,
                    y: glow ? 2 : 0
                )
        } else {
            // Flat neutral solid matte track and single-color fill (zero gradient, zero rim, zero glow)
            shape
                .fill(Color.primary.opacity(isDark ? 0.16 : 0.11))

            shape
                .fill(resolvedColor)
                .frame(width: fillWidth)
                .opacity(clamped > 0 ? 1 : 0)
        }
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
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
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
        let explicitTint = tint ?? overrides.tint
        let resolvedColor = explicitTint ?? theme.accent
        let leadingColor = explicitTint?.opacity(0.80) ?? theme.accentSecondary
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let isDark = theme.isDark
        let scale = overrides.resolvedAnimationScale()
        let disableMotion = reduceMotion || scale == 0
        Group {
            if let clamped {
                ZStack {
                    ringTrack(usesGlass: usesGlass, isDark: isDark)
                    determinateArc(
                        clamped: clamped,
                        resolvedColor: resolvedColor,
                        leadingColor: leadingColor,
                        usesGlass: usesGlass
                    )
                }
                .animation(disableMotion ? nil : .easeInOut(duration: overrides.scaledDuration(0.25)), value: clamped)
            } else {
                ZStack {
                    ringTrack(usesGlass: usesGlass, isDark: isDark)
                    indeterminateArc(
                        resolvedColor: resolvedColor,
                        leadingColor: leadingColor,
                        usesGlass: usesGlass
                    )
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

    @ViewBuilder
    private func ringTrack(usesGlass: Bool, isDark: Bool) -> some View {
        Circle()
            .inset(by: lineWidth / 2)
            .stroke(
                usesGlass
                    ? Color.primary.opacity(isDark ? 0.13 : 0.08)
                    : Color.primary.opacity(isDark ? 0.16 : 0.11),
                lineWidth: lineWidth
            )
    }

    @ViewBuilder
    private func determinateArc(
        clamped: Double,
        resolvedColor: Color,
        leadingColor: Color,
        usesGlass: Bool
    ) -> some View {
        if usesGlass {
            let gradient = AngularGradient(
                gradient: Gradient(stops: [
                    .init(color: leadingColor, location: 0.0),
                    .init(color: resolvedColor, location: 0.72),
                    .init(color: resolvedColor, location: 0.94),
                    .init(color: leadingColor, location: 1.0),
                ]),
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: clamped)
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(
                    color: resolvedColor.opacity(0.34 * config.shadowIntensity),
                    radius: size < 24 ? 4 : 6,
                    y: 1
                )
                .opacity(clamped > 0.001 ? 1 : 0)
        } else {
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: clamped)
                .stroke(resolvedColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(clamped > 0.001 ? 1 : 0)
        }
    }

    @ViewBuilder
    private func indeterminateArc(
        resolvedColor: Color,
        leadingColor: Color,
        usesGlass: Bool
    ) -> some View {
        if usesGlass {
            let gradient = AngularGradient(
                gradient: Gradient(stops: [
                    .init(color: leadingColor.opacity(0.78), location: 0.0),
                    .init(color: resolvedColor, location: 0.25),
                    .init(color: leadingColor.opacity(0.78), location: 1.0),
                ]),
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: 0.25)
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .shadow(
                    color: resolvedColor.opacity(0.34 * config.shadowIntensity),
                    radius: size < 24 ? 4 : 6,
                    y: 1
                )
        } else {
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: 0.25)
                .stroke(resolvedColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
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
