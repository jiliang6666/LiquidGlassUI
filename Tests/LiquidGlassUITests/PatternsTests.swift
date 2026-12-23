import CoreGraphics
import Foundation
import LiquidGlassCore
import LiquidGlassUI
import SwiftUI
import Testing

struct PatternsTests {
    // MARK: - LGFuzzy

    @Test("LGFuzzy ranks prefix, consecutive, and word-boundary hits accurately with highlight indices")
    func fuzzyMatchingAndRanking() {
        // Empty query returns zero score and empty indices
        let empty = LGFuzzy.match(query: "   ", target: "Command Palette")
        #expect(empty == LGFuzzyMatch(score: 0, matchedIndices: []))

        // Non-match returns nil
        #expect(LGFuzzy.match(query: "xyz", target: "LiquidGlassUI") == nil)

        // Word-boundary acronym match ("cp" -> index 0 'C' and index 8 'P')
        let boundary = LGFuzzy.match(query: "cp", target: "Command Palette")
        #expect(boundary != nil)
        #expect(boundary?.matchedIndices == [0, 8])

        // Consecutive prefix beats scattered subsequence
        let prefixMatch = LGFuzzy.match(query: "doc", target: "Dock Settings")
        let scatteredMatch = LGFuzzy.match(query: "doc", target: "Display Options Control")
        #expect(prefixMatch != nil)
        #expect(scatteredMatch != nil)
        #expect(prefixMatch!.score > scatteredMatch!.score)
        #expect(prefixMatch!.matchedIndices == [0, 1, 2])

        // Rank supports keyword aliases and deterministic sorting
        struct MockCmd {
            let id: String
            let title: String
            let keywords: [String]
        }
        let items = [
            MockCmd(id: "a", title: "Appearance Settings", keywords: ["theme", "dark"]),
            MockCmd(id: "b", title: "Toggle Dark Mode", keywords: ["night"]),
            MockCmd(id: "c", title: "Export Design Tokens", keywords: ["json", "css"]),
        ]
        let ranked = LGFuzzy.rank(items, query: "dark", text: \.title, keywords: \.keywords)
        #expect(ranked.map(\.item.id) == ["b", "a"])

        // Highlighted text preserves full character count and emphasizes matched indices
        let highlighted = LGFuzzy.highlightedText("Command Palette", indices: [0, 8], highlightColor: .blue)
        #expect(String(highlighted.characters) == "Command Palette")
    }

    // MARK: - LGCommandRecents

    @MainActor
    @Test("LGCommandRecents maintains deduplicated ring buffer and optional persistence")
    func commandRecentsRingBuffer() {
        let suiteName = "com.liquidglassui.tests.recents.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let recents = LGCommandRecents(maxCount: 3, userDefaults: defaults, storageKey: "test.recents")
        recents.record("a")
        recents.record("b")
        recents.record("c")
        recents.record("d")
        #expect(recents.recentIDs == ["d", "c", "b"])

        // Recording existing item promotes it to the front without duplicating
        recents.record("b")
        #expect(recents.recentIDs == ["b", "d", "c"])

        // Reloading from same UserDefaults restores persisted order
        let reloaded = LGCommandRecents(maxCount: 3, userDefaults: defaults, storageKey: "test.recents")
        #expect(reloaded.recentIDs == ["b", "d", "c"])

        reloaded.clear()
        #expect(reloaded.recentIDs.isEmpty)
    }

    // MARK: - LGUndoStack

