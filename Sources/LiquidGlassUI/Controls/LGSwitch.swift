import LiquidGlassCore
import SwiftUI

private extension LGButtonSize {
    init(controlSize: LGControlSize) {
        switch controlSize {
        case .small: self = .small
        case .regular: self = .regular
        case .large: self = .large
        }
    }
}

/// Custom glass toggle switch preventing duplicate system focus rings.
public struct LGSwitch: View {
    @Binding public var isOn: Bool
    public var size: LGButtonSize
    /// On-state accent; defaults to the theme accent.
    public var tint: Color?
    public var controlSize: LGControlSize?
    public var trackWidth: CGFloat?
    public var trackHeight: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        isOn: Binding<Bool>,
        size: LGButtonSize = .regular,
        tint: Color? = nil,
        controlSize: LGControlSize? = nil,
        trackWidth: CGFloat? = nil,
        trackHeight: CGFloat? = nil
    ) {
        _isOn = isOn
        self.size = size
        self.tint = tint
        self.controlSize = controlSize
        self.trackWidth = trackWidth
        self.trackHeight = trackHeight
    }

    private var effectiveSize: LGButtonSize {
        if let resolved = controlSize ?? overrides.controlSize {
            return LGButtonSize(controlSize: resolved)
        }
        return size
    }

    public var body: some View {
        let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
        let defaultHeight: CGFloat = switch effectiveSize {
        case .small: usesGlass ? 22 : 18
        case .regular: usesGlass ? 26 : 22
        case .large: usesGlass ? 30 : 26
        }
        let resolvedHeight: CGFloat = {
            guard let trackHeight, trackHeight.isFinite else { return defaultHeight }
            return max(usesGlass ? 14 : 12, trackHeight)
        }()

        return LGFocusButton(cornerRadius: resolvedHeight / 2, scalesCornerRadius: false, action: { isOn.toggle() }) { _ in
            LGSwitchTrack(
                isOn: isOn,
                size: size,
                tint: tint,
                controlSize: controlSize,
                trackWidth: trackWidth,
                trackHeight: trackHeight
            )
            .accessibilityHidden(true)
        }
        .accessibilityValue(
            isOn
                ? LGStrings.text("lg.common.on", defaultValue: "已开启")
                : LGStrings.text("lg.common.off", defaultValue: "已关闭")
        )
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Visual-only toggle track for rows that already own a single button/focus target.
public struct LGSwitchTrack: View {
    public let isOn: Bool
    public var size: LGButtonSize
    public var tint: Color?
    public var controlSize: LGControlSize?
    public var trackWidth: CGFloat?
    public var trackHeight: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        isOn: Bool,
        size: LGButtonSize = .regular,
        tint: Color? = nil,
        controlSize: LGControlSize? = nil,
        trackWidth: CGFloat? = nil,
        trackHeight: CGFloat? = nil
    ) {
        self.isOn = isOn
        self.size = size
        self.tint = tint
        self.controlSize = controlSize
        self.trackWidth = trackWidth
        self.trackHeight = trackHeight
    }

    private var effectiveSize: LGButtonSize {
        if let resolved = controlSize ?? overrides.controlSize {
            return LGButtonSize(controlSize: resolved)
        }
        return size
    }

    private var onColor: Color { overrides.resolvedTint(explicit: tint, fallback: theme.accent) }
    private var onColorSecondary: Color { overrides.resolvedTint(explicit: tint, fallback: theme.accentSecondary) }

    private var usesGlassChrome: Bool {
        theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
    }

    private var isDark: Bool { scheme == .dark }

    private var glassTrackWidth: CGFloat {
        let fallback: CGFloat = switch effectiveSize {
        case .small: 42
        case .regular: 48
        case .large: 56
        }
        guard let trackWidth, trackWidth.isFinite else { return fallback }
        return max(24, trackWidth)
    }

    private var glassTrackHeight: CGFloat {
        let fallback: CGFloat = switch effectiveSize {
        case .small: 22
        case .regular: 26
        case .large: 30
        }
        guard let trackHeight, trackHeight.isFinite else { return fallback }
        return max(14, trackHeight)
    }

    private var classicTrackWidth: CGFloat {
        let fallback: CGFloat = switch effectiveSize {
        case .small: 32
        case .regular: 38
        case .large: 44
        }
        guard let trackWidth, trackWidth.isFinite else { return fallback }
        return max(20, trackWidth)
    }

    private var classicTrackHeight: CGFloat {
        let fallback: CGFloat = switch effectiveSize {
        case .small: 18
        case .regular: 22
        case .large: 26
        }
        guard let trackHeight, trackHeight.isFinite else { return fallback }
        return max(12, trackHeight)
    }

    private var glassKnobHeight: CGFloat {
        if trackHeight != nil {
            return max(8, glassTrackHeight - 4)
        }
        return switch effectiveSize {
        case .small: 18
        case .regular: 22
        case .large: 26
        }
    }

    private var glassKnobWidth: CGFloat {
        if trackWidth != nil || trackHeight != nil {
            let preferred = max(glassKnobHeight, glassTrackWidth * 0.58)
            return min(preferred, max(8, glassTrackWidth - 6))
        }
        return switch effectiveSize {
        case .small: 24
        case .regular: 28
        case .large: 32
        }
    }

    private var classicKnobSize: CGFloat {
        if trackHeight != nil || trackWidth != nil {
            return max(8, min(classicTrackHeight - 4, classicTrackWidth - 6))
        }
        return switch effectiveSize {
        case .small: 14
        case .regular: 18
        case .large: 22
        }
    }

    private var glassKnobOffset: CGFloat {
        let travel = (glassTrackWidth - glassKnobWidth) / 2 - 2
        return isOn ? travel : -travel
    }

    private var classicKnobOffset: CGFloat {
        let travel = (classicTrackWidth - classicKnobSize) / 2 - 1
        return isOn ? travel : -travel
    }

    private var switchAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return scale == 1.0 ? config.motion.animation : config.motion.animation.speed(1.0 / scale)
    }

    public var body: some View {
        Group {
            if #available(macOS 26.0, iOS 26.0, *), usesGlassChrome {
                glassTrack
                    .overlay { glassThumb }
            } else {
                classicTrack
            }
        }
        // Rebuild the backing layer when dynamic glass toggles so no stale glass surface lingers.
        .id(usesGlassChrome)
        .animation(switchAnimation, value: isOn)
        .contentShape(Capsule())
    }

    @available(macOS 26.0, iOS 26.0, *)
    private var glassTrack: some View {
        Capsule()
            .fill(
                isOn
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [
                                onColor.opacity(isDark ? 0.46 : 0.42),
                                onColorSecondary.opacity(isDark ? 0.30 : 0.28),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    : AnyShapeStyle(
                        LinearGradient(
                            colors: isDark
                                ? [Color.white.opacity(0.06), Color.white.opacity(0.11)]
                                : [Color.black.opacity(0.07), theme.selectionFill.opacity(0.28)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .frame(width: glassTrackWidth, height: glassTrackHeight)
            .overlay {
                if isOn {
                    Capsule()
                        .fill(
                            RadialGradient(
                                colors: [
                                    .white.opacity(isDark ? 0.16 : 0.34),
                                    onColorSecondary.opacity(isDark ? 0.18 : 0.14),
                                    .clear,
                                ],
                                center: UnitPoint(x: 0.32, y: 0.38),
                                startRadius: 1,
                                endRadius: glassTrackWidth * 0.58
                            )
                        )
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                Capsule()
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(isOn ? (isDark ? 0.28 : 0.48) : (isDark ? 0.18 : 0.55)), location: 0),
                                .init(color: .clear, location: 0.48),
                                .init(color: .white.opacity(isOn ? (isDark ? 0.12 : 0.26) : (isDark ? 0.08 : 0.22)), location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: isOn
                                ? [.white.opacity(isDark ? 0.42 : 0.65), onColor.opacity(isDark ? 0.40 : 0.32)]
                                : [.white.opacity(isDark ? 0.28 : 0.72), .white.opacity(isDark ? 0.08 : 0.24)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: config.borderWidth(0.7)
                    )
            }
            .shadow(
                color: isOn ? onColor.opacity((isDark ? 0.38 : 0.26) * config.shadowIntensity) : .clear,
                radius: isOn ? 5 : 0,
                y: isOn ? 1 : 0
            )
    }

    @available(macOS 26.0, iOS 26.0, *)
    private var glassThumb: some View {
        Color.clear
            .frame(width: glassKnobWidth, height: glassKnobHeight)
            .glassEffect(
                .clear
                    .tint(Color.white.opacity(isOn ? (isDark ? 0.08 : 0.10) : (isDark ? 0.12 : 0.16)))
                    .interactive(),
                in: Capsule()
            )
            .overlay {
                Capsule()
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(isDark ? 0.36 : 0.60), location: 0),
                                .init(color: .white.opacity(0.08), location: 0.42),
                                .init(color: .clear, location: 0.72),
                                .init(color: .white.opacity(isDark ? 0.18 : 0.28), location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(1.0), location: 0),
                                .init(color: .white.opacity(isDark ? 0.18 : 0.26), location: 0.48),
                                .init(color: .white.opacity(isDark ? 0.50 : 0.72), location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: config.borderWidth(0.75)
                    )
            }
            .shadow(color: .black.opacity((isDark ? 0.28 : 0.15) * config.shadowIntensity), radius: 3.5, y: 1.5)
            .offset(x: glassKnobOffset)
    }

    private var classicTrack: some View {
        Capsule()
            .fill(isOn ? onColor : theme.border)
            .frame(width: classicTrackWidth, height: classicTrackHeight)
            .overlay {
                Circle()
                    .fill(.white)
                    .frame(width: classicKnobSize, height: classicKnobSize)
                    .shadow(color: .black.opacity(0.22), radius: 1.5, y: 0.5)
                    .offset(x: classicKnobOffset)
            }
    }
}

/// Custom checkbox using the same single-owner focus rules as `LGSwitch`.
public struct LGCheckbox: View {
    @Binding public var isOn: Bool
    public var size: LGControlSize
    public var shape: LGCheckboxShape
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var controlSize: LGControlSize?

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        isOn: Binding<Bool>,
        size: LGControlSize = .regular,
        shape: LGCheckboxShape = .rounded,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        controlSize: LGControlSize? = nil
    ) {
        _isOn = isOn
        self.size = size
        self.shape = shape
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.controlSize = controlSize
    }

    public var body: some View {
        let effectiveSize = overrides.resolvedControlSize(explicit: controlSize, fallback: size)
        let focusRadius: CGFloat = shape == .circle
            ? 999
            : overrides.resolvedCornerRadius(
                explicit: cornerRadius,
                base: effectiveSize == .large ? 7 : 5,
                config: config
            )
        return LGFocusButton(cornerRadius: focusRadius, scalesCornerRadius: false, action: { isOn.toggle() }) { _ in
            LGCheckboxTrack(
                isOn: isOn,
                size: size,
                shape: shape,
                tint: tint,
                cornerRadius: cornerRadius,
                controlSize: controlSize
            )
        }
        .accessibilityValue(
            isOn
                ? LGStrings.text("lg.common.checked", defaultValue: "已勾选")
                : LGStrings.text("lg.common.unchecked", defaultValue: "未勾选")
        )
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Outline of an `LGCheckbox`.
public enum LGCheckboxShape: Sendable {
    case rounded
    case circle
}

/// Visual-only checkbox track for selectable cards/rows that already own a focus target.
public struct LGCheckboxTrack: View {
    public let isOn: Bool
    public var borderColor: Color?
    public var size: LGControlSize
    public var shape: LGCheckboxShape
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var controlSize: LGControlSize?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        isOn: Bool,
        borderColor: Color? = nil,
        size: LGControlSize = .regular,
        shape: LGCheckboxShape = .rounded,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        controlSize: LGControlSize? = nil
    ) {
        self.isOn = isOn
        self.borderColor = borderColor
        self.size = size
        self.shape = shape
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.controlSize = controlSize
    }

    private var effectiveSize: LGControlSize {
        overrides.resolvedControlSize(explicit: controlSize, fallback: size)
    }

    private var edge: CGFloat {
        switch effectiveSize {
        case .small: 16
        case .regular: 17
        case .large: 22
        }
    }

    private var checkboxAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, config.motion != .instant, scale > 0 else { return nil }
        return scale == 1.0 ? config.motion.animation : config.motion.animation.speed(1.0 / scale)
    }

    @ViewBuilder
    public var body: some View {
        let resolvedRadius = overrides.resolvedCornerRadius(
            explicit: cornerRadius,
            base: effectiveSize == .large ? 7 : 5,
            config: config
        )
        switch shape {
        case .circle:
            render(Circle())
        case .rounded:
            render(RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous))
        }
    }

    private func render<S: InsettableShape>(_ outline: S) -> some View {
        let isDark = scheme == .dark
        let primary = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let secondary = overrides.resolvedTint(explicit: tint, fallback: theme.accentSecondary)
        return outline
            .fill(
                isOn
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [primary.opacity(isDark ? 0.78 : 0.72), secondary.opacity(isDark ? 0.62 : 0.58)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    : AnyShapeStyle(isDark ? Color.white.opacity(0.07) : Color.white.opacity(0.42))
            )
            .overlay {
                outline.fill(
                    LinearGradient(
                        colors: [.white.opacity(isOn ? (isDark ? 0.22 : 0.38) : (isDark ? 0.08 : 0.30)), .clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .allowsHitTesting(false)
            }
            .overlay {
                outline.strokeBorder(
                    isOn
                        ? LinearGradient(colors: [.white.opacity(isDark ? 0.40 : 0.62), primary.opacity(0.42)], startPoint: .top, endPoint: .bottom)
                        : LinearGradient(
                            colors: [
                                borderColor ?? .white.opacity(isDark ? 0.30 : 0.78),
                                borderColor ?? (isDark ? .white.opacity(0.10) : .black.opacity(0.12)),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                    lineWidth: config.borderWidth(0.8)
                )
                .allowsHitTesting(false)
            }
            .overlay {
                Image(systemName: "checkmark")
                    .font(.system(size: edge * 0.56, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.96))
                    .shadow(color: primary.opacity(0.35), radius: 0.8, y: 0.5)
                    .scaleEffect(isOn ? 1 : 0.6)
                    .opacity(isOn ? 1 : 0)
            }
            .frame(width: edge, height: edge)
            .shadow(color: isOn ? primary.opacity((isDark ? 0.30 : 0.20) * config.shadowIntensity) : .clear, radius: 3.5, y: 1)
            .animation(checkboxAnimation, value: isOn)
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}
