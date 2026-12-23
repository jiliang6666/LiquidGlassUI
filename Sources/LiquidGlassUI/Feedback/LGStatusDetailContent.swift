import SwiftUI

/// Pure presentation row combining semantic icon (plain or badge), title, detail, and optional supplement.
public struct LGStatusDetailContent: View {
    public enum IconStyle: Sendable {
        case plain
        case badge
    }

    public let systemImage: String
    public let tint: Color
    public let title: String
    public let detail: String
    public var statusAccessibilityLabel: String?
    public var iconStyle: IconStyle
    public var spacing: CGFloat
    public var textSpacing: CGFloat
    public var titleLineLimit: Int?
    public var titleTruncationMode: Text.TruncationMode
    public var detailLineLimit: Int?
    public var detailTextSelection: Bool
    public var supplement: AnyView?

    public init(
        systemImage: String,
        tint: Color,
        title: String,
        detail: String,
        statusAccessibilityLabel: String? = nil,
        iconStyle: IconStyle = .plain,
        spacing: CGFloat = LG.Space.sm,
        textSpacing: CGFloat = 3,
        titleLineLimit: Int? = nil,
        titleTruncationMode: Text.TruncationMode = .tail,
        detailLineLimit: Int? = nil,
        detailTextSelection: Bool = false,
        supplement: AnyView? = nil
    ) {
        self.systemImage = systemImage
        self.tint = tint
        self.title = title
        self.detail = detail
        self.statusAccessibilityLabel = statusAccessibilityLabel
        self.iconStyle = iconStyle
        self.spacing = spacing
        self.textSpacing = textSpacing
        self.titleLineLimit = titleLineLimit
        self.titleTruncationMode = titleTruncationMode
        self.detailLineLimit = detailLineLimit
        self.detailTextSelection = detailTextSelection
        self.supplement = supplement
    }

    public var body: some View {
        HStack(alignment: .top, spacing: spacing) {
            Group {
                switch iconStyle {
                case .plain:
                    Image(systemName: systemImage)
                        .font(.body)
                        .foregroundStyle(tint)
                case .badge:
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 22, height: 22)
                        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous))
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: textSpacing) {
                Text(title)
                    .font(LG.Font.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(titleLineLimit)
                    .truncationMode(titleTruncationMode)
                    .accessibilityLabel(statusAccessibilityLabel.map { "\($0), \(title)" } ?? title)

                Text(detail)
                    .font(LG.Font.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(detailLineLimit)
                    .modifier(LGTextSelectionModifier(enabled: detailTextSelection))

                if let supplement {
                    supplement
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct LGTextSelectionModifier: ViewModifier {
    let enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.textSelection(.enabled)
        } else {
            content
        }
    }
}
