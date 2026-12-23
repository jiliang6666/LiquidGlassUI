#if os(iOS)
import LiquidGlassCore
import SwiftUI
import UIKit

/// iOS pigment wash backed by cached 192x192 12-stop Gaussian radial gradient textures and GPU `CALayer` drift,
/// matching macOS optics while avoiding synchronous `CoreImage` blur pipelines and per-frame redraws.
struct LGPigmentCanvasIOS: UIViewRepresentable {
    let base: Color
    let colors: [Color]
    let alphas: [Double]
    let showsPigment: Bool
    let animates: Bool
    var glowOpacity: Double = 1

    func makeUIView(context: Context) -> LGPigmentCanvasUIView { LGPigmentCanvasUIView() }

    func updateUIView(_ view: LGPigmentCanvasUIView, context: Context) {
        view.update(
            base: UIColor(base),
            colors: colors.map(UIColor.init),
            alphas: alphas,
            showsPigment: showsPigment,
            animates: animates,
            glowOpacity: glowOpacity
        )
    }

    static func dismantleUIView(_ view: LGPigmentCanvasUIView, coordinator: ()) {
        view.prepareForRemoval()
    }
}

final class LGPigmentCanvasUIView: UIView {
    private static let paddedTextureSize = 192
    private static let paddedDiameterScale: CGFloat = 1.65
    private static let driftDuration: CFTimeInterval = LGDesignMetrics.Motion.driftCycle
    private static let gaussianLocations: [CGFloat] = [
        0.00, 0.12, 0.24, 0.36, 0.48, 0.60, 0.70, 0.79, 0.87, 0.93, 0.97, 1.00,
    ]
    private static let gaussianWeights: [CGFloat] = [
        1.000, 0.955, 0.840, 0.680, 0.505, 0.340, 0.205, 0.108, 0.046, 0.014, 0.003, 0.000,
    ]
    private static let textureCache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.totalCostLimit = 24 * 1024 * 1024
        cache.countLimit = 96
        return cache
    }()

    private let washes = (0..<3).map { _ in CALayer() }
    private var lastBaseKey: String?
    private var paletteKeys: [String] = []
    private var lastAlphas: [Double] = []
    private var lastShowsPigment: Bool?
    private var lastGlowOpacity: Double?
    private var wantsMotion = false
    private var motionRunning = false
    private var laidOutSize = CGSize.zero
    private let diameters: [CGFloat] = [0.96, 0.76, 0.84]
    private let centers: [CGPoint] = [.init(x: 0.10, y: 0.08), .init(x: 0.90, y: 0.40), .init(x: 0.26, y: 0.94)]
    private let drifts: [CGPoint] = [.init(x: 0.28, y: 0.20), .init(x: -0.26, y: 0.18), .init(x: 0.24, y: -0.24)]

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        layer.masksToBounds = true
        for wash in washes {
            wash.contentsGravity = .resize
            wash.minificationFilter = .linear
            wash.magnificationFilter = .linear
            layer.addSublayer(wash)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(
        base: UIColor,
        colors: [UIColor],
        alphas: [Double],
        showsPigment: Bool,
        animates: Bool,
        glowOpacity: Double = 1
    ) {
        let nextBaseKey = Self.colorCacheKey(base)
        let nextKeys = colors.map(Self.colorCacheKey)
        let nextWantsMotion = animates && showsPigment

        if lastBaseKey == nextBaseKey,
           paletteKeys == nextKeys,
           lastAlphas == alphas,
           lastShowsPigment == showsPigment,
           lastGlowOpacity == glowOpacity,
           wantsMotion == nextWantsMotion {
            return
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if lastBaseKey != nextBaseKey {
            lastBaseKey = nextBaseKey
            layer.backgroundColor = base.cgColor
        }
        if paletteKeys != nextKeys {
            paletteKeys = nextKeys
            for index in washes.indices where index < colors.count {
                washes[index].contents = Self.texture(color: colors[index], key: nextKeys[index])
            }
        }
        if lastAlphas != alphas || lastShowsPigment != showsPigment || lastGlowOpacity != glowOpacity {
            lastAlphas = alphas
            lastShowsPigment = showsPigment
            lastGlowOpacity = glowOpacity
            for (index, wash) in washes.enumerated() {
                wash.isHidden = !showsPigment
                let alpha = index < alphas.count ? alphas[index] : 1
                wash.opacity = Float(min(max(alpha * glowOpacity, 0), 1))
            }
        }
        CATransaction.commit()
        wantsMotion = nextWantsMotion
        updateMotion()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutSize else { return }
        laidOutSize = bounds.size
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let span = max(bounds.width, bounds.height)
        for index in washes.indices {
            let diameter = span * diameters[index] * Self.paddedDiameterScale
            washes[index].bounds = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            washes[index].position = CGPoint(x: bounds.width * centers[index].x, y: bounds.height * centers[index].y)
        }
        CATransaction.commit()
        updateMotion(force: true)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateMotion(force: true)
    }

    func prepareForRemoval() {
        wantsMotion = false
        updateMotion(force: true)
    }

    private func updateMotion(force: Bool = false) {
        let shouldRun = wantsMotion && window != nil && bounds.width > 0 && bounds.height > 0
        guard force || shouldRun != motionRunning else { return }
        motionRunning = shouldRun
        for index in washes.indices {
            washes[index].removeAnimation(forKey: "lg.pigment.drift")
            guard shouldRun else { continue }
            let animation = CABasicAnimation(keyPath: "transform")
            animation.fromValue = CATransform3DIdentity
            let shifted = CATransform3DMakeTranslation(bounds.width * drifts[index].x, bounds.height * drifts[index].y, 0)
            animation.toValue = CATransform3DScale(shifted, 1.035, 1.035, 1)
            animation.duration = Self.driftDuration
            animation.autoreverses = true
            animation.repeatCount = .infinity
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animation.isRemovedOnCompletion = false
            animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
            washes[index].add(animation, forKey: "lg.pigment.drift")
        }
    }

    private static func srgbComponents(for color: UIColor) -> (CGFloat, CGFloat, CGFloat)? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.cgColor.converted(to: space, intent: .defaultIntent, options: nil),
              let components = converted.components
        else { return nil }
        if components.count >= 3 {
            return (components[0], components[1], components[2])
        }
        if components.count >= 1 {
            return (components[0], components[0], components[0])
        }
        return nil
    }

    private static func colorCacheKey(_ color: UIColor) -> String {
        guard let (r, g, b) = srgbComponents(for: color) else { return "0|0|0" }
        return "\(r.bitPattern)|\(g.bitPattern)|\(b.bitPattern)"
    }

    private static func texture(color: UIColor, key: String) -> CGImage? {
        if let cached = textureCache.object(forKey: key as NSString) { return cached }
        let size = paddedTextureSize
        guard let (r, g, b) = srgbComponents(for: color),
              let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        let gradientColors = gaussianWeights.compactMap { weight in
            CGColor(colorSpace: space, components: [r, g, b, weight])
        } as CFArray
        guard
            let context = CGContext(
                data: nil,
                width: size,
                height: size,
                bitsPerComponent: 8,
                bytesPerRow: size * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ),
            let gradient = CGGradient(
                colorsSpace: space,
                colors: gradientColors,
                locations: gaussianLocations
            )
        else { return nil }
        let center = CGPoint(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
        context.clear(CGRect(x: 0, y: 0, width: size, height: size))
        context.drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: CGFloat(size) * 0.5,
            options: []
        )
        guard let result = context.makeImage() else { return nil }
        textureCache.setObject(result, forKey: key as NSString, cost: result.bytesPerRow * result.height)
        return result
    }
}
#endif
