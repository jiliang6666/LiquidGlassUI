import LiquidGlassCore
import Observation
import OSLog
import SwiftUI

// MARK: - Surface Level Convenience Alias

public extension LGSurfaceLevel {
    /// Solid stage surface (L1) used when partial glass sheets expand to full height.
    static let l1: LGSurfaceLevel = .stage
}

// MARK: - Liquid Glass Variants

/// Optical material variant for floating Liquid Glass functional surfaces.
///
/// - `regular`: Adaptive translucent glass suitable for toolbars, popovers, and floating controls.
/// - `clear`: High-transparency glass reserved for media backdrops; applies an optional 35% dim scrim
///   behind the glass so foreground text and glyphs maintain readable contrast.
/// - `tinted`: Brand- or status-tinted glass for high-priority calls to action (keep <= 3 active per screen).
public enum LGGlassVariant: Equatable, Sendable {
    case regular
    case clear(dimsBackdrop: Bool = true)
    case tinted(Color, intensity: Double = 0.24)

    public var isTinted: Bool {
        if case .tinted = self { return true }
        return false
    }

    public var dimsBackdrop: Bool {
        if case .clear(let dims) = self { return dims }
        return false
    }

    public var tintColor: Color? {
        if case .tinted(let color, _) = self { return color }
        return nil
    }

    public var tintIntensity: Double {
        if case .tinted(_, let intensity) = self {
            return min(max(intensity, 0), 1)
        }
        return 0
    }
}

// MARK: - Tinted Surface Budget Tracker

/// Tracks simultaneously active `.tinted` Liquid Glass surfaces in a view hierarchy
/// and emits a gentle runtime diagnostic in debug builds when more than `limit` are active.
@MainActor
@Observable
public final class LGTintedBudget {
    public static let defaultLimit = 3
    public static let shared = LGTintedBudget()

    public let limit: Int
    public private(set) var activeIDs: Set<UUID> = []
    public private(set) var warningCount: Int = 0
    public var onWarning: (@MainActor (Int, Int) -> Void)?

    #if DEBUG
    private static let logger = Logger(subsystem: "LiquidGlassUI", category: "GlassBudget")
    #endif

    public init(
        limit: Int = LGTintedBudget.defaultLimit,
        onWarning: (@MainActor (Int, Int) -> Void)? = nil
    ) {
        self.limit = max(1, limit)
        self.onWarning = onWarning
    }

    public var activeCount: Int { activeIDs.count }

    public var isExceeded: Bool { activeIDs.count > limit }

    public func register(_ id: UUID) {
        let inserted = activeIDs.insert(id).inserted
        guard inserted else { return }
        if activeIDs.count > limit {
            warningCount += 1
            onWarning?(activeIDs.count, limit)
            #if DEBUG
            Self.logger.notice(
                "LiquidGlassUI: \(self.activeIDs.count) tinted glass surfaces are active simultaneously (recommended maximum is \(self.limit)). Reserve `.tinted` for primary calls to action."
            )
            #endif
        }
    }

    public func unregister(_ id: UUID) {
        activeIDs.remove(id)
    }

    public func reset() {
        activeIDs.removeAll()
        warningCount = 0
    }
}

private struct LGTintedBudgetKey: EnvironmentKey {
    static let defaultValue: LGTintedBudget? = nil
}

public extension EnvironmentValues {
    /// Optional scoped tracker for simultaneously active `.tinted` Liquid Glass surfaces.
    var lgTintedBudget: LGTintedBudget? {
        get { self[LGTintedBudgetKey.self] }
        set { self[LGTintedBudgetKey.self] = newValue }
    }
}

public extension View {
    /// Scopes a dedicated `LGTintedBudget` tracker to this view subtree.
    func lgTintedBudget(_ budget: LGTintedBudget) -> some View {
        environment(\.lgTintedBudget, budget)
    }
}

// MARK: - Unified Glass Surface Modifier

