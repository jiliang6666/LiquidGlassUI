import LiquidGlassCore
import SwiftUI

/// Half-star personal rating control (1.0–5.0 in 0.5 increments), harmonized with
/// `LGStepper` and `LGSwitch` via a frosted glass capsule and theme-tinted stars.
public struct LGRatingBar: View {
    public enum Style: Sendable {
        /// Frosted glass capsule matching `LGStepper` (default).
        case capsule
        /// Bare stars suitable for custom HUD overlays.
        case plain
    }

    /// Optional muted warm-gold preset for apps preferring classic star color.
    public static let warmGold = Color(red: 0.85, green: 0.60, blue: 0.16)

    public let rating: Double?
    public var enabled: Bool
    public var style: Style
    /// Defaults to `theme.accent` so stars harmonize seamlessly with every palette.
    public var tint: Color?
    public var showsScore: Bool
    /// Number of stars (1…10).
    public var maxStars: Int
    /// When false, only whole-star ratings can be chosen.
    public var allowsHalf: Bool
    /// When true, choosing the current value again clears the rating.
    public var clearable: Bool
    /// Custom star glyph size; defaults to `13.5` and scales hit targets proportionally.
    public var starSize: CGFloat?
    /// Custom row/capsule height; expands automatically to fit `starSize`.
    public var height: CGFloat?
    /// Explicit corner radius for `.capsule` style; when both this and `overrides.cornerRadius` are `nil`, a capsule is used.
    public var cornerRadius: CGFloat?
    public let onChange: (Double?) -> Void

