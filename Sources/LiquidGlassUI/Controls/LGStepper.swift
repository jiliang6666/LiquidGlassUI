import SwiftUI

/// Glass capsule numeric stepper with monospaced digits and full accessibility adjustable actions.
public struct LGStepper: View {
    @Binding public var value: Int
    public let range: ClosedRange<Int>
    public var step: Int
    public var unitSuffix: String
    public var tint: Color?
    public var height: CGFloat?
    /// Explicit corner radius; when both this and `overrides.cornerRadius` are `nil`, a capsule is used.
    public var cornerRadius: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        value: Binding<Int>,
        in range: ClosedRange<Int>,
        step: Int = 1,
        unitSuffix: String = "",
        tint: Color? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        _value = value
        self.range = range
        self.step = max(1, step)
        self.unitSuffix = unitSuffix
        self.tint = tint
        self.height = height
        self.cornerRadius = cornerRadius
    }

    private var canDecrement: Bool { isEnabled && value > range.lowerBound }
    private var canIncrement: Bool { isEnabled && value < range.upperBound }

    private func steppedDown() -> Int {
        let (diff, overflow) = value.subtractingReportingOverflow(step)
        return overflow ? range.lowerBound : max(range.lowerBound, diff)
    }

    private func steppedUp() -> Int {
        let (sum, overflow) = value.addingReportingOverflow(step)
        return overflow ? range.upperBound : min(range.upperBound, sum)
    }

    public var body: some View {
        let isDark = scheme == .dark
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let resolvedTint = tint ?? overrides.tint
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: max(26, config.scaledSpace(30)))
        let buttonSize = max(16, (resolvedHeight - 6).rounded())
        let resolvedRadius = cornerRadius ?? overrides.cornerRadius
        let animates = !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0

        HStack(spacing: 4) {
            LGIconButton(
                systemImage: "minus",
                label: LGStrings.text("lg.stepper.decrease", defaultValue: "减少"),
                tooltip: "",
                tint: resolvedTint,
                size: buttonSize,
                action: { value = steppedDown() }
            )
            .disabled(!canDecrement)

            Text("\(value)\(unitSuffix)")
                .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign).monospacedDigit())
                .foregroundStyle(.primary)
                .frame(minWidth: 36)
                .padding(.horizontal, config.scaledSpace(4))
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(value)))
                .animation(animates ? config.motion.animation : nil, value: value)

            LGIconButton(
                systemImage: "plus",
                label: LGStrings.text("lg.stepper.increase", defaultValue: "增加"),
                tooltip: "",
                tint: resolvedTint,
                size: buttonSize,
                action: { value = steppedUp() }
            )
            .disabled(!canIncrement)
        }
        .padding(.horizontal, config.scaledSpace(4))
        .frame(height: resolvedHeight)
        .background {
            stepperSurface(radius: resolvedRadius, tint: resolvedTint, isDark: isDark, usesGlass: usesGlass)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityValue("\(value)\(unitSuffix)")
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            switch direction {
            case .increment: value = steppedUp()
            case .decrement: value = steppedDown()
            @unknown default: break
            }
        }
    }

    @ViewBuilder
    private func stepperSurface(radius: CGFloat?, tint: Color?, isDark: Bool, usesGlass: Bool) -> some View {
        if let radius {
            stepperShapeSurface(
                RoundedRectangle(cornerRadius: max(0, radius), style: .continuous),
                tint: tint,
                isDark: isDark,
                usesGlass: usesGlass
            )
        } else {
            stepperShapeSurface(Capsule(), tint: tint, isDark: isDark, usesGlass: usesGlass)
        }
    }

    private func stepperShapeSurface<S: InsettableShape>(_ shape: S, tint: Color?, isDark: Bool, usesGlass: Bool) -> some View {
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
                if let tint {
                    shape.fill(tint.opacity(isDark ? 0.08 : 0.05))
                        .allowsHitTesting(false)
                }
            }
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
}