    @MainActor
    @Test("LGUndoStack supports undo, redo, capacity overflow, coalescing, and clear")
    func undoStackLifecycle() {
        let stack = LGUndoStack(initial: "v0", capacity: 3)
        #expect(!stack.canUndo)
        #expect(!stack.canRedo)

        stack.record("v1", label: "Edit 1")
        stack.record("v2", label: "Edit 2")
        stack.record("v3", label: "Edit 3")
        stack.record("v4", label: "Edit 4")

        // Capacity of 3 drops oldest snapshot ("v0")
        #expect(stack.current == "v4")
        #expect(stack.past.count == 3)
        #expect(stack.past.map(\.snapshot) == ["v1", "v2", "v3"])
        #expect(stack.undoActionName == "Edit 4")

        // Undo & Redo round-trip
        #expect(stack.undo() == "v3")
        #expect(stack.canRedo)
        #expect(stack.redoActionName == "Edit 4")
        #expect(stack.undo() == "v2")
        #expect(stack.redo() == "v3")

        // Recording after undo clears redo future
        stack.record("v3-branch", label: "Branch")
        #expect(!stack.canRedo)
        #expect(stack.current == "v3-branch")

        stack.clearHistory()
        #expect(!stack.canUndo)
        #expect(!stack.canRedo)
        #expect(stack.current == "v3-branch")

        // Coalescing window merges rapid same-label transactions
        let coalescing = LGUndoStack(initial: 0, capacity: 10, coalescingWindow: 1.0)
        let t0 = Date(timeIntervalSince1970: 1000)
        coalescing.record(1, label: "Slide", now: t0)
        coalescing.record(2, label: "Slide", now: t0.addingTimeInterval(0.3))
        coalescing.record(3, label: "Slide", now: t0.addingTimeInterval(0.6))
        #expect(coalescing.past.count == 1)
        #expect(coalescing.current == 3)

        // Different label starts a new undo entry even within window
        coalescing.record(4, label: "Reset", now: t0.addingTimeInterval(0.7))
        #expect(coalescing.past.count == 2)
        #expect(coalescing.undo() == 3)
        #expect(coalescing.undo() == 0)
    }

    // MARK: - LGTipStore

    @MainActor
    @Test("LGTipStore dismisses, persists to UserDefaults, and resets cleanly")
    func tipStorePersistenceAndReset() {
        let suiteName = "com.liquidglassui.tests.tips.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = LGTipStore(userDefaults: defaults, storageKey: "test.tips")
        #expect(store.isVisible("tip.search"))
        #expect(!store.isDismissed("tip.search"))

        store.dismiss("tip.search")
        store.dismiss("tip.dock")
        #expect(!store.isVisible("tip.search"))
        #expect(store.isDismissed("tip.dock"))

        // Reload from UserDefaults verifies persistence
        let restored = LGTipStore(userDefaults: defaults, storageKey: "test.tips")
        #expect(restored.isDismissed("tip.search"))
        #expect(restored.isDismissed("tip.dock"))
        #expect(restored.isVisible("tip.other"))

        restored.resetTip("tip.search")
        #expect(restored.isVisible("tip.search"))
        #expect(restored.isDismissed("tip.dock"))

        restored.resetTips()
        #expect(restored.dismissedIDs.isEmpty)
        #expect(restored.isVisible("tip.dock"))
    }

    // MARK: - LGToastCenter

    @MainActor
    @Test("LGToastCenter coalesces duplicates, enforces maxVisible queue drain, and pauses timers on hover")
    func toastCenterCoalescingQueueAndHoverPause() {
        let center = LGToastCenter(maxVisible: 3, announcesAccessibility: false)

        // Coalescing duplicates increments repeatCount instead of stacking
        let firstID = center.post("Syncing", tone: .info, duration: .seconds(5), coalesceKey: "sync")
        let dupID = center.post("Syncing", tone: .info, duration: .seconds(5), coalesceKey: "sync")
        let thirdDupID = center.post("Syncing", tone: .info, duration: .seconds(5), coalesceKey: "sync")
        #expect(firstID == dupID)
        #expect(firstID == thirdDupID)
        #expect(center.visible.count == 1)
        #expect(center.visible[0].repeatCount == 3)

        // Max visible cap (3) puts overflow items into FIFO queue
        let id2 = center.post("Second", tone: .success, duration: .zero)
        let id3 = center.post("Third", tone: .warning, duration: .zero)
        let id4 = center.post("Fourth", tone: .danger, duration: .zero)
        let id5 = center.post("Fifth", tone: .info, duration: .zero)

        #expect(center.visible.count == 3)
        #expect(center.queue.count == 2)
        #expect(center.queue.map(\.id) == [id4, id5])

        // Hover pause & resume tracks remaining time accurately
        let pauseTime = Date().addingTimeInterval(1.5)
        center.pauseTimer(id: firstID, now: pauseTime)
        #expect(center.visible[0].isPaused)
        let remainingAfterPause = center.remainingSeconds(for: firstID) ?? 0
        #expect(remainingAfterPause > 0 && remainingAfterPause < 5.0)

        center.resumeTimer(id: firstID, now: pauseTime.addingTimeInterval(2.0))
        #expect(!center.visible[0].isPaused)

        // Coalescing updates symbol, actionTitle, and duration
        _ = center.post(
            "Synced",
            message: "Done",
            tone: .success,
            systemImage: "checkmark.seal.fill",
            actionTitle: "View",
            duration: .seconds(2),
            coalesceKey: "sync",
            action: {}
        )
        #expect(center.visible[0].systemImage == "checkmark.seal.fill")
        #expect(center.visible[0].actionTitle == "View")
        #expect(center.visible[0].duration == .seconds(2))

        //Dismissing a visible entry drains the queue in FIFO order
        center.dismiss(id: id2)
        #expect(center.visible.count == 3)
        #expect(center.visible.map(\.id) == [firstID, id3, id4])
        #expect(center.queue.map(\.id) == [id5])

        center.dismissAll()
        #expect(center.visible.isEmpty)
        #expect(center.queue.isEmpty)
    }

