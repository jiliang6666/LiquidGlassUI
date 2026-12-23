import LiquidGlassCore
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Media poster content skeleton with configurable aspect ratio (default 2:3) and zero built-in focus targets.
public struct LGPosterCardContent<Artwork: View, PosterOverlay: View, MetadataTrailing: View>: View {
    public enum Style: Sendable {
        case standard
        case compact

        var titleSize: CGFloat {
            switch self {
            case .standard: 13
            case .compact: 12
            }
        }

        var metadataSize: CGFloat {
            switch self {
            case .standard: 11
            case .compact: 10
            }
        }

        var metadataWeight: Font.Weight {
            switch self {
            case .standard: .regular
            case .compact: .medium
            }
        }

        var titleRowSpacing: CGFloat {
            switch self {
            case .standard: 6
            case .compact: 3
            }
        }
    }

    @Environment(\.lgThemeTokens) private var theme
    public let title: String
    public let subtitle: String
    public var aspectRatio: CGFloat
    public var cornerRadius: CGFloat
    public var style: Style
    public var posterWidth: CGFloat?
    public var textHeight: CGFloat
    public var posterBorderColor: Color?
    public var posterBorderWidth: CGFloat
    public let artwork: Artwork
    public let posterOverlay: PosterOverlay
    public let metadataTrailing: MetadataTrailing

    public init(
        title: String,
        subtitle: String,
        aspectRatio: CGFloat = 2.0 / 3.0,
        cornerRadius: CGFloat = 14,
        style: Style = .standard,
        posterWidth: CGFloat? = nil,
        textHeight: CGFloat = 66,
        posterBorderColor: Color? = nil,
        posterBorderWidth: CGFloat = 0.75,
        @ViewBuilder artwork: () -> Artwork,
        @ViewBuilder posterOverlay: () -> PosterOverlay,
        @ViewBuilder metadataTrailing: () -> MetadataTrailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.aspectRatio = aspectRatio
        self.cornerRadius = cornerRadius
        self.style = style
        self.posterWidth = posterWidth
        self.textHeight = textHeight
        self.posterBorderColor = posterBorderColor
        self.posterBorderWidth = posterBorderWidth
        self.artwork = artwork()
        self.posterOverlay = posterOverlay()
        self.metadataTrailing = metadataTrailing()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: 7) {
            Color.clear
                .aspectRatio(aspectRatio, contentMode: .fit)
                .overlay { artwork }
                .frame(width: posterWidth, height: posterWidth.map { $0 / aspectRatio })
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(posterBorderColor ?? theme.border, lineWidth: posterBorderWidth)
                        .allowsHitTesting(false)
                }
                .overlay { posterOverlay }

            VStack(alignment: .leading, spacing: style.titleRowSpacing) {
                Text(title)
                    .font(.system(size: style.titleSize, weight: .semibold))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(.primary)
                    .textSelection(.disabled)
                HStack(spacing: LG.Space.xs) {
                    Text(subtitle)
                    Spacer(minLength: 4)
                    metadataTrailing
                }
                .font(.system(size: style.metadataSize, weight: style.metadataWeight))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .textSelection(.disabled)
            }
            .frame(
                width: posterWidth,
                height: posterWidth == nil ? nil : textHeight,
                alignment: .topLeading
            )
        }
    }
}

public extension LGPosterCardContent where PosterOverlay == EmptyView, MetadataTrailing == EmptyView {
    init(
        title: String,
        subtitle: String,
        aspectRatio: CGFloat = 2.0 / 3.0,
        cornerRadius: CGFloat = 14,
        style: Style = .standard,
        posterWidth: CGFloat? = nil,
        textHeight: CGFloat = 66,
        posterBorderColor: Color? = nil,
        posterBorderWidth: CGFloat = 0.75,
        @ViewBuilder artwork: () -> Artwork
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            aspectRatio: aspectRatio,
            cornerRadius: cornerRadius,
            style: style,
            posterWidth: posterWidth,
            textHeight: textHeight,
            posterBorderColor: posterBorderColor,
            posterBorderWidth: posterBorderWidth,
            artwork: artwork,
            posterOverlay: { EmptyView() },
            metadataTrailing: { EmptyView() }
        )
    }
}

/// Horizontal entity identity row (artwork + name + up to three detail lines), with no focus target.
public struct LGEntityRowContent<Artwork: View>: View {
    public enum Layout: Sendable {
        case standard
        case expanded

        var artworkSize: CGSize {
            switch self {
            case .standard: CGSize(width: 52, height: 72)
            case .expanded: CGSize(width: 52, height: 78)
            }
        }

