import LiquidGlassCore
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

public extension LGColor {
    /// SwiftUI sRGB color representation matching `LGColor` contrast calculations.
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    /// Converts a SwiftUI `Color` to sRGB `LGColor` (consistently using `.sRGB`, never `.deviceRGB`).
    init?(color: Color) {
        #if canImport(AppKit)
        guard let nsColor = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        self.init(
            red: Double(nsColor.redComponent),
            green: Double(nsColor.greenComponent),
            blue: Double(nsColor.blueComponent),
            alpha: Double(nsColor.alphaComponent)
        )
        #elseif canImport(UIKit)
        let uiColor = UIColor(color)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
                  let converted = uiColor.cgColor.converted(to: srgb, intent: .defaultIntent, options: nil),
                  let components = converted.components
            else { return nil }
            if components.count >= 4 {
                self.init(red: Double(components[0]), green: Double(components[1]),
                          blue: Double(components[2]), alpha: Double(components[3]))
                return
            }
            if components.count >= 2 {
                self.init(red: Double(components[0]), green: Double(components[0]),
                          blue: Double(components[0]), alpha: Double(components[1]))
                return
            }
            return nil
        }
        self.init(red: Double(r), green: Double(g), blue: Double(b), alpha: Double(a))
        #else
        return nil
        #endif
    }
}
