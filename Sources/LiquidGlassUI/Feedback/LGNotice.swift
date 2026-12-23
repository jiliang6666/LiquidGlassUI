import LiquidGlassCore
import SwiftUI

/// Compact inline notice banner for operation results, validation failures, and range hints.
public struct LGNotice: View {
    public let message: String
    public var tone: LGStatusTone
    public var actionTitle: String?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var action: (() -> Void)?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        message: String,
        tone: LGStatusTone = .info,
        actionTitle: String? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        action: (() -> Void)? = nil
    ) {
        self.message = message
        self.tone = tone
        self.actionTitle = actionTitle
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.action = action
    }

    public var body: some View {
        // Only an explicit per-notice `tint` overrides semantic status tones; ancestor `overrides.tint` must not recolor danger/warning/success notices.
        let resolvedTint = tint ?? theme.statusColor(for: tone)
        let resolvedRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let hPad = config.scaledSpace(LG.Space.md)
        let vPad = config.scaledSpace(LG.Space.sm)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: vPad, leading: hPad, bottom: vPad, trailing: hPad))
        HStack(spacing: 7) {
            Image(systemName: tone.lgSymbolName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(resolvedTint)
                .accessibilityHidden(true)
            Text(message)
                .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign))
                .foregroundStyle(resolvedTint)
                .lineLimit(2)
                .textSelection(.enabled)
            Spacer(minLength: LG.Space.sm)
            if let actionTitle, let action {
                LGFocusButton(accessibilityText: actionTitle, kind: .borderless, action: action) { _ in
                    Text(actionTitle)
                        .font(.system(size: config.scaledFont(11), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(resolvedTint)
                }
            }
        }
        .padding(contentInsets)
        .background(resolvedTint.opacity(0.08), in: RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
                .strokeBorder(resolvedTint.opacity(0.20), lineWidth: config.borderWidth(0.55))
        }
        .accessibilityElement(children: .contain)
    }
}

/// Richer multi-line callout box with title, supporting copy, tinted glass surface, and optional action.
public struct LGCallout<Trailing: View>: View {
    public let title: String
    public let message: String
    public var tone: LGStatusTone
    public var systemImage: String?
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var trailing: () -> Trailing

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme

    public init(
        title: String,
        message: String,
        tone: LGStatusTone = .info,
        systemImage: String? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.message = message
        self.tone = tone
        self.systemImage = systemImage
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.trailing = trailing
    }

    public var body: some View {
        // Only an explicit per-callout `tint` overrides semantic status tones; ancestor `overrides.tint` must not recolor danger/warning/success callouts.
        let resolvedTint = tint ?? theme.statusColor(for: tone)
        let explicitRadius = (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
        let pad = config.scaledSpace(LG.Space.md)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        let panelConfig: LGComponentConfig = {
            var next = config
            next.corners = .standard
            next.customCardRadius = explicitRadius
            return next
        }()
        let row = HStack(alignment: .top, spacing: LG.Space.md) {
            Image(systemName: systemImage ?? tone.lgSymbolName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(resolvedTint)
                .frame(width: 24, height: 24)
                .background(resolvedTint.opacity(0.14), in: RoundedRectangle(cornerRadius: config.scaledRadius(LG.Radius.xs), style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: config.scaledFont(13), weight: .semibold, design: config.fontDesign))
                    .foregroundStyle(.primary)
                Text(message)
                    .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing()
        }
        .padding(contentInsets)

        Group {
            if let explicitRadius {
                row.background {
                    if explicitRadius >= 2 {
                        Color.clear.lgPanelGlass(radius: explicitRadius, tint: resolvedTint)
                            .environment(\.lgComponentConfig, panelConfig)
                    } else {
                        let shape = RoundedRectangle(cornerRadius: explicitRadius, style: .continuous)
                        shape
                            .fill(resolvedTint.opacity(scheme == .dark ? 0.14 : 0.09))
                            .overlay {
                                shape.strokeBorder(resolvedTint.opacity(0.24), lineWidth: config.borderWidth(0.65))
                            }
                    }
                }
            } else {
                row.lgPanelGlass(radius: LG.Radius.md, tint: resolvedTint)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

public extension LGStatusTone {
    var lgSymbolName: String {
        switch self {
        case .info: "info.circle.fill"
        case .success: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .danger: "xmark.octagon.fill"
        }
    }
}
