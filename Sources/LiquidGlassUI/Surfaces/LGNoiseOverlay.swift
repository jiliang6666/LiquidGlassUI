import CoreGraphics
import Foundation
import SwiftUI

/// Subtle repeating grain tile breaking up 8-bit gradient banding. Generated once per process.
public struct LGNoiseOverlay: View {
    public var opacity: Double

    public init(opacity: Double = 0.035) {
        self.opacity = opacity
    }

    private static let tile: Image = {
        let size = 128
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        for index in 0..<(size * size) {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let v = UInt8(truncatingIfNeeded: seed >> 56)
            bytes[index * 4] = v
            bytes[index * 4 + 1] = v
            bytes[index * 4 + 2] = v
            bytes[index * 4 + 3] = 255
        }
        let provider = CGDataProvider(data: Data(bytes) as CFData)!
        let cgImage = CGImage(
            width: size,
            height: size,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: size * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!
        return Image(decorative: cgImage, scale: 1)
    }()

    public var body: some View {
        Rectangle()
            .fill(ImagePaint(image: Self.tile, scale: 1))
            .blendMode(.overlay)
            .opacity(opacity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
