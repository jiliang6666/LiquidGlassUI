import CoreGraphics
import LiquidGlassUI
import Testing

@Suite("Design Specification Foundations")
struct SpecTests {
    @Test("Z-axis layer tokens follow strict spatial hierarchy")
    func layerOrdering() {
        #expect(LGLayer.canvas < LGLayer.content)
        #expect(LGLayer.content < LGLayer.shell)
        #expect(LGLayer.shell < LGLayer.floating)
        #expect(LGLayer.floating < LGLayer.modal)
        #expect(LGLayer.modal < LGLayer.toast)
    }

    @Test("Concentric corner radius clamps to minimum and ignores negative padding")
    func concentricCorners() {
        #expect(LGConcentric.radius(outer: 20, padding: 8) == 12)
        #expect(LGConcentric.radius(outer: 10, padding: 12) == 4)
        #expect(LGConcentric.radius(outer: 10, padding: 12, minimum: 6) == 6)
        #expect(LGConcentric.radius(outer: 16, padding: -4) == 16)
    }

    @Test("Control size ladder rises monotonically across every control family")
    func controlSizeLadder() {
        let sizes: [LGControlSize] = [.small, .regular, .large]
        for pair in zip(sizes, sizes.dropFirst()) {
            #expect(pair.0.inputHeight < pair.1.inputHeight)
            #expect(pair.0.buttonHeight < pair.1.buttonHeight)
            #expect(pair.0.glassButtonHeight < pair.1.glassButtonHeight)
            #expect(pair.0.segmentHeight < pair.1.segmentHeight)
            #expect(pair.0.fontSize < pair.1.fontSize)
        }
        #expect(LGControlSize.small.inputHeight == 26)
        #expect(LGControlSize.regular.inputHeight == 32)
        #expect(LGControlSize.large.inputHeight == 38)
    }

    @Test("Momentum projection scales with velocity and guards non-finite input")
    func physicsMomentum() {
        #expect(LGPhysics.projectMomentum(velocity: 0) == 0)
        #expect(LGPhysics.projectMomentum(velocity: .nan) == 0)
        #expect(LGPhysics.projectMomentum(velocity: .infinity) == 0)

        let fast = LGPhysics.projectMomentum(velocity: 1000, decelerationRate: 0.998)
        let slow = LGPhysics.projectMomentum(velocity: 200, decelerationRate: 0.998)
        #expect(fast > slow)
        #expect(fast > 0)
        #expect(LGPhysics.projectMomentum(velocity: -500) < 0)
    }

    @Test("Rubberband damping is monotonic, symmetric, and bounded below dimension")
    func physicsRubberband() {
        #expect(LGPhysics.rubberband(overshoot: 0, dimension: 200) == 0)
        #expect(LGPhysics.rubberband(overshoot: 50, dimension: 0) == 0)
        #expect(LGPhysics.rubberband(overshoot: .nan, dimension: 200) == 0)

        let r1 = LGPhysics.rubberband(overshoot: 40, dimension: 200)
        let r2 = LGPhysics.rubberband(overshoot: 200, dimension: 200)
        let r3 = LGPhysics.rubberband(overshoot: 2000, dimension: 200)
        #expect(r1 > 0 && r1 < 40)
        #expect(r2 > r1 && r2 < 200)
        #expect(r3 > r2 && r3 < 200)
        #expect(abs(LGPhysics.rubberband(overshoot: -40, dimension: 200) + r1) < 1e-9)
    }

    @Test("Snap target picks nearest point after momentum projection")
    func physicsSnapTarget() {
        let stops: [CGFloat] = [0, 120, 300]
        #expect(LGPhysics.snapTarget(position: 10, velocity: 0, points: stops) == 0)
        #expect(LGPhysics.snapTarget(position: 40, velocity: 1200, points: stops) == 120)
        #expect(LGPhysics.snapTarget(position: 110, velocity: 2500, points: stops) == 300)
        #expect(LGPhysics.snapTarget(position: 50, velocity: 0, points: []) == nil)
    }

    @Test("Typography enforces 11pt readability floor and optical tracking")
    func typographySpec() {
        #expect(LGTextStyle.minimumReadableSize == 11)
        for style in LGTextStyle.allCases {
            #expect(style.baseSize >= LGTextStyle.minimumReadableSize)
        }
        #expect(LGTextStyle.lead.baseSize == 17)
        #expect(LGTextStyle.ui.baseSize == 13)
        #expect(LGTextStyle.micro.baseSize == 11)
        // Large display sizes track tighter than small micro text
        #expect(LGTextStyle.display.trackingEm < LGTextStyle.micro.trackingEm)
        #expect(LGTextStyle.display.lineHeightMultiple < LGTextStyle.body.lineHeightMultiple)
    }

    @Test("Surface levels step cleanly from L0 canvas to L3 elevated")
    func surfaceLevels() {
        #expect(LGSurfaceLevel.allCases.map(\.rawValue) == [0, 1, 2, 3])
    }
}
