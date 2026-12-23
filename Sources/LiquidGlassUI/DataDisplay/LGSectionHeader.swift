import SwiftUI

/// Small uppercase section header paired with an accent symbol.
public struct LGSectionHeader: View {
    public let title: String
    public var systemImage: String?
    @Environment(\.lgThemeTokens) private var theme

    public init(title: String, systemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: LG.Space.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

/// Inline section label with optional subtitle note and trailing accessory.
public struct LGSectionLabel<Trailing: View>: View {
    public let title: String
    public var systemImage: String?
    public var note: String?
    @ViewBuilder public var trailing: () -> Trailing

    @Environment(\.lgThemeTokens) private var theme

    public init(
        title: String,
        systemImage: String? = nil,
        note: String? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.systemImage = systemImage
        self.note = note
        self.trailing = trailing
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            if let note, !note.isEmpty {
                Text(note)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: LG.Space.sm)
            trailing()
        }
    }
}

/// Editorial display heading with eyebrow label, large title, and subtitle.
public struct LGSectionHeading: View {
    public let eyebrow: String
    public let title: String
    public var subtitle: String
    @Environment(\.lgThemeTokens) private var theme

    public init(eyebrow: String, title: String, subtitle: String = "") {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(eyebrow)
                .font(.system(size: 11, weight: .bold))
                .tracking(2.2)
                .foregroundStyle(theme.accent)
            Text(title)
                .font(.system(size: 28, weight: .semibold))
                .tracking(-0.7)
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(LG.Font.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Section title with optional monospaced count capsule.
public struct LGSectionTitle: View {
    public let title: String
    public var count: Int?
    @Environment(\.lgThemeTokens) private var theme

    public init(title: String, count: Int? = nil) {
        self.title = title
        self.count = count
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .tracking(-0.35)
                .accessibilityAddTraits(.isHeader)
            if let count {
                Text(count.formatted())
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(theme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(theme.selectionFill, in: Capsule())
            }
            Spacer(minLength: 0)
        }
    }
}
