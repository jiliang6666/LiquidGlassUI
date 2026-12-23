import LiquidGlassCore
import LiquidGlassUI
import SwiftUI

/// Compact toggle row supporting aligned settings layout and compact card layout.
public struct LGSettingsToggleRow: View {
    public enum Layout: Sendable {
        case settings
        case compact
    }

    public let title: String
    public var detail: String?
    public var layout: Layout
    public var size: LGButtonSize
    @Binding public var isOn: Bool

    public init(
        title: String,
        detail: String? = nil,
        layout: Layout = .settings,
        size: LGButtonSize = .small,
        isOn: Binding<Bool>
    ) {
        self.title = title
        self.detail = detail
        self.layout = layout
        self.size = size
        _isOn = isOn
    }

    public var body: some View {
        switch layout {
        case .settings:
            LGSettingsFormRow(verticalPadding: 3) {
                label
            } control: {
                switchControl
            }
        case .compact:
            HStack(alignment: .center, spacing: 10) {
                label
                Spacer(minLength: 0)
                switchControl
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 9)
            .padding(.horizontal, LG.Space.md)
        }
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(LG.Font.body.weight(.medium))
            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(LG.Font.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var switchControl: some View {
        LGSwitch(isOn: $isOn, size: size)
            .accessibilityLabel(title)
            .accessibilityHint(detail ?? "")
            .accessibilityValue(
                isOn
                    ? LGStrings.text("lg.common.on", defaultValue: "已开启")
                    : LGStrings.text("lg.common.off", defaultValue: "已关闭")
            )
    }
}

/// Compact semantic status feedback line for settings panels.
public struct LGSettingsStatusLine: View {
    public let message: String
    public var tone: LGStatusTone
    @Environment(\.lgThemeTokens) private var theme

    public init(message: String, tone: LGStatusTone = .info) {
        self.message = message
        self.tone = tone
    }

    public var body: some View {
        Label(message, systemImage: tone.lgSymbolName)
            .font(LG.Font.callout)
            .foregroundStyle(theme.statusColor(for: tone))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }
}

/// Vertical navigation item for settings windows.
public struct LGSettingsNavigationItem: View {
    public let title: String
    public let systemImage: String
    public let selected: Bool
    public let action: () -> Void

    @Environment(\.lgThemeTokens) private var theme

    public init(
        title: String,
        systemImage: String,
        selected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        LGFocusButton(
            cornerRadius: LG.Radius.md,
            accessibilityText: title,
            interaction: .feature,
            selected: selected,
            liftsOnHover: false,
            action: action
        ) { _ in
            HStack(spacing: 11) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? theme.accent : theme.icon)
                    .frame(width: 21)
                Text(title)
                    .font(LG.Font.body.weight(selected ? .semibold : .medium))
                    .foregroundStyle(selected ? Color.primary : .secondary)
                Spacer(minLength: 0)
                if selected {
                    Circle().fill(theme.accent).frame(width: 5, height: 5)
                }
            }
            .padding(.horizontal, LG.Space.md)
            .frame(height: 39)
            .contentShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Unified input surface for settings text fields preserving native keyboard behavior and custom focus ring.
public struct LGSettingsInputSurface: ViewModifier {
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focused: Bool
    @State private var hovering = false

    public init() {}

    public func body(content: Content) -> some View {
        let effectiveRadius = config.scaledRadius(LG.Radius.sm)
        content
            .textFieldStyle(.plain)
            .focused($focused)
            .focusEffectDisabled()
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                Color.primary.opacity(isEnabled ? 0.035 : 0.018),
                in: RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                    .strokeBorder(
                        theme.border.opacity(hovering && isEnabled ? 1 : 0.6),
                        lineWidth: config.borderWidth(1)
                    )
                    .allowsHitTesting(false)
            }
            .lgInputFocusRing(
                cornerRadius: effectiveRadius,
                lineWidth: config.borderWidth(1),
                isFocused: focused && isEnabled
            )
            .onHover { hovering = $0 && isEnabled }
            .animation(reduceMotion ? nil : LG.Motion.inputHover, value: hovering)
    }
}

public extension View {
    func lgSettingsInputSurface() -> some View {
        modifier(LGSettingsInputSurface())
    }
}
