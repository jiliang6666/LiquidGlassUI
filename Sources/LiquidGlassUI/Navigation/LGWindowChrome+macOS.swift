#if os(macOS)
import AppKit
import SwiftUI

/// Zero-hit bridge making borderless window backgrounds draggable without blocking controls.
public struct LGWindowDragStrip: NSViewRepresentable {
    public init() {}

    public final class AnchorView: NSView {
        public override var mouseDownCanMoveWindow: Bool { false }
        public override func hitTest(_ point: NSPoint) -> NSView? { nil }
        private weak var observedWindow: NSWindow?
        private var previousMovable: Bool?

        public override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            restore()
            if let window {
                observedWindow = window
                previousMovable = window.isMovableByWindowBackground
                window.isMovableByWindowBackground = true
            }
        }

        /// Restores the window's original background-drag behavior.
        func restore() {
            if let observedWindow, let previousMovable {
                observedWindow.isMovableByWindowBackground = previousMovable
            }
            observedWindow = nil
            previousMovable = nil
        }
    }

    public func makeNSView(context: Context) -> NSView { AnchorView() }
    public func updateNSView(_ view: NSView, context: Context) {}
    public static func dismantleNSView(_ view: NSView, coordinator: ()) {
        (view as? AnchorView)?.restore()
    }
}

/// Resolves the hosting `NSWindow` for SwiftUI scenes whose appear happens before key activation.
public struct LGWindowAnchor: NSViewRepresentable {
    public let resolved: (NSWindow?) -> Void

    public init(resolved: @escaping (NSWindow?) -> Void) {
        self.resolved = resolved
    }

    public func makeNSView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.changed = resolved
        return view
    }

    public func updateNSView(_ view: AnchorView, context: Context) {
        view.changed = resolved
    }

    public static func dismantleNSView(_ view: AnchorView, coordinator: ()) {
        view.changed = nil
    }

    public final class AnchorView: NSView {
        var changed: ((NSWindow?) -> Void)?

        public override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.changed?(self.window)
            }
        }

        public override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
#endif