    @MainActor
    @Test("LGToastCenter auto-dismisses after grace period even if hover pause occurred right at timer expiry")
    func toastCenterResumeAfterExpiredHoverStillDismisses() async throws {
        let center = LGToastCenter(maxVisible: 3, announcesAccessibility: false)
        let t0 = Date()
        let id = center.post("Expiring", tone: .info, duration: .milliseconds(150))

        // Simulate user hovering right after 150ms elapsed (before async sleep callback fired)
        center.pauseTimer(id: id, now: t0.addingTimeInterval(0.30))
        #expect(center.remainingSeconds(for: id) == 0)

        // Resuming must NOT leave the timed toast immortal; it schedules a 0.4s grace timer and dismisses
        let resumedAt = t0.addingTimeInterval(0.35)
        center.resumeTimer(id: id, now: resumedAt)
        #expect(!center.visible.isEmpty)
        #expect((center.remainingSeconds(for: id, now: resumedAt) ?? 0) >= 0.39)

        for _ in 0..<30 where !center.visible.isEmpty {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(center.visible.isEmpty)
    }

    // MARK: - LGDockMath

    @Test("LGDockMath computes symmetric cosine magnification falloff and baseline lift")
    func dockCosineMagnification() {
        let radius: CGFloat = 150
        let maxScale: CGFloat = 1.52

        // Direct hit at center gives maxScale
        let centerScale = LGDockMath.magnificationScale(distance: 0, radius: radius, maxScale: maxScale)
        #expect(abs(centerScale - maxScale) < 0.0001)

        // Half-radius gives exact midpoint (cos(pi/2) == 0 -> weight 0.5)
        let midScale = LGDockMath.magnificationScale(distance: radius * 0.5, radius: radius, maxScale: maxScale)
        let expectedMid = 1.0 + (maxScale - 1.0) * 0.5
        #expect(abs(midScale - expectedMid) < 0.0001)

        // Symmetric for negative distance
        let negMidScale = LGDockMath.magnificationScale(distance: -radius * 0.5, radius: radius, maxScale: maxScale)
        #expect(abs(negMidScale - midScale) < 0.0001)

        // At and beyond radius falls back cleanly to 1.0
        #expect(LGDockMath.magnificationScale(distance: radius, radius: radius, maxScale: maxScale) == 1.0)
        #expect(LGDockMath.magnificationScale(distance: radius * 2, radius: radius, maxScale: maxScale) == 1.0)

        // Disabled magnification (maxScale <= 1 or radius <= 0) always returns 1.0
        #expect(LGDockMath.magnificationScale(distance: 0, radius: radius, maxScale: 1.0) == 1.0)
        #expect(LGDockMath.magnificationScale(distance: 0, radius: 0, maxScale: maxScale) == 1.0)

        // Lift scales proportionally from 0 to -maxLift
        #expect(LGDockMath.liftOffset(scale: 1.0, maxScale: maxScale, maxLift: 14) == 0)
        #expect(abs(LGDockMath.liftOffset(scale: maxScale, maxScale: maxScale, maxLift: 14) + 14) < 0.0001)
    }

    // MARK: - LGGlassVariant, LGTintedBudget & LGSheetDetent

    @MainActor
    @Test("LGGlassVariant, LGTintedBudget, and LGSheetDetent enforce optical contracts")
    func glassVariantBudgetAndSheetDetent() {
        #expect(!LGGlassVariant.regular.isTinted)
        #expect(!LGGlassVariant.regular.dimsBackdrop)

        let clearDimmed = LGGlassVariant.clear(dimsBackdrop: true)
        #expect(clearDimmed.dimsBackdrop)
        #expect(!clearDimmed.isTinted)

        let clearPlain = LGGlassVariant.clear(dimsBackdrop: false)
        #expect(!clearPlain.dimsBackdrop)

        let tinted = LGGlassVariant.tinted(.blue, intensity: 0.30)
        #expect(tinted.isTinted)
        #expect(abs(tinted.tintIntensity - 0.30) < 0.0001)

        // LGTintedBudget warns once more than 3 tinted surfaces are active simultaneously
        var capturedWarnings: [(Int, Int)] = []
        let budget = LGTintedBudget(limit: 3) { count, limit in
            capturedWarnings.append((count, limit))
        }
        let tokens = (0..<4).map { _ in UUID() }
        budget.register(tokens[0])
        budget.register(tokens[1])
        budget.register(tokens[2])
        #expect(budget.activeCount == 3)
        #expect(!budget.isExceeded)
        #expect(budget.warningCount == 0)

        budget.register(tokens[3])
        #expect(budget.activeCount == 4)
        #expect(budget.isExceeded)
        #expect(budget.warningCount == 1)
        #expect(capturedWarnings.count == 1)
        #expect(capturedWarnings[0].0 == 4)
        #expect(capturedWarnings[0].1 == 3)

        budget.unregister(tokens[3])
        #expect(budget.activeCount == 3)
        #expect(!budget.isExceeded)

        // Sheet detents switch between partial glass and full solid surface
        #expect(LGSheetDetent.half.usesGlassSurface)
        #expect(!LGSheetDetent.half.isFullHeight)
        #expect(LGSheetDetent.half.horizontalInset > 0)

        #expect(!LGSheetDetent.full.usesGlassSurface)
        #expect(LGSheetDetent.full.isFullHeight)
        #expect(LGSheetDetent.full.horizontalInset == 0)

        #expect(LGSheetDetent.custom(0.65).usesGlassSurface)
        #expect(LGSheetDetent.custom(0.95).isFullHeight)
    }

    // MARK: - LGSlideToConfirmMath

    @Test("LGSlideToConfirmMath applies rubberband damping and momentum flick completion")
    func slideToConfirmPhysics() {
        let maxTravel: CGFloat = 200
        // Rubberband keeps negative overshoot bounded
        let neg = LGSlideToConfirmMath.constrainedOffset(translation: -40, maxTravel: maxTravel)
        #expect(neg < 0 && neg > -40)

        // Past maxTravel resists cleanly
        let over = LGSlideToConfirmMath.constrainedOffset(translation: 260, maxTravel: maxTravel)
        #expect(over > maxTravel && over < 260)

        // Slow incomplete drag does not complete
        #expect(!LGSlideToConfirmMath.shouldComplete(offset: 100, maxTravel: maxTravel, velocity: 0))

        // Drag past threshold completes even at zero velocity
        #expect(LGSlideToConfirmMath.shouldComplete(offset: 170, maxTravel: maxTravel, velocity: 0))

        // Fast rightward flick from halfway completes via momentum projection
        #expect(LGSlideToConfirmMath.shouldComplete(offset: 110, maxTravel: maxTravel, velocity: 1200))

        // Thumb hit-test guard in stationary track coordinates
        #expect(LGSlideToConfirmMath.isThumbHit(startX: 24, thumbInset: 4, thumbDiameter: 40))
        #expect(LGSlideToConfirmMath.isThumbHit(startX: 54, thumbInset: 4, thumbDiameter: 40))
        #expect(!LGSlideToConfirmMath.isThumbHit(startX: 120, thumbInset: 4, thumbDiameter: 40))
        #expect(!LGSlideToConfirmMath.isThumbHit(startX: .nan, thumbInset: 4, thumbDiameter: 40))
    }
}
