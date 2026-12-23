import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

#if canImport(AppKit)
@MainActor
private enum LGAvatarImageCache {
    static let shared: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 128
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    static func key(for data: Data) -> NSString {
        var hash: UInt64 = 14_695_981_039_346_656_037
        let count = data.count
        data.withUnsafeBytes { raw in
            let strideStep = max(1, count / 128)
            var idx = 0
            while idx < count {
                hash ^= UInt64(raw[idx])
                hash &*= 1_099_511_628_211
                idx += strideStep
            }
            if count > 0 {
                hash ^= UInt64(raw[count - 1])
                hash &*= 1_099_511_628_211
            }
        }
        return "\(count)-\(String(hash, radix: 16))" as NSString
    }

    static func image(for data: Data) -> Image? {
        let k = key(for: data)
        if let cached = shared.object(forKey: k) {
            return Image(nsImage: cached)
        }
        guard let decoded = NSImage(data: data) else { return nil }
        shared.setObject(decoded, forKey: k, cost: data.count)
        return Image(nsImage: decoded)
    }
}
#elseif canImport(UIKit)
@MainActor
private enum LGAvatarImageCache {
    static let shared: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 128
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    static func key(for data: Data) -> NSString {
        var hash: UInt64 = 14_695_981_039_346_656_037
        let count = data.count
        data.withUnsafeBytes { raw in
            let strideStep = max(1, count / 128)
            var idx = 0
            while idx < count {
                hash ^= UInt64(raw[idx])
                hash &*= 1_099_511_628_211
                idx += strideStep
            }
            if count > 0 {
                hash ^= UInt64(raw[count - 1])
                hash &*= 1_099_511_628_211
            }
        }
        return "\(count)-\(String(hash, radix: 16))" as NSString
    }

    static func image(for data: Data) -> Image? {
        let k = key(for: data)
        if let cached = shared.object(forKey: k) {
            return Image(uiImage: cached)
        }
        guard let decoded = UIImage(data: data) else { return nil }
        shared.setObject(decoded, forKey: k, cost: data.count)
        return Image(uiImage: decoded)
    }
}
#endif

/// Circular or rounded-rectangle avatar with image/data/initials fallback and optional status dot.
public struct LGAvatar: View {
    public enum ShapeStyle: Sendable {
        case circle
        case roundedRect(CGFloat)
    }

    public let name: String
    public var imageData: Data?
    public var size: CGFloat
    public var shape: ShapeStyle
    public var statusColor: Color?
    public var tint: Color?
    public var cornerRadius: CGFloat?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        name: String,
        imageData: Data? = nil,
        size: CGFloat = 36,
        shape: ShapeStyle = .circle,
        statusColor: Color? = nil,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.name = name
        self.imageData = imageData
        self.size = size
        self.shape = shape
        self.statusColor = statusColor
        self.tint = tint
        self.cornerRadius = cornerRadius
    }

    private var initials: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "?" }
        let parts = trimmed.split(whereSeparator: \.isWhitespace)
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        }
        return String(trimmed.prefix(2)).uppercased()
    }

    private var decodedImage: Image? {
        guard let imageData, !imageData.isEmpty else { return nil }
        #if canImport(AppKit) || canImport(UIKit)
        return LGAvatarImageCache.image(for: imageData)
        #else
        return nil
        #endif
    }

    public var body: some View {
        let explicitTint = tint ?? overrides.tint
        let gradientColors = explicitTint.map { [$0.opacity(0.86), $0.opacity(0.62)] }
            ?? [theme.accent.opacity(0.75), theme.accentSecondary.opacity(0.65)]
        let resolvedRadius: CGFloat? = {
            if let cornerRadius { return max(0, cornerRadius) }
            if case .roundedRect(let radius) = shape { return max(0, radius) }
            if let overrideRadius = overrides.cornerRadius { return max(0, overrideRadius) }
            return nil
        }()
        let borderWidth = config.borderWidth(0.6)
        let content = Group {
            if let decodedImage {
                decodedImage
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Text(initials)
                        .font(.system(size: config.scaledFont(max(10, size * 0.36)), weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)

        Group {
            if let radius = resolvedRadius {
                let rect = RoundedRectangle(cornerRadius: radius, style: .continuous)
                content
                    .clipShape(rect)
                    .overlay {
                        rect.strokeBorder(theme.border.opacity(0.6), lineWidth: borderWidth)
                    }
            } else {
                content
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(theme.border.opacity(0.6), lineWidth: borderWidth)
                    }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let statusColor {
                let dotSize = max(7, size * 0.26)
                Circle()
                    .fill(statusColor)
                    .frame(width: dotSize, height: dotSize)
                    .overlay {
                        Circle().strokeBorder(theme.windowBase, lineWidth: 1.5)
                    }
                    .offset(x: 1, y: 1)
            }
        }
        .accessibilityLabel(name)
    }
}
