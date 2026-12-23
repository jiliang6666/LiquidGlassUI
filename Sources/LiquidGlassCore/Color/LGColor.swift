import Foundation

/// A validated sRGB color value independent from SwiftUI, AppKit, and UIKit.
public struct LGColor: Codable, Equatable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = Self.clamp(red)
        self.green = Self.clamp(green)
        self.blue = Self.clamp(blue)
        self.alpha = Self.clamp(alpha)
    }

    public init?(hex: String) {
        let trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
        guard digits.allSatisfy(\.isHexDigit) else { return nil }
        switch digits.count {
        case 3:
            guard let v = UInt32(digits, radix: 16) else { return nil }
            let r = (v >> 8) & 0xF
            let g = (v >> 4) & 0xF
            let b = v & 0xF
            self.init(
                red: Double((r << 4) | r) / 255,
                green: Double((g << 4) | g) / 255,
                blue: Double((b << 4) | b) / 255
            )
        case 4:
            guard let v = UInt32(digits, radix: 16) else { return nil }
            let r = (v >> 12) & 0xF
            let g = (v >> 8) & 0xF
            let b = (v >> 4) & 0xF
            let a = v & 0xF
            self.init(
                red: Double((r << 4) | r) / 255,
                green: Double((g << 4) | g) / 255,
                blue: Double((b << 4) | b) / 255,
                alpha: Double((a << 4) | a) / 255
            )
        case 6:
            guard let integer = UInt32(digits, radix: 16) else { return nil }
            self.init(
                red: Double((integer >> 16) & 0xff) / 255,
                green: Double((integer >> 8) & 0xff) / 255,
                blue: Double(integer & 0xff) / 255
            )
        case 8:
            guard let integer = UInt64(digits, radix: 16) else { return nil }
            self.init(
                red: Double((integer >> 24) & 0xff) / 255,
                green: Double((integer >> 16) & 0xff) / 255,
                blue: Double((integer >> 8) & 0xff) / 255,
                alpha: Double(integer & 0xff) / 255
            )
        default:
            return nil
        }
    }

    private static let hexDigits: [UInt8] = Array("0123456789ABCDEF".utf8)

    public var hex: String {
        let r = Int((red * 255).rounded())
        let g = Int((green * 255).rounded())
        let b = Int((blue * 255).rounded())
        let digits = Self.hexDigits
        let bytes: [UInt8] = [
            0x23, // '#'
            digits[(r >> 4) & 0xF], digits[r & 0xF],
            digits[(g >> 4) & 0xF], digits[g & 0xF],
            digits[(b >> 4) & 0xF], digits[b & 0xF],
        ]
        return String(decoding: bytes, as: UTF8.self)
    }

    /// Mixes two colors in linear-light sRGB space for natural optical blending.
    public func mixed(with other: LGColor, amount: Double) -> LGColor {
        let t = Self.clamp(amount)
        func channel(_ a: Double, _ b: Double) -> Double {
            Self.encodeSRGB(Self.decodeSRGB(a) * (1 - t) + Self.decodeSRGB(b) * t)
        }
        return LGColor(
            red: channel(red, other.red),
            green: channel(green, other.green),
            blue: channel(blue, other.blue),
            alpha: alpha + (other.alpha - alpha) * t
        )
    }

    /// WCAG 2.x relative luminance in sRGB.
    public var relativeLuminance: Double {
        0.2126 * Self.decodeSRGB(red)
            + 0.7152 * Self.decodeSRGB(green)
            + 0.0722 * Self.decodeSRGB(blue)
    }

    /// WCAG contrast ratio between 1.0 and 21.0.
    public func contrastRatio(with other: LGColor) -> Double {
        let lighter = max(relativeLuminance, other.relativeLuminance)
        let darker = min(relativeLuminance, other.relativeLuminance)
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// Lifts a color in linear sRGB preserving hue/chroma before blending toward white so dark-mode
    /// accents and status tones remain vivid instead of turning chalky or muddy grey.
    public func adjustedForDarkContrast(against background: LGColor, minimum: Double) -> LGColor {
        let lBg = background.relativeLuminance
        let lSelf = relativeLuminance
        let currentRatio = (max(lSelf, lBg) + 0.05) / (min(lSelf, lBg) + 0.05)
        guard currentRatio < minimum else { return self }

        let rLin = Self.decodeSRGB(red)
        let gLin = Self.decodeSRGB(green)
        let bLin = Self.decodeSRGB(blue)
        let peakChannel = max(rLin, max(gLin, bLin))
        let white = LGColor(red: 1, green: 1, blue: 1)
        guard peakChannel > 1e-6 else {
            return adjustedForContrast(against: background, minimum: minimum, target: white)
        }

        let neededLuminance = min(1.0, minimum * (lBg + 0.05) - 0.05)
        let peakColor = LGColor(
            red: Self.encodeSRGB(rLin / peakChannel),
            green: Self.encodeSRGB(gLin / peakChannel),
            blue: Self.encodeSRGB(bLin / peakChannel),
            alpha: alpha
        )
        let lPeak = peakColor.relativeLuminance
        if lPeak >= neededLuminance {
            let scale = neededLuminance / max(lSelf, 1e-9)
            return LGColor(
                red: Self.encodeSRGB(rLin * scale),
                green: Self.encodeSRGB(gLin * scale),
                blue: Self.encodeSRGB(bLin * scale),
                alpha: alpha
            )
        }
        return peakColor.adjustedForContrast(against: background, minimum: minimum, target: white)
    }

    /// Adjusts the color toward black or white until it meets the minimum contrast against `background`.
    public func adjustedForContrast(against background: LGColor, minimum: Double) -> LGColor {
        let target = background.relativeLuminance > 0.45
            ? LGColor(red: 0, green: 0, blue: 0)
            : LGColor(red: 1, green: 1, blue: 1)
        return adjustedForContrast(against: background, minimum: minimum, target: target)
    }

    /// Adjusts the color toward `target` until it meets `minimum` contrast against `background`.
    ///
    /// Focus indicators use this overload so dark-mode focus stays saturated instead of washing to white.
    ///
    /// Because `mixed(with:amount:)` interpolates in linear-light sRGB and WCAG relative luminance is
    /// a linear function of linear-light channels, `L(mix(self, target, t)) = (1 - t) * L_self + t * L_target`.
    /// We solve directly for the minimal `t ∈ [0, 1]` in closed form (O(1)) instead of iterating `pow()`.
    public func adjustedForContrast(
        against background: LGColor,
        minimum: Double,
        target: LGColor
    ) -> LGColor {
        let lBg = background.relativeLuminance
        let lSelf = relativeLuminance
        let currentRatio = (max(lSelf, lBg) + 0.05) / (min(lSelf, lBg) + 0.05)
        guard currentRatio < minimum else { return self }

        let lTarget = target.relativeLuminance
        let deltaL = lTarget - lSelf
        guard abs(deltaL) > 1e-12 else { return target }

        let targetRatio = (max(lTarget, lBg) + 0.05) / (min(lTarget, lBg) + 0.05)
        guard targetRatio >= minimum else { return target }

        let neededLuminance: Double
        if lTarget > lBg {
            neededLuminance = minimum * (lBg + 0.05) - 0.05
        } else {
            neededLuminance = (lBg + 0.05) / minimum - 0.05
        }

        // Add tiny epsilon so floating-point rounding never lands strictly below `minimum`.
        let rawT = (neededLuminance - lSelf) / deltaL
        let t = Self.clamp(rawT + 1e-9)
        return mixed(with: target, amount: t)
    }

    /// Perceptual OKLab coordinates for nearest-palette migration.
    public var oklab: (l: Double, a: Double, b: Double) {
        let r = Self.decodeSRGB(red)
        let g = Self.decodeSRGB(green)
        let b = Self.decodeSRGB(blue)
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        return (
            0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        )
    }

    /// Squared perceptual distance in OKLab space.
    public func perceptualDistanceSquared(to other: LGColor) -> Double {
        let lhs = oklab
        let rhs = other.oklab
        let dl = lhs.l - rhs.l
        let da = lhs.a - rhs.a
        let db = lhs.b - rhs.b
        return dl * dl + da * da + db * db
    }

    private static func decodeSRGB(_ value: Double) -> Double {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }

    private static func encodeSRGB(_ value: Double) -> Double {
        let clamped = clamp(value)
        return clamped <= 0.0031308 ? clamped * 12.92 : 1.055 * pow(clamped, 1 / 2.4) - 0.055
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value.isFinite ? value : 0, 0), 1)
    }
}
