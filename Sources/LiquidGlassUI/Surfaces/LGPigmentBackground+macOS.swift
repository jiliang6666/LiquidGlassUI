#if os(macOS)
import AppKit
import LiquidGlassCore
import SwiftUI

/// Reference-counts behind-window transparency across multiple views sharing one `NSWindow`.
@MainActor
public final class LGWindowGlassCoordinator {
    public static let shared = LGWindowGlassCoordinator()

    @MainActor
    private final class State {
        var count = 0
        let originalOpaque: Bool
        let originalBackgroundColor: NSColor?

        init(window: NSWindow) {
            originalOpaque = window.isOpaque
            originalBackgroundColor = window.backgroundColor
        }
    }

    private let states = NSMapTable<NSWindow, State>.weakToStrongObjects()

    public func activeRetainCount(for window: NSWindow) -> Int {
        states.object(forKey: window)?.count ?? 0
    }

    public func retain(window: NSWindow) {
        if let state = states.object(forKey: window) {
            state.count += 1
            return
        }
        let state = State(window: window)
        state.count = 1
        states.setObject(state, forKey: window)
        if window.isOpaque || window.backgroundColor != .clear {
            window.isOpaque = false
            window.backgroundColor = .clear
            window.invalidateShadow()
        }
    }

    public func release(window: NSWindow) {
        guard let state = states.object(forKey: window) else { return }
        state.count -= 1
        guard state.count <= 0 else { return }
        states.removeObject(forKey: window)
        if window.isOpaque != state.originalOpaque || window.backgroundColor != state.originalBackgroundColor {
            window.isOpaque = state.originalOpaque
            window.backgroundColor = state.originalBackgroundColor
            window.invalidateShadow()
        }
    }
}

struct LGWindowBackdropGlass: NSViewRepresentable {
    var isDark: Bool

    func makeNSView(context: Context) -> LGWindowBackdropGlassView {
        let view = LGWindowBackdropGlassView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.isEmphasized = false
        return view
    }

    func updateNSView(_ view: LGWindowBackdropGlassView, context: Context) {
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
    }

    static func dismantleNSView(_ view: LGWindowBackdropGlassView, coordinator: ()) {
        view.releaseWindowGlass()
    }
}

final class LGWindowBackdropGlassView: NSVisualEffectView {
    private weak var registeredWindow: NSWindow?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard registeredWindow !== window else { return }
        releaseWindowGlass()
        if let window {
            registeredWindow = window
            LGWindowGlassCoordinator.shared.retain(window: window)
        }
    }

    func releaseWindowGlass() {
        guard let window = registeredWindow else { return }
        registeredWindow = nil
        LGWindowGlassCoordinator.shared.release(window: window)
    }
}

struct LGPigmentCanvasMacOS: NSViewRepresentable {
    let base: Color
    let colors: [Color]
    let alphas: [Double]
    let showsPigment: Bool
    let animates: Bool
    var glowOpacity: Double = 1

    func makeNSView(context: Context) -> LGPigmentCanvasView { LGPigmentCanvasView() }

    func updateNSView(_ view: LGPigmentCanvasView, context: Context) {
        view.update(
            base: NSColor(base),
            colors: colors.map(NSColor.init),
            alphas: alphas,
            showsPigment: showsPigment,
            animates: animates,
            glowOpacity: glowOpacity
        )
    }

    static func dismantleNSView(_ view: LGPigmentCanvasView, coordinator: ()) {
        view.prepareForRemoval()
    }
}

public final class LGPigmentCanvasView: NSView {
    // Direct 12-stop Gaussian-convolved radial CGGradient at 192x192 (~147 KB per blob).
    // Produces a silky Gaussian glow with zero edge ringing while avoiding CoreImage/Metal
    // pipeline spin-up overhead (~40x faster than CIGaussianBlur with identical softness).
    private static let textureSize = 192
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
    public private(set) var textureGenerationCount = 0
    private var lastBase: NSColor?
    private var palette: [NSColor] = []
    private var lastAlphas: [Double] = []
    private var lastShowsPigment: Bool?
    private var lastGlowOpacity: Double?
    private var wantsMotion = false
    private var motionRunning = false
    private var layersFrozen = false
    private var scrolling = false
    private var scrollGeneration = UUID()
    private var lastScrollTimestamp: CFTimeInterval = 0
    private var scrollResume: DispatchWorkItem?
    private nonisolated(unsafe) var scrollMonitor: Any?
    private var laidOutSize = CGSize.zero
    private let diameters: [CGFloat] = [0.92, 0.70, 0.78]
    private let centers: [CGPoint] = [.init(x: 0.08, y: 0.08), .init(x: 0.90, y: 0.40), .init(x: 0.27, y: 0.98)]
    private let drifts: [CGPoint] = [.init(x: 0.34, y: 0.24), .init(x: -0.30, y: 0.22), .init(x: 0.26, y: -0.28)]

    public override var isFlipped: Bool { true }