        var cornerRadius: CGFloat {
            switch self {
            case .standard: 8
            case .expanded: 10
            }
        }

        var horizontalSpacing: CGFloat {
            switch self {
            case .standard: 10
            case .expanded: 12
            }
        }

        var textSpacing: CGFloat {
            switch self {
            case .standard: 4
            case .expanded: 6
            }
        }

        var nameLineLimit: Int {
            switch self {
            case .standard: 1
            case .expanded: 2
            }
        }
    }

    public let title: String
    public let primaryDetail: String
    public var secondaryDetail: String?
    public var tertiaryDetail: String?
    public var layout: Layout
    public var reservedTrailingSpace: CGFloat
    @ViewBuilder public var artwork: () -> Artwork

    public init(
        title: String,
        primaryDetail: String,
        secondaryDetail: String? = nil,
        tertiaryDetail: String? = nil,
        layout: Layout = .standard,
        reservedTrailingSpace: CGFloat = 0,
        @ViewBuilder artwork: @escaping () -> Artwork
    ) {
        self.title = title
        self.primaryDetail = primaryDetail
        self.secondaryDetail = secondaryDetail
        self.tertiaryDetail = tertiaryDetail
        self.layout = layout
        self.reservedTrailingSpace = reservedTrailingSpace
        self.artwork = artwork
    }

    public var body: some View {
        HStack(spacing: layout.horizontalSpacing) {
            artwork()
                .frame(width: layout.artworkSize.width, height: layout.artworkSize.height)
                .clipShape(RoundedRectangle(cornerRadius: layout.cornerRadius, style: .continuous))
            VStack(alignment: .leading, spacing: layout.textSpacing) {
                Text(title)
                    .font(LG.Font.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(layout.nameLineLimit)
                Text(primaryDetail)
                    .font(LG.Font.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if let secondaryDetail, !secondaryDetail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(secondaryDetail)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if let tertiaryDetail, !tertiaryDetail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(tertiaryDetail)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, reservedTrailingSpace)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Frosted card label wrapping `LGEntityRowContent`.
public struct LGEntityRowCard<Artwork: View>: View {
    public let title: String
    public let primaryDetail: String
    public var secondaryDetail: String?
    public var tertiaryDetail: String?
    public var rowHeight: CGFloat
    public var reservedTrailingSpace: CGFloat
    @ViewBuilder public var artwork: () -> Artwork

    public init(
        title: String,
        primaryDetail: String,
        secondaryDetail: String? = nil,
        tertiaryDetail: String? = nil,
        rowHeight: CGFloat = 88,
        reservedTrailingSpace: CGFloat = 0,
        @ViewBuilder artwork: @escaping () -> Artwork
    ) {
        self.title = title
        self.primaryDetail = primaryDetail
        self.secondaryDetail = secondaryDetail
        self.tertiaryDetail = tertiaryDetail
        self.rowHeight = rowHeight
        self.reservedTrailingSpace = reservedTrailingSpace
        self.artwork = artwork
    }

    public var body: some View {
        LGEntityRowContent(
            title: title,
            primaryDetail: primaryDetail,
            secondaryDetail: secondaryDetail,
            tertiaryDetail: tertiaryDetail,
            reservedTrailingSpace: reservedTrailingSpace,
            artwork: artwork
        )
        .padding(.horizontal, 8)
        .textSelection(.disabled)
        .frame(maxWidth: .infinity, minHeight: rowHeight, maxHeight: rowHeight)
        .lgPanelGlass(radius: LG.Radius.md)
        .contentShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
    }
}

/// Generic rounded icon badge accepting raw image data with SF Symbol fallback.
public struct LGIconBadge: View {
    public let imageData: Data?
    public let fallbackSymbol: String
    public var size: CGFloat

    @Environment(\.lgThemeTokens) private var theme

    public init(imageData: Data?, fallbackSymbol: String, size: CGFloat = 30) {
        self.imageData = imageData
        self.fallbackSymbol = fallbackSymbol
        self.size = size
    }

    public var body: some View {
        Group {
            if let image = decodedImage {
                image
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: fallbackSymbol)
                    .font(.system(size: size * 0.5, weight: .medium))
                    .foregroundStyle(theme.icon)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(theme.icon.opacity(0.08))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .strokeBorder(theme.border.opacity(0.55), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
    }

    private var decodedImage: Image? {
        guard let imageData else { return nil }
        #if canImport(AppKit)
        return NSImage(data: imageData).map(Image.init(nsImage:))
        #elseif canImport(UIKit)
        return UIImage(data: imageData).map(Image.init(uiImage:))
        #else
        return nil
        #endif
    }
}
