import LiquidGlassCore
import SwiftUI

// MARK: - Z-axis ordering

/// Strict spatial layer order (HIG "Spatial layout" mapped to a desktop/mobile canvas).
///
/// `canvas → content → shell → floating → modal → toast`. Use these instead of ad-hoc `zIndex` numbers.
public enum LGLayer {
    public static let canvas: Double = 0
    /// Solid content cards, tables, forms.
    public static let content: Double = 10
    /// Floating glass chrome: toolbar, sidebar, dock.
    public static let shell: Double = 100
    /// Light popovers: menus, tooltips, hover cards, pickers.
    public static let floating: Double = 300
    /// Blocking surfaces: dialogs, drawers, lightbox, confirmation.
    public static let modal: Double = 900
    /// Non-blocking transient notifications.
    public static let toast: Double = 1000
}

// MARK: - Concentric corners

/// Concentric-corner helper: `R_inner = max(minimum, R_outer − padding)`.
public enum LGConcentric {
    public static func radius(outer: CGFloat, padding: CGFloat, minimum: CGFloat = 4) -> CGFloat {
        max(minimum, outer - max(0, padding))
    }
}

// MARK: - Control size ladder

/// Shared control sizing ladder so every field/button lines up (macOS-style pointer heights).
public enum LGControlSize: String, CaseIterable, Sendable {
    case small
    case regular
    case large

    /// Input-like controls: 26 / 32 / 38.
    public var inputHeight: CGFloat {
        switch self {
        case .small: 26
        case .regular: 32
        case .large: 38
        }
    }

    /// Standard buttons: 30 / 36 / 42.
    public var buttonHeight: CGFloat {
        switch self {
        case .small: 30
        case .regular: 36
        case .large: 42
        }
    }

    /// Glass buttons: 32 / 40 / 48.
    public var glassButtonHeight: CGFloat {
        switch self {
        case .small: 32
        case .regular: 40
        case .large: 48
        }
    }

    /// Compact segmented/toggle item height: 22 / 26 / 32.
    public var segmentHeight: CGFloat {
        switch self {
        case .small: 22
        case .regular: 26
        case .large: 32
        }
    }

    public var fontSize: CGFloat {
        switch self {
        case .small: 12
        case .regular: 13
        case .large: 14
        }
    }
}

// MARK: - Physics

/// Fluid-interface physics shared by sliders, drawers and sheets.
public enum LGPhysics {
    /// Apple exponential-decay momentum projection: predicted travel for a release velocity (pt/s).
    /// `decelerationRate` 0.998 matches scrolling, 0.99 gives crisper snapping.
    public static func projectMomentum(velocity: CGFloat, decelerationRate: CGFloat = 0.998) -> CGFloat {
        guard velocity.isFinite else { return 0 }
        let rate = min(max(decelerationRate, 0), 0.9999)
        return (velocity / 1000) * rate / (1 - rate)
    }

    /// Rubber-band resistance for dragging past a boundary: more overshoot means more damping.
    public static func rubberband(overshoot: CGFloat, dimension: CGFloat, constant: CGFloat = 0.55) -> CGFloat {
        guard overshoot.isFinite, dimension > 0 else { return 0 }
        let sign: CGFloat = overshoot < 0 ? -1 : 1
        let magnitude = abs(overshoot)
        return sign * (magnitude * dimension * constant) / (dimension + constant * magnitude)
    }

    /// Picks the snap point closest to where momentum would carry `position`.
    public static func snapTarget(position: CGFloat, velocity: CGFloat, points: [CGFloat], decelerationRate: CGFloat = 0.99) -> CGFloat? {
        guard !points.isEmpty else { return nil }
        let projected = position + projectMomentum(velocity: velocity, decelerationRate: decelerationRate)
        return points.min { abs($0 - projected) < abs($1 - projected) }
    }
}

// MARK: - Motion curves

public extension LGMotion {
    /// Instant press / light exit curve (`cubic-bezier(0.23, 1, 0.32, 1)`).
    static func easeOut(_ duration: Double = 0.15) -> Animation {
        .timingCurve(0.23, 1, 0.32, 1, duration: duration)
    }