private struct LGGlassSurfaceModifier: ViewModifier {
    let variant: LGGlassVariant
    let cornerRadius: CGFloat
    let interactive: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.lgTintedBudget) private var injectedBudget

    @State private var budgetToken = UUID()
    @State private var registeredBudget: LGTintedBudget?
    @State private var isHovered = false
    @GestureState private var gesturePressed = false

    private var effectiveRadius: CGFloat {
        if cornerRadius >= 900 { return cornerRadius }
        return overrides.resolvedCornerRadius(base: cornerRadius, config: config)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
    }

    private var activeBudget: LGTintedBudget {
        injectedBudget ?? LGTintedBudget.shared
    }

    func body(content: Content) -> some View {
        let isPressed = interactive && gesturePressed
        let animatedScale: CGFloat = (isPressed && !reduceMotion && config.motion != .instant) ? 0.985 : 1.0

        content
            .background { glassBackdrop }
            .overlay { interactiveHighlight(isPressed: isPressed) }
            .overlay { specularRim }
            .scaleEffect(animatedScale)
            .lgAnimation(LGMotion.pressDown, value: isPressed)
            .lgAnimation(LGMotion.easeOut(0.14), value: isHovered)
            .modifier(LGGlassInteractiveTracker(interactive: interactive, isHovered: $isHovered, gesturePressed: $gesturePressed))
            .onAppear {
                syncBudgetRegistration(isTinted: variant.isTinted)
            }
            .onChange(of: variant.isTinted) { _, isTinted in
                syncBudgetRegistration(isTinted: isTinted)
            }
            .onChange(of: ObjectIdentifier(activeBudget)) { _, _ in
                syncBudgetRegistration(isTinted: variant.isTinted)
            }
            .onDisappear {
                registeredBudget?.unregister(budgetToken)
                registeredBudget = nil
            }
    }

    private func syncBudgetRegistration(isTinted: Bool) {
        let target = activeBudget
        if let previous = registeredBudget, previous !== target || !isTinted {
            previous.unregister(budgetToken)
            registeredBudget = nil
        }
        if isTinted && registeredBudget !== target {
            target.register(budgetToken)
            registeredBudget = target
        }
    }

    @ViewBuilder
    private var glassBackdrop: some View {
        let isDark = scheme == .dark
        let usesDynamic = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)

        if #available(macOS 26.0, iOS 26.0, *), usesDynamic {
            ZStack {
                if variant.dimsBackdrop {
                    shape
                        .fill(Color.black.opacity(0.35))
                        .allowsHitTesting(false)
                }
                Color.clear
                    .glassEffect(resolvedNativeGlass, in: shape)
            }
        } else {
            ZStack {
                if reduceTransparency {
                    shape.fill(theme.windowBase)
                    if let tint = variant.tintColor {
                        shape.fill(tint.opacity(max(0.18, variant.tintIntensity * 0.85)))
                    } else if variant.dimsBackdrop {
                        shape.fill(Color.black.opacity(0.35))
                    }
                } else {
                    // Low-version macOS / dynamicGlass-off fallback: crisp solid/tinted backing with zero blur material.
                    switch variant {
                    case .regular:
                        shape.fill(theme.windowBase.opacity(isDark ? 0.94 : 0.92))
                    case .clear(let dimsBackdrop):
                        if dimsBackdrop {
                            shape.fill(Color.black.opacity(0.35))
                        }
                        shape.fill(theme.windowBase.opacity(isDark ? 0.78 : 0.76))
                    case .tinted(let color, let intensity):
                        let clamped = min(max(intensity, 0), 1)
                        shape
                            .fill(theme.windowBase.opacity(isDark ? 0.90 : 0.92))
                            .overlay {
                                shape.fill(color.opacity(isDark ? min(0.85, clamped + 0.12) : clamped))
                            }
                    }
                }

                // Soft hairline edge and top specular highlight matching classic card/button surfaces.
                shape.strokeBorder(
                    theme.border.opacity(isDark ? 0.65 : 0.80),
                    lineWidth: config.borderWidth(0.65)
                )
                .allowsHitTesting(false)

                shape
                    .fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(isDark ? 0.08 : 0.34),
                                .clear,
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .allowsHitTesting(false)
            }
            .shadow(
                color: .black.opacity((isDark ? 0.30 : 0.10) * config.shadowIntensity),
                radius: variant.isTinted ? 12 : 10,
                y: 4
            )
        }
    }

    @available(macOS 26.0, iOS 26.0, *)
    private var resolvedNativeGlass: Glass {
        let base: Glass = switch variant {
        case .regular:
            .regular
        case .clear:
            .clear
        case .tinted(let color, let intensity):
            .regular.tint(color.opacity(min(max(intensity, 0.05), 1.0)))
        }
        return interactive ? base.interactive() : base
    }

    @ViewBuilder
    private func interactiveHighlight(isPressed: Bool) -> some View {
        if interactive {
            shape
                .fill(
                    Color.white.opacity(
                        isPressed ? 0.14 : (isHovered ? (scheme == .dark ? 0.08 : 0.18) : 0)
                    )
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private var specularRim: some View {
        let isDark = scheme == .dark
        let increased = contrast == .increased
        let borderLineWidth = config.borderWidth(increased ? 1.5 : 0.75)

        return ZStack {
            if increased {
                shape
                    .strokeBorder(
                        variant.tintColor ?? (isDark ? Color.white.opacity(0.85) : Color.primary.opacity(0.65)),
                        lineWidth: borderLineWidth
                    )
            } else {
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: isDark
                                ? [.white.opacity(0.32), .white.opacity(0.08)]
                                : [.white.opacity(0.88), .white.opacity(0.28), .black.opacity(0.08)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: borderLineWidth
                    )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct LGGlassInteractiveTracker: ViewModifier {
    let interactive: Bool
    @Binding var isHovered: Bool
    var gesturePressed: GestureState<Bool>

    func body(content: Content) -> some View {
        let isInteractive = interactive
        content
            .onHover { hovering in
                if hovering {
                    guard isInteractive, !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                    if !isHovered { isHovered = true }
                } else if isHovered {
                    isHovered = false
                }
            }
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 60, maximumDistance: 8)
                    .updating(gesturePressed) { current, state, _ in
                        let allowPress = isInteractive && MainActor.assumeIsolated { !LGFocusVisibilityModel.shared.pointerScrolling }
                        if allowPress {
                            state = current
                        }
                    },
                including: interactive ? .all : .none
            )
    }
}

public extension View {
    /// Applies a Liquid Glass surface variant with specular rim, concentric highlight,
    /// increased-contrast borders, and reduced-transparency fallback.
    func lgGlass(
        _ variant: LGGlassVariant = .regular,
        cornerRadius: CGFloat = 16,
        interactive: Bool = false
    ) -> some View {
        modifier(LGGlassSurfaceModifier(variant: variant, cornerRadius: cornerRadius, interactive: interactive))
    }
}

// MARK: - Sheet Detents & Surface Transition

/// Presentation detent controlling whether a sheet uses translucent glass or solid readable backing.
public enum LGSheetDetent: Equatable, Sendable {
    case half
    case full
    case custom(CGFloat)

    /// Normalized vertical height fraction in `0.2...1.0`.
    public var heightFraction: CGFloat {
        switch self {
        case .half: 0.5
        case .full: 1.0
        case .custom(let fraction): min(max(fraction, 0.2), 1.0)
        }
    }

    /// True when the sheet occupies full height (or >= 92% of the viewport) and transitions to a solid surface.
    public var isFullHeight: Bool {
        switch self {
        case .half: false
        case .full: true
        case .custom(let fraction): fraction >= 0.92
        }
    }

    /// Partial sheets float with Liquid Glass translucency; full sheets switch to solid `LGSurfaceLevel.l1`.
    public var usesGlassSurface: Bool {
        !isFullHeight
    }

    /// Partial sheets are inset slightly so underlying context stays visible along the edges.
    public var horizontalInset: CGFloat {
        isFullHeight ? 0 : 12
    }
}

private struct LGSheetSurfaceModifier: ViewModifier {
    let detent: LGSheetDetent
    let cornerRadius: CGFloat

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let effectiveRadius = detent.isFullHeight ? max(8, cornerRadius * 0.5) : cornerRadius
        let transitionAnimation = reduceMotion ? LGMotion.reducedFade() : LGMotion.drawer

        VStack(spacing: 0) {
            if !detent.isFullHeight {
                Capsule()
                    .fill(scheme == .dark ? Color.white.opacity(0.28) : Color.primary.opacity(0.20))
                    .frame(width: 36, height: 4)
                    .padding(.top, LG.Space.sm)
                    .padding(.bottom, LG.Space.xs)
                    .accessibilityHidden(true)
            }
            content
        }
        .frame(maxWidth: .infinity)
        .modifier(LGSheetBackingSwitch(isFullHeight: detent.isFullHeight, cornerRadius: effectiveRadius))
        .padding(.horizontal, detent.horizontalInset)
        .animation(transitionAnimation, value: detent)
    }
}

private struct LGSheetBackingSwitch: ViewModifier {
    let isFullHeight: Bool
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        // Keep `content` under a single stable view branch so detent transitions never destroy child @State or focus.
        content
            .background {
                if isFullHeight {
                    Color.clear.lgSolidSurface(.l1, radius: cornerRadius)
                } else {
                    Color.clear.lgGlass(.regular, cornerRadius: cornerRadius)
                }
            }
    }
}

public extension View {
    /// Styles a sheet container with floating Liquid Glass at partial detents and transitions cleanly
    /// to a solid readable `LGSurfaceLevel.l1` surface at full height.
    func lgSheetSurface(
        detent: LGSheetDetent = .half,
        cornerRadius: CGFloat = 24
    ) -> some View {
        modifier(LGSheetSurfaceModifier(detent: detent, cornerRadius: cornerRadius))
    }
}
