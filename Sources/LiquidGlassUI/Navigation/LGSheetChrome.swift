import SwiftUI

/// Unified top bar for modal sheets sharing height, padding, close button, and subtle bottom hairline.
public struct LGSheetTopBar<Leading: View, Actions: View>: View {
    @Environment(\.lgThemeTokens) private var theme
    @ViewBuilder public var leading: () -> Leading
    @ViewBuilder public var actions: () -> Actions
    public var showsClose: Bool
    public var closeLabel: String
    public var closeIdentifier: String
    public var closeEnabled: Bool
    public var closeAction: () -> Void

    public init(
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder actions: @escaping () -> Actions,
        showsClose: Bool = true,
        closeLabel: String? = nil,
        closeIdentifier: String = "lg.sheet.close",
        closeEnabled: Bool = true,
        closeAction: @escaping () -> Void = {}
    ) {
        self.leading = leading
        self.actions = actions
        self.showsClose = showsClose
        self.closeLabel = closeLabel ?? LGStrings.text("lg.common.close", defaultValue: "关闭")
        self.closeIdentifier = closeIdentifier
        self.closeEnabled = closeEnabled
        self.closeAction = closeAction
    }

    public var body: some View {
        HStack(spacing: 14) {
            leading()
            Spacer(minLength: 0)
            actions()
            if showsClose {
                LGSheetIconButton(
                    systemImage: "xmark",
                    label: closeLabel,
                    identifier: closeIdentifier,
                    isEnabled: closeEnabled,
                    showsTip: false,
                    action: closeAction
                )
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(.horizontal, LG.Layout.sheetTopBarPadding)
        .frame(height: LG.Layout.sheetTopBarHeight)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.border.opacity(0.28)).frame(height: 0.5)
        }
    }
}

public extension LGSheetTopBar where Actions == EmptyView {
    init(
        @ViewBuilder leading: @escaping () -> Leading,
        showsClose: Bool = true,
        closeLabel: String? = nil,
        closeIdentifier: String = "lg.sheet.close",
        closeEnabled: Bool = true,
        closeAction: @escaping () -> Void = {}
    ) {
        self.init(
            leading: leading,
            actions: { EmptyView() },
            showsClose: showsClose,
            closeLabel: closeLabel,
            closeIdentifier: closeIdentifier,
            closeEnabled: closeEnabled,
            closeAction: closeAction
        )
    }
}

/// Sheet header title block with icon, title, optional subtitle, and count badge.
public struct LGSheetTitle: View {
    public let systemImage: String
    public var tint: Color?
    public let title: String
    public var subtitle: String?
    public var badge: Int?

    @Environment(\.lgThemeTokens) private var theme

    public init(
        systemImage: String,
        tint: Color? = nil,
        title: String,
        subtitle: String? = nil,
        badge: Int? = nil
    ) {
        self.systemImage = systemImage
        self.tint = tint
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
    }

    public var body: some View {
        HStack(spacing: LG.Space.sm) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint ?? theme.accent)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            if let badge {
                LGBadge(count: badge, tint: tint ?? theme.warning, style: .soft)
            }
        }
    }
}

/// Icon action button for sheet top bars with full 26×26 hit area.
public struct LGSheetIconButton: View {
    @Environment(\.lgThemeTokens) private var theme
    public let systemImage: String
    public let label: String
    public let identifier: String
    public var isEnabled: Bool
    public var showsTip: Bool
    public let action: () -> Void

    public init(
        systemImage: String,
        label: String,
        identifier: String = "lg.sheet.iconAction",
        isEnabled: Bool = true,
        showsTip: Bool = false,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.label = label
        self.identifier = identifier
        self.isEnabled = isEnabled
        self.showsTip = showsTip
        self.action = action
    }

    public var body: some View {
        let button = LGFocusButton(
            cornerRadius: LG.Radius.sm,
            isEnabled: isEnabled,
            accessibilityText: label,
            chrome: LGFocusChrome(cornerRadius: LG.Radius.sm, minWidth: 26, minHeight: 26),
            action: action
        ) { _ in
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.icon)
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .disabled(!isEnabled)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)

        if showsTip {
            button.lgTooltip(label)
        } else {
            button
        }
    }
}

private struct LGFittedSheetPresentation: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, iOS 26.0, *) {
            content.presentationSizing(.fitted)
        } else {
            content
        }
    }
}

public extension View {
    /// Applies unified sizing for modal sheets across an app.
    func lgSheetFrame(_ kind: LG.SheetKind) -> some View {
        #if os(macOS)
        frame(width: kind.size.width, height: kind.size.height)
            .modifier(LGFittedSheetPresentation())
        #else
        modifier(LGFittedSheetPresentation())
        #endif
    }
}