    /// Popover / slider / FLIP curve (`cubic-bezier(0.32, 0.72, 0, 1)`).
    static func drawerCurve(_ duration: Double = 0.24) -> Animation {
        .timingCurve(0.32, 0.72, 0, 1, duration: duration)
    }

    /// Light springy overshoot for release-and-settle (`cubic-bezier(0.34, 1.4, 0.64, 1)`).
    static func springy(_ duration: Double = 0.22) -> Animation {
        .timingCurve(0.34, 1.4, 0.64, 1, duration: duration)
    }

    /// 85 ms press-down response.
    static let pressDown = easeOut(0.085)
    /// 150 ms light exit.
    static let exit = easeOut(0.15)
    /// 240 ms popover / indicator slide.
    static let popover = drawerCurve(0.24)
    /// 320 ms drawer / stack movement.
    static let drawer = drawerCurve(0.32)
    /// Critically damped spring for position changes with no throw velocity (no overshoot).
    static let criticalSpring = Animation.spring(response: 0.35, dampingFraction: 1.0)
    /// Slightly under-damped spring reserved for gesture releases that carry velocity.
    static let gestureSpring = Animation.spring(response: 0.35, dampingFraction: 0.8)

    /// Reduce-motion fallback: a short pure-opacity cross-fade (never movement or scale).
    static func reducedFade(_ duration: Double = 0.15) -> Animation {
        .linear(duration: duration)
    }
}

public extension View {
    /// Applies `animation` normally, or a short opacity-friendly fade when Reduce Motion is on.
    func lgAnimation<V: Equatable>(_ animation: Animation?, value: V) -> some View {
        modifier(LGAdaptiveAnimationModifier(animation: animation, value: value))
    }
}

private struct LGAdaptiveAnimationModifier<V: Equatable>: ViewModifier {
    let animation: Animation?
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? LGMotion.reducedFade() : animation, value: value)
    }
}

// MARK: - Solid content surfaces

/// Opaque content-layer surface levels (L0 canvas → L3 elevated). Content never uses Liquid Glass;
/// these give lists, forms and tables a calm solid base that rises in lightness in dark mode.
public enum LGSurfaceLevel: Int, CaseIterable, Sendable {
    case canvas = 0
    case stage = 1
    case surface = 2
    case elevated = 3
}

private struct LGSolidSurfaceModifier: ViewModifier {
    let level: LGSurfaceLevel
    let radius: CGFloat

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let isDark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: config.scaledRadius(radius), style: .continuous)
        let lift = Double(level.rawValue)
        // Dark mode rises in lightness per level (never pure black); light mode steps toward white.
        let overlay: Color = isDark ? Color.white.opacity(0.025 * lift) : Color.white.opacity(0.18 * min(lift, 2))
        content.background {
            shape
                .fill(theme.windowBase)
                .overlay { shape.fill(overlay) }
                .overlay {
                    shape.strokeBorder(
                        theme.border.opacity(contrast == .increased ? 0.95 : (isDark ? 0.55 : 0.4)),
                        lineWidth: config.borderWidth(contrast == .increased ? 1 : 0.6)
                    )
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .top) {
                    // Hairline highlight on dark elevated surfaces replaces the light-mode drop shadow.
                    if isDark && level.rawValue >= 2 {
                        shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.12), .clear], startPoint: .top, endPoint: .center),
                            lineWidth: 0.75
                        )
                        .allowsHitTesting(false)
                    }
                }
                .shadow(
                    color: .black.opacity(isDark ? 0 : 0.05 * lift * config.shadowIntensity),
                    radius: 4 + lift * 3,
                    y: 1 + lift
                )
        }
    }
}

public extension View {
    /// Solid (non-glass) surface for content-layer containers.
    func lgSolidSurface(_ level: LGSurfaceLevel = .surface, radius: CGFloat = LG.Radius.md) -> some View {
        modifier(LGSolidSurfaceModifier(level: level, radius: radius))
    }
}
