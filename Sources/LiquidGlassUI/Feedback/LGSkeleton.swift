import SwiftUI

/// Glass loading skeleton placeholder with compositor shimmer (static when Reduce Motion is on).
public struct LGSkeleton: View {
    public var cornerRadius: CGFloat {
        didSet { explicitCornerRadius = cornerRadius }
    }
    public var width: CGFloat?
    public var height: CGFloat
    public var tint: Color?
    private var explicitCornerRadius: CGFloat?

    @State private var phase: CGFloat = -1
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        cornerRadius: CGFloat? = nil,
        width: CGFloat? = nil,
        height: CGFloat = 14,
        tint: Color? = nil
    ) {
        self.cornerRadius = cornerRadius ?? LG.Radius.sm
        self.explicitCornerRadius = cornerRadius
        self.width = width
        self.height = height
        self.tint = tint
    }

    public var body: some View {
        let resolvedRadius = overrides.resolvedCornerRadius(explicit: explicitCornerRadius, base: cornerRadius, config: config)
        let shape = RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
        let baseOpacity: Double = scheme == .dark ? 0.10 : 0.08
        let shimmerOpacity: Double = scheme == .dark ? 0.12 : 0.34
        let scale = overrides.resolvedAnimationScale()
        let shouldAnimate = !reduceMotion && !reduceTransparency && scale > 0
        let fillColor = tint.map { $0.opacity(scheme == .dark ? 0.16 : 0.12) } ?? Color.primary.opacity(baseOpacity)

        shape
            .fill(fillColor)
            .overlay {
                if shouldAnimate {
                    GeometryReader { proxy in
                        let w = max(1, proxy.size.width)
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(shimmerOpacity), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: w * 0.65)
                        .offset(x: phase * w)
                    }
                    .clipShape(shape)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: width, height: height)
            .onAppear {
                guard !reduceMotion, scale > 0 else { return }
                withAnimation(.linear(duration: overrides.scaledDuration(1.4)).repeatForever(autoreverses: false)) {
                    phase = 1.3
                }
            }
            .accessibilityHidden(true)
    }
}
