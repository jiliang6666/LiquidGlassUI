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
    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed && !reduceMotion ? scale : 1)
            .animation(reduceMotion ? nil : LGMotion.bouncy, value: pressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in pressed = true }
                    .onEnded { _ in pressed = false }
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(reduceMotion ? 0 : -Double(tilt.height) * maxTiltDegrees), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(reduceMotion ? 0 : Double(tilt.width) * maxTiltDegrees), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .onContinuousHover { phase in
                guard !reduceMotion else { return }
                switch phase {
                case .active(let location):
                    // Gently map normalized offset without needing an extra geometry reader.
                    let nx = max(-1, min(1, (location.x - 100) / 140))
                    let ny = max(-1, min(1, (location.y - 80) / 120))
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

/// Interactive 3D flip card transitioning smoothly between front and back content.
public struct LGFlipCard<Front: View, Back: View>: View {
    @Binding public var isFlipped: Bool
    @ViewBuilder public var front: () -> Front
    @ViewBuilder public var back: () -> Back

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        isFlipped: Binding<Bool>,
        @ViewBuilder front: @escaping () -> Front,
        @ViewBuilder back: @escaping () -> Back
    ) {
        _isFlipped = isFlipped
        self.front = front
        self.back = back
    }

    public var body: some View {
        ZStack {
            front()
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .allowsHitTesting(!isFlipped)
                .accessibilityHidden(isFlipped)
            back()
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .allowsHitTesting(isFlipped)
                .accessibilityHidden(!isFlipped)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.80), value: isFlipped)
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
