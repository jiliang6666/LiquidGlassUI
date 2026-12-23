import SwiftUI

/// Non-blocking warning strip shown when a refresh fails while stale content remains visible.
public struct LGRefreshWarningBanner: View {
    public let message: String
    public var warningColor: Color?
    public var retryTitle: String
    public var messageLineLimit: Int?
    public var isRetryDisabled: Bool
    public var cardWrapped: Bool
    public let retry: () -> Void

    @Environment(\.lgThemeTokens) private var theme

    public init(
        message: String,
        warningColor: Color? = nil,
        retryTitle: String? = nil,
        messageLineLimit: Int? = 2,
        isRetryDisabled: Bool = false,
        cardWrapped: Bool = false,
        retry: @escaping () -> Void
    ) {
        self.message = message
        self.warningColor = warningColor
        self.retryTitle = retryTitle ?? LGStrings.text("lg.common.retry", defaultValue: "重试")
        self.messageLineLimit = messageLineLimit
        self.isRetryDisabled = isRetryDisabled
        self.cardWrapped = cardWrapped
        self.retry = retry
    }

    public var body: some View {
        let color = warningColor ?? theme.warning
        let content = HStack(alignment: .center, spacing: LG.Space.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(message)
                .font(LG.Font.caption)
                .foregroundStyle(.secondary)
                .lineLimit(messageLineLimit)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: LG.Space.sm)
            LGPillButton(retryTitle, tone: .warning, action: retry)
                .disabled(isRetryDisabled)
        }
        .padding(.horizontal, cardWrapped ? LG.Space.md : LG.Space.xl)
        .padding(.vertical, LG.Space.sm)
        .frame(maxWidth: .infinity, alignment: .leading)

        if cardWrapped {
            content.lgCard(radius: LG.Radius.md, tint: color)
        } else {
            content
        }
    }
}
