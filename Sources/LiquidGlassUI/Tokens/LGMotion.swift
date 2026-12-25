import SwiftUI

/// Reusable motion and transition primitives honoring `accessibilityReduceMotion` and `LGComponentConfig`.
public enum LGMotion {
    public static let snappy = Animation.easeOut(duration: 0.16)
    public static let smooth = Animation.easeInOut(duration: 0.24)
    public static let gentle = Animation.spring(response: 0.42, dampingFraction: 0.92)
    public static let bouncy = Animation.spring(response: 0.34, dampingFraction: 0.64)

    public static func slideTransition(from edge: Edge = .bottom, distance: CGFloat = 14) -> AnyTransition {
        .asymmetric(
            insertion: .move(edge: edge).combined(with: .opacity),
            removal: .opacity
        )
    }

    public static var scaleFadeTransition: AnyTransition {
        .scale(scale: 0.94).combined(with: .opacity)
    }

    public static var glassRevealTransition: AnyTransition {
        .scale(scale: 0.97).combined(with: .opacity)
    }
}

private struct LGAnimatedAppearModifier: ViewModifier {
    let delay: Double
    let offsetY: CGFloat
    let scaleFrom: CGFloat

    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config

    func body(content: Content) -> some View {
        content
            .opacity(appeared || reduceMotion ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : offsetY)
            .scaleEffect(appeared || reduceMotion ? 1 : scaleFrom)
            .onAppear {
                if reduceMotion || config.motion == .instant {
                    appeared = true
                } else {
                    withAnimation(config.motion.animation.delay(delay)) {
                        appeared = true
                    }
                }
            }
    }
}

private struct LGPressBounceModifier: ViewModifier {
    let scale: CGFloat
    @GestureState private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    func body(content: Content) -> some View {
        let animates = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
        content
            .scaleEffect(pressed && !reduceMotion ? scale : 1)
            .animation(animates ? LGMotion.bouncy : nil, value: pressed)
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 60, maximumDistance: 8)
                    .updating($pressed) { current, state, _ in
                        let allowPress = MainActor.assumeIsolated { !LGFocusVisibilityModel.shared.pointerScrolling }
                        if allowPress {
                            state = current
                        }
                    }
            )
    }
}

private struct LGShakeModifier: ViewModifier {
    let trigger: Int
    @State private var offsetX: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(x: offsetX)
            .onChange(of: trigger) { _, _ in
                guard !reduceMotion else { return }
                Task { @MainActor in
                    let sequence: [CGFloat] = [-7, 7, -5, 5, -2, 2, 0]
                    for step in sequence {
                        withAnimation(.linear(duration: 0.04)) {
                            offsetX = step
                        }
                        try? await Task.sleep(for: .milliseconds(40))
                    }
                }
            }
    }
}

private struct LGShimmerModifier: ViewModifier {
    let isActive: Bool
    @State private var phase: CGFloat = -1
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay {
            if isActive && !reduceMotion {
                GeometryReader { proxy in
                    let width = max(1, proxy.size.width)
                    LinearGradient(
                        colors: [.clear, .white.opacity(scheme == .dark ? 0.14 : 0.36), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: width * 0.55)
                    .offset(x: phase * width)
                    .onAppear {
                        phase = -1
                        withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                            phase = 1.4
                        }
                    }
                }
                .allowsHitTesting(false)
                .clipped()
            }
        }
    }
}

private struct LGParallaxCardModifier: ViewModifier {
    let maxTiltDegrees: Double
    @State private var tilt = CGSize.zero
    @State private var viewSize = CGSize.zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { newSize in
                if abs(viewSize.width - newSize.width) > 1 || abs(viewSize.height - newSize.height) > 1 {
                    viewSize = newSize
                }
            }
            .rotation3DEffect(.degrees(reduceMotion ? 0 : -Double(tilt.height) * maxTiltDegrees), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(reduceMotion ? 0 : Double(tilt.width) * maxTiltDegrees), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .onContinuousHover { phase in
                guard !reduceMotion else { return }
                switch phase {
                case .active(let location):
                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                    let halfW = max(1, (viewSize.width > 1 ? viewSize.width : 200) * 0.5)
                    let halfH = max(1, (viewSize.height > 1 ? viewSize.height : 160) * 0.5)
                    let nx = max(-1, min(1, (location.x - halfW) / halfW))
                    let ny = max(-1, min(1, (location.y - halfH) / halfH))
                    withAnimation(.easeOut(duration: 0.12)) {
                        tilt = CGSize(width: nx, height: ny)
                    }
                case .ended:
                    withAnimation(LGMotion.gentle) {
                        tilt = .zero
                    }
                }
            }
    }
}

private struct LGFlipFaceModifier: ViewModifier, Animatable {
    nonisolated var angle: Double
    let isBack: Bool

    nonisolated var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let visible = isBack ? (angle >= 90) : (angle < 90)
        let faceAngle = isBack ? (angle - 180) : angle
        content
            .opacity(visible ? 1 : 0)
            .rotation3DEffect(.degrees(faceAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

/// Interactive 3D flip card transitioning smoothly between front and back content.
public struct LGFlipCard<Front: View, Back: View>: View {
    @Binding public var isFlipped: Bool
    @ViewBuilder public var front: () -> Front
    @ViewBuilder public var back: () -> Back

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        isFlipped: Binding<Bool>,
        @ViewBuilder front: @escaping () -> Front,
        @ViewBuilder back: @escaping () -> Back
    ) {
        _isFlipped = isFlipped
        self.front = front
        self.back = back
    }

    private var flipAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        let base = Animation.spring(response: 0.45, dampingFraction: 0.80)
        return scale == 1 ? base : base.speed(1 / scale)
    }

    public var body: some View {
        let targetAngle: Double = isFlipped ? 180 : 0
        ZStack {
            front()
                .modifier(LGFlipFaceModifier(angle: targetAngle, isBack: false))
                .allowsHitTesting(!isFlipped)
                .accessibilityHidden(isFlipped)
            back()
                .modifier(LGFlipFaceModifier(angle: targetAngle, isBack: true))
                .allowsHitTesting(isFlipped)
                .accessibilityHidden(!isFlipped)
        }
        .animation(flipAnimation, value: isFlipped)
    }
}

public extension View {
    /// Staggered smooth entrance animation (opacity + slide + subtle scale).
    func lgAnimatedAppear(delay: Double = 0, offsetY: CGFloat = 12, scaleFrom: CGFloat = 0.97) -> some View {
        modifier(LGAnimatedAppearModifier(delay: delay, offsetY: offsetY, scaleFrom: scaleFrom))
    }

    /// Tactile spring scale bounce on press.
    func lgPressBounce(scale: CGFloat = 0.96) -> some View {
        modifier(LGPressBounceModifier(scale: scale))
    }

    /// Horizontal shake feedback triggered whenever `trigger` increments (e.g., invalid OTP or form error).
    func lgShake(trigger: Int) -> some View {
        modifier(LGShakeModifier(trigger: trigger))
    }

    /// Subtle compositor shimmer highlight across any loading or hero surface.
    func lgShimmer(_ active: Bool = true) -> some View {
        modifier(LGShimmerModifier(isActive: active))
    }

    /// Subtle 3D tilt hover effect for featured cards and cover art.
    func lgParallaxTilt(maxDegrees: Double = 5) -> some View {
        modifier(LGParallaxCardModifier(maxTiltDegrees: maxDegrees))
    }
}