    public init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        for wash in washes {
            wash.contentsGravity = .resize
            wash.minificationFilter = .linear
            wash.magnificationFilter = .linear
            layer?.addSublayer(wash)
        }
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    deinit {
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
        }
    }

    public func update(
        base: NSColor,
        colors: [NSColor],
        alphas: [Double],
        showsPigment: Bool,
        animates: Bool,
        glowOpacity: Double = 1
    ) {
        let nextWantsMotion = animates && showsPigment
        if lastBase == base,
           palette == colors,
           lastAlphas == alphas,
           lastShowsPigment == showsPigment,
           lastGlowOpacity == glowOpacity,
           wantsMotion == nextWantsMotion {
            return
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if lastBase != base {
            lastBase = base
            layer?.backgroundColor = base.cgColor
        }
        if palette != colors {
            palette = colors
            for index in washes.indices where index < colors.count {
                textureGenerationCount += 1
                washes[index].contents = Self.texture(color: colors[index], alpha: 1)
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
        syncScrollMonitor()
        updateMotion()
    }

    public override func layout() {
        super.layout()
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

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopScrollMonitoring()
        syncScrollMonitor()
        updateMotion(force: true)
    }

    private func syncScrollMonitor() {
        guard window != nil, wantsMotion else {
            stopScrollMonitoring()
            return
        }
        guard scrollMonitor == nil else { return }
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            // AppKit delivers local event monitors synchronously on the main thread.
            nonisolated(unsafe) let localEvent = event
            MainActor.assumeIsolated {
                guard let self, self.wantsMotion, let owner = self.window,
                      let target = localEvent.window,
                      target === owner || owner.attachedSheet === target
                else { return }
                self.noteScrollActivity()
            }
            return event
        }
    }

    private func noteScrollActivity() {
        lastScrollTimestamp = CACurrentMediaTime()
        if !scrolling {
            scrolling = true
            updateMotion()
        }
        scheduleScrollResumeCheck()
    }

    private func scheduleScrollResumeCheck() {
        guard scrollResume == nil else { return }
        let elapsed = CACurrentMediaTime() - lastScrollTimestamp
        let delay = max(0.05, 0.35 - elapsed)
        let generation = scrollGeneration
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.scrollResume = nil
                guard self.scrolling, generation == self.scrollGeneration else { return }
                if CACurrentMediaTime() - self.lastScrollTimestamp >= 0.34 {
                    self.resumeAfterScroll(generation)
                } else {
                    self.scheduleScrollResumeCheck()
                }
            }
        }
        scrollResume = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    @discardableResult
    public func pauseForScroll() -> UUID {
        let generation = UUID()
        scrollGeneration = generation
        lastScrollTimestamp = CACurrentMediaTime()
        if !scrolling {
            scrolling = true
            updateMotion()
        }
        scrollResume?.cancel()
        scrollResume = nil
        scheduleScrollResumeCheck()
        return generation
    }

    public func resumeAfterScroll(_ generation: UUID) {
        guard generation == scrollGeneration, window != nil else { return }
        scrollResume?.cancel()
        scrollResume = nil
        guard scrolling else { return }
        scrolling = false
        updateMotion()
    }

    private func stopScrollMonitoring() {
        if let scrollMonitor { NSEvent.removeMonitor(scrollMonitor) }
        scrollMonitor = nil
        scrollResume?.cancel()
        scrollResume = nil
        scrollGeneration = UUID()
        lastScrollTimestamp = 0
        scrolling = false
    }

    public func prepareForRemoval() {
        wantsMotion = false
        stopScrollMonitoring()
        updateMotion(force: true)
    }

    private func freezeLayersIfNeeded() {
        guard motionRunning, !layersFrozen else { return }
        layersFrozen = true
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for wash in washes {
            let pausedTime = wash.convertTime(CACurrentMediaTime(), from: nil)
            wash.speed = 0
            wash.timeOffset = pausedTime
        }
        CATransaction.commit()
    }

    private func unfreezeLayersIfNeeded() {
        guard layersFrozen else { return }
        layersFrozen = false
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for wash in washes {
            let pausedTime = wash.timeOffset
            wash.speed = 1
            wash.timeOffset = 0
            wash.beginTime = 0
            let timeSincePause = wash.convertTime(CACurrentMediaTime(), from: nil) - pausedTime
            wash.beginTime = timeSincePause
        }
        CATransaction.commit()
    }

    private func updateMotion(force: Bool = false) {
        let shouldInstall = wantsMotion && window != nil && bounds.width > 0 && bounds.height > 0
        if force || shouldInstall != motionRunning {
            motionRunning = shouldInstall
            layersFrozen = false
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for index in washes.indices {
                let wash = washes[index]
                wash.speed = 1
                wash.timeOffset = 0
                wash.beginTime = 0
                wash.removeAnimation(forKey: "lg.pigment.drift")
                guard shouldInstall else { continue }
                let animation = CABasicAnimation(keyPath: "transform")
                animation.fromValue = CATransform3DIdentity
                let shifted = CATransform3DMakeTranslation(bounds.width * drifts[index].x, bounds.height * drifts[index].y, 0)
                animation.toValue = CATransform3DScale(shifted, 1.035, 1.035, 1)
                animation.duration = Self.driftDuration
                animation.autoreverses = true
                animation.repeatCount = .infinity
                animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                animation.isRemovedOnCompletion = false
                // Ambient background drift does not need full 120Hz budget.
                animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
                wash.add(animation, forKey: "lg.pigment.drift")
            }
            CATransaction.commit()
        }
        guard motionRunning else { return }
        if scrolling {
            freezeLayersIfNeeded()
        } else {
            unfreezeLayersIfNeeded()
        }
    }

    private static func texture(color: NSColor, alpha: Double) -> CGImage? {
        let size = paddedTextureSize
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let rgb = color.usingColorSpace(.sRGB)
        else { return nil }
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        rgb.getRed(&red, green: &green, blue: &blue, alpha: nil)
        let cacheKey = "\(red.bitPattern)|\(green.bitPattern)|\(blue.bitPattern)|\(alpha.bitPattern)" as NSString
        if let cached = textureCache.object(forKey: cacheKey) { return cached }
        let gradientColors = gaussianWeights.map { weight in
            rgb.withAlphaComponent(alpha * Double(weight)).cgColor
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
        textureCache.setObject(result, forKey: cacheKey, cost: result.bytesPerRow * result.height)
        return result
    }
}
#endif
