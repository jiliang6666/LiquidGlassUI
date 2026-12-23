import SwiftUI

/// Fixed-width back button slot keeping sibling search fields aligned horizontally across views.
public struct LGBackSlot: View {
    public var accessibilityLabel: String
    public var action: (() -> Void)?
    @Environment(\.lgThemeTokens) private var theme

    public init(accessibilityLabel: String? = nil, action: (() -> Void)? = nil) {
        self.accessibilityLabel = accessibilityLabel ?? LGStrings.text("lg.common.back", defaultValue: "返回")
        self.action = action
    }

    public var body: some View {
        Group {
            if let action {
                LGFocusButton(
                    cornerRadius: LG.Radius.sm,
                    accessibilityText: accessibilityLabel,
                    chrome: LGFocusChrome(cornerRadius: LG.Radius.sm, minWidth: LG.Layout.backSlotWidth, minHeight: 30),
                    action: action
                ) { _ in
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: LG.Layout.backSlotWidth, height: 30)
                        .contentShape(Rectangle())
                }
                .foregroundStyle(theme.accent)
                .lgTooltip(accessibilityLabel)
                .accessibilityIdentifier("lg.backSlot")
            } else {
                Color.clear.accessibilityHidden(true)
            }
        }
        .frame(width: LG.Layout.backSlotWidth, height: 30)
    }
}
