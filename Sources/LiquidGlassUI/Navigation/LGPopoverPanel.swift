#if os(macOS)
import AppKit
import SwiftUI

/// Borderless floating `NSPanel` popover controller.
///
/// Features:
/// - Ultra-crisp fade-in (0.12s) and fade-out (0.05s) guarded by generation counter
/// - Safe-zone corridor bridging the anchor button and panel edge so diagonal mouse moves never flicker
/// - Dismisses cleanly on Escape, outside clicks, app deactivation, and respects active `NSMenu` tracking
@MainActor
private final class LGPopoverFadeCoordinator {
    var generation: UInt64 = 0
    weak var panel: NSPanel?
    var onOrderOut: (() -> Void)?

    func completeFade(for targetGeneration: UInt64) {
        guard generation == targetGeneration else { return }
        panel?.orderOut(nil)
        panel?.alphaValue = 1
        onOrderOut?()
    }
}

@MainActor
public final class LGPopoverPanelController<Content: View> {
    private final class FloatingPanel: NSPanel {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { false }
    }

    private let panel: FloatingPanel
    private let hostingView: NSHostingView<Content>
    private let fadeCoordinator = LGPopoverFadeCoordinator()
    private var dismissTask: Task<Void, Never>?
    private var anchorRectProvider: (() -> NSRect?)?
    private var isMenuTracking = false
    private var globalClickMonitor: Any?
    private var globalMoveMonitor: Any?
    private var localMoveMonitor: Any?
    private var localKeyMonitor: Any?
    private var localClickMonitor: Any?
    private var menuBeginObserver: NSObjectProtocol?
    private var menuEndObserver: NSObjectProtocol?
    private var appActivateObserver: NSObjectProtocol?

    public var graceDismissMilliseconds: Int = 180
    public var autoDismissOnPointerExit: Bool = false
    public var onDismiss: (() -> Void)?

    public var isVisible: Bool { panel.isVisible }
    public var panelFrameInScreen: NSRect { panel.frame }

    public init(contentSize: NSSize, content: Content) {
        self.panel = FloatingPanel(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.hostingView = NSHostingView(rootView: content)
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.becomesKeyOnlyIfNeeded = true
        hostingView.sizingOptions = []
        panel.contentView = hostingView
        fadeCoordinator.panel = panel
        fadeCoordinator.onOrderOut = { [weak self] in
            self?.removeMonitors()
            self?.onDismiss?()
        }
    }

    public func updateContent(_ content: Content, size: NSSize? = nil) {
        hostingView.rootView = content
        if let size {
            resize(to: size)
        }
    }

    public func show(
        relativeTo anchorRectProvider: @escaping () -> NSRect?,
        size: NSSize,
        preferredEdge: Edge = .bottom,
        gap: CGFloat = 8
    ) {
        self.anchorRectProvider = anchorRectProvider
        dismissTask?.cancel()
        fadeCoordinator.generation &+= 1

        let origin = computedOrigin(size: size, preferredEdge: preferredEdge, gap: gap)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        hostingView.frame = NSRect(origin: .zero, size: size)

        if !panel.isVisible {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.12
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            }
        } else {
            panel.alphaValue = 1
        }
        installMonitors()
    }

    public func resize(to size: NSSize, preferredEdge: Edge = .bottom, gap: CGFloat = 8) {
        guard panel.isVisible else { return }
        let origin = computedOrigin(size: size, preferredEdge: preferredEdge, gap: gap)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        hostingView.frame = NSRect(origin: .zero, size: size)
    }

    public func dismiss() {
        dismissTask?.cancel()
        fadeCoordinator.generation &+= 1
        let generation = fadeCoordinator.generation
        let coordinator = fadeCoordinator
        LGInstantTooltipPresenter.shared.forceHide()

        guard panel.isVisible else {
            removeMonitors()
            return
        }
        NSAnimationContext.runAnimationGroup(
            { ctx in
                ctx.duration = 0.05
                panel.animator().alphaValue = 0
            },
            completionHandler: {
                MainActor.assumeIsolated {
                    coordinator.completeFade(for: generation)
                }
            }
        )
    }

    public func teardown() {
        dismissTask?.cancel()
        // Invalidate any in-flight fade so its completion cannot fire `onDismiss` after teardown.
        fadeCoordinator.generation &+= 1
        removeMonitors()
        panel.orderOut(nil)
    }