    @State private var hoveredValue: Double?
    @Environment(\.isEnabled) private var environmentEnabled
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        rating: Double?,
        enabled: Bool = true,
        style: Style = .capsule,
        tint: Color? = nil,
        showsScore: Bool = true,
        maxStars: Int = 5,
        allowsHalf: Bool = true,
        clearable: Bool = true,
        starSize: CGFloat? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        onChange: @escaping (Double?) -> Void
    ) {
        self.rating = rating
        self.enabled = enabled
        self.style = style
        self.tint = tint
        self.showsScore = showsScore
        self.maxStars = max(1, min(10, maxStars))
        self.allowsHalf = allowsHalf
        self.clearable = clearable
        self.starSize = starSize
        self.height = height
        self.cornerRadius = cornerRadius
        self.onChange = onChange
    }

    private var activeTint: Color { overrides.resolvedTint(explicit: tint, fallback: theme.highlight) }
    private var emptyStarColor: Color {
        scheme == .dark ? Color.white.opacity(0.14) : Color.primary.opacity(0.09)
    }

    private var interactive: Bool { enabled && environmentEnabled }

    private var hoveredStar: Int? { hoveredValue.map { Int($0.rounded(.up)) } }

    private var displayValue: Double {
        if let hoveredValue, interactive { return hoveredValue }
        return min(max(rating ?? 0, 0), Double(maxStars))
    }

    private static func formatted(_ value: Double) -> String { String(format: "%.1f", value) }

    /// Soft translucent star: a faint filled base with a gradient fill masked to `fraction` width.
    /// Avoids the hard outlined glyph of `star.leadinghalf.filled`.
    private func softStar(fraction: CGFloat, size: CGFloat, isDark: Bool) -> some View {
        let box = size * 1.1
        return ZStack {
            Image(systemName: "star.fill")
                .font(.system(size: size, weight: .regular))
                .foregroundStyle(emptyStarColor)
                .frame(width: box, height: size)
            Image(systemName: "star.fill")
                .font(.system(size: size, weight: .regular))
                .foregroundStyle(
                    LinearGradient(
                        colors: [activeTint.opacity(isDark ? 0.95 : 0.82), activeTint.opacity(isDark ? 0.70 : 0.58)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: activeTint.opacity(isDark ? 0.40 : 0.26), radius: 2.5, y: 0.5)
                .frame(width: box, height: size)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: box * fraction, height: size + 8)
                }
                .opacity(fraction > 0 ? 1 : 0)
        }
        .frame(width: box, height: size)
    }

    @ViewBuilder
    private func capsuleSurface(radius: CGFloat?, isDark: Bool, usesGlass: Bool) -> some View {
        if let radius {
            capsuleShapeSurface(
                RoundedRectangle(cornerRadius: max(0, radius), style: .continuous),
                isDark: isDark,
                usesGlass: usesGlass
            )
        } else {
            capsuleShapeSurface(Capsule(), isDark: isDark, usesGlass: usesGlass)
        }
    }

    private func capsuleShapeSurface<S: InsettableShape>(_ shape: S, isDark: Bool, usesGlass: Bool) -> some View {
        shape
            .fill(
                usesGlass
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: isDark
                                ? [theme.windowBase.opacity(0.46), theme.windowBase.opacity(0.30)]
                                : [Color.white.opacity(0.56), theme.windowBase.opacity(0.36)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    : AnyShapeStyle(theme.windowBase.opacity(reduceTransparency ? 1 : (isDark ? 0.38 : 0.56)))
            )
            .overlay {
                if usesGlass {
                    shape.fill(
                        LinearGradient(
                            colors: [.white.opacity(isDark ? 0.12 : 0.42), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .allowsHitTesting(false)
                }
            }
            .overlay {
                shape
                    .strokeBorder(
                        usesGlass
                            ? (isDark
                                ? LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [.white.opacity(0.86), .white.opacity(0.26), .black.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                            : LinearGradient(colors: [theme.border.opacity(0.65), theme.border.opacity(0.45)], startPoint: .top, endPoint: .bottom),
                        lineWidth: config.borderWidth(0.6)
                    )
                    .allowsHitTesting(false)
            }
    }

    public var body: some View {
        let isDark = scheme == .dark
        let resolvedStarSize = starSize.flatMap { $0.isFinite ? max(8, $0) : nil } ?? 13.5
        let sizeScale = resolvedStarSize / 13.5
        let cellWidth = (22 * sizeScale).rounded()
        let cellHeight = (24 * sizeScale).rounded()
        let buttonCorner = max(2, min(cellWidth / 2, 6 * sizeScale))
        let animates = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
        let resolvedRadius = cornerRadius ?? overrides.cornerRadius

        let row = HStack(spacing: 1) {
            ForEach(1...maxStars, id: \.self) { star in
                let fraction: CGFloat = displayValue >= Double(star) ? 1 : (displayValue >= Double(star) - 0.5 ? 0.5 : 0)
                let isHoverTarget = hoveredStar == star && interactive

                LGFocusButton(
                    cornerRadius: buttonCorner,
                    isEnabled: interactive,
                    accessibilityText: LGStrings.formatted("lg.rating.star", defaultValue: "%lld 星", star),
                    liftsOnHover: false,
                    scalesCornerRadius: false,
                    action: {
                        // The hovered half decides the value; keyboard activation falls back to a whole star.
                        let target = hoveredValue ?? Double(star)
                        onChange(clearable && rating == target ? nil : target)
                    }
                ) { _ in
                    softStar(fraction: fraction, size: resolvedStarSize, isDark: isDark)
                        .scaleEffect(isHoverTarget && !reduceMotion ? 1.14 : 1.0)
                        .frame(width: cellWidth, height: cellHeight)
                        .contentShape(Rectangle())
                }
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let location):
                        let next = allowsHalf && location.x < cellWidth / 2 ? Double(star) - 0.5 : Double(star)
                        if hoveredValue != next { hoveredValue = next }
                    case .ended:
                        if hoveredStar == star { hoveredValue = nil }
                    }
                }
                .animation(animates ? config.motion.animation : nil, value: hoveredValue)
            }

            if showsScore && (rating != nil || hoveredValue != nil) {
                Rectangle()
                    .fill(theme.border.opacity(isDark ? 0.55 : 0.45))
                    .frame(width: 0.5, height: max(10, resolvedStarSize - 0.5))
                    .padding(.horizontal, 5)
                    .accessibilityHidden(true)

                Text(Self.formatted(hoveredValue ?? displayValue))
                    .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(hoveredValue != nil ? activeTint : .primary)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .frame(minWidth: 24, alignment: .trailing)
                    .lineLimit(1)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .onHover { inside in
            if !inside { hoveredValue = nil }
        }

        Group {
            if style == .capsule {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
                let minCapsuleHeight = max(26, config.scaledSpace(30), cellHeight + 6)
                let resolvedHeight = max(cellHeight, overrides.resolvedControlHeight(explicit: height, fallback: minCapsuleHeight))
                row
                    .padding(.horizontal, config.scaledSpace(9))
                    .frame(height: resolvedHeight)
                    .background {
                        capsuleSurface(radius: resolvedRadius, isDark: isDark, usesGlass: usesGlass)
                    }
            } else {
                let plainHeight = (height != nil || overrides.controlHeight != nil)
                    ? max(cellHeight, overrides.resolvedControlHeight(explicit: height, fallback: cellHeight))
                    : nil
                row.frame(height: plainHeight)
            }
        }
        .opacity(interactive ? 1 : 0.45)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LGStrings.text("lg.rating.label", defaultValue: "评分"))
        .accessibilityValue(LGStrings.formatted("lg.rating.value", defaultValue: "%@ / %lld", Self.formatted(rating ?? 0), maxStars))
        .accessibilityAdjustableAction { direction in
            guard interactive else { return }
            let current = rating ?? 0
            switch direction {
            case .increment: onChange(min(Double(maxStars), current + (allowsHalf ? 0.5 : 1)))
            case .decrement: onChange(current - (allowsHalf ? 0.5 : 1) <= 0 ? nil : current - (allowsHalf ? 0.5 : 1))
            @unknown default: break
            }
        }
    }
}