    private func computedOrigin(size: NSSize, preferredEdge: Edge, gap: CGFloat) -> NSPoint {
        let anchorRect = anchorRectProvider?()
        // Use the screen that actually contains the anchor (not always the main display).
        let screen = anchorRect.flatMap { rect in
            NSScreen.screens.first { $0.frame.intersects(rect) }
        } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        guard let anchor = anchorRect else {
            return NSPoint(
                x: visible.midX - size.width / 2,
                y: visible.midY - size.height / 2
            )
        }
        let desiredX = anchor.midX - size.width / 2
        let clampedX = max(visible.minX + 10, min(desiredX, visible.maxX - size.width - 10))
        var desiredY: CGFloat = preferredEdge == .top
            ? anchor.maxY + gap
            : anchor.minY - size.height - gap
        // Flip to the opposite side when the preferred side has no room, so the panel never covers the anchor.
        if preferredEdge != .top, desiredY < visible.minY + 10 {
            desiredY = anchor.maxY + gap
        } else if preferredEdge == .top, desiredY + size.height > visible.maxY - 2 {
            desiredY = anchor.minY - size.height - gap
        }
        let clampedY = max(visible.minY + 10, min(desiredY, visible.maxY - size.height - 2))
        return NSPoint(x: clampedX, y: clampedY)
    }

    private func isPointerInSafeZone() -> Bool {
        guard panel.isVisible else { return false }
        let loc = NSEvent.mouseLocation
        if panel.frame.insetBy(dx: -2, dy: -2).contains(loc) {
            return true
        }
        guard let anchor = anchorRectProvider?() else { return false }
        if anchor.insetBy(dx: -2, dy: -2).contains(loc) {
            return true
        }
        let bridgeMinX = anchor.minX - 6
        let bridgeMaxX = anchor.maxX + 6
        let bridgeMinY: CGFloat
        let bridgeMaxY: CGFloat
        if panel.frame.midY >= anchor.midY {
            bridgeMinY = min(anchor.maxY, panel.frame.minY) - 2
            bridgeMaxY = max(anchor.maxY, panel.frame.minY) + 2
        } else {
            bridgeMinY = min(panel.frame.maxY, anchor.minY) - 2
            bridgeMaxY = max(panel.frame.maxY, anchor.minY) + 2
        }
        let bridge = NSRect(
            x: bridgeMinX,
            y: bridgeMinY,
            width: max(0, bridgeMaxX - bridgeMinX),
            height: max(0, bridgeMaxY - bridgeMinY)
        )
        return bridge.contains(loc)
    }

    private func scheduleGraceDismiss() {
        guard autoDismissOnPointerExit, !isMenuTracking else { return }
        dismissTask?.cancel()
        let grace = max(0, min(graceDismissMilliseconds, 400))
        if grace == 0 {
            if !isPointerInSafeZone() { dismiss() }
            return
        }
        dismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(grace))
            guard !Task.isCancelled, let self, !self.isMenuTracking else { return }
            if !self.isPointerInSafeZone() { self.dismiss() }
        }
    }

    private func handlePointerMoved() {
        guard autoDismissOnPointerExit, panel.isVisible, !isMenuTracking else { return }
        if isPointerInSafeZone() {
            dismissTask?.cancel()
        } else {
            scheduleGraceDismiss()
        }
    }

    private func installMonitors() {
        removeMonitors()

        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible, !self.isMenuTracking else { return }
                if !self.isPointerInSafeZone() { self.dismiss() }
            }
        }

        // Clicks inside this app's other windows never reach the global monitor, so watch them locally too.
        localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible, !self.isMenuTracking else { return }
                if event.window !== self.panel, !self.isPointerInSafeZone() { self.dismiss() }
            }
            return event
        }

        if autoDismissOnPointerExit {
            globalMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
                MainActor.assumeIsolated { self?.handlePointerMoved() }
            }
            localMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
                MainActor.assumeIsolated { self?.handlePointerMoved() }
                return event
            }
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            if event.keyCode == 53 {
                MainActor.assumeIsolated { self?.dismiss() }
                return nil
            }
            return event
        }

        let center = NotificationCenter.default
        menuBeginObserver = center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible else { return }
                self.isMenuTracking = true
                self.dismissTask?.cancel()
            }
        }
        menuEndObserver = center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isMenuTracking = false
                self.handlePointerMoved()
            }
        }
        appActivateObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let activatedOwn = app?.processIdentifier == ProcessInfo.processInfo.processIdentifier
            MainActor.assumeIsolated {
                guard let self, self.panel.isVisible, !activatedOwn, !self.isMenuTracking else { return }
                self.dismiss()
            }
        }
    }

    private func removeMonitors() {
        isMenuTracking = false
        for monitor in [globalClickMonitor, globalMoveMonitor, localMoveMonitor, localKeyMonitor, localClickMonitor].compactMap({ $0 }) {
            NSEvent.removeMonitor(monitor)
        }
        globalClickMonitor = nil
        globalMoveMonitor = nil
        localMoveMonitor = nil
        localKeyMonitor = nil
        localClickMonitor = nil
        let center = NotificationCenter.default
        if let menuBeginObserver {
            center.removeObserver(menuBeginObserver)
            self.menuBeginObserver = nil
        }
        if let menuEndObserver {
            center.removeObserver(menuEndObserver)
            self.menuEndObserver = nil
        }
        if let appActivateObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(appActivateObserver)
            self.appActivateObserver = nil
        }
    }
}
#endif
