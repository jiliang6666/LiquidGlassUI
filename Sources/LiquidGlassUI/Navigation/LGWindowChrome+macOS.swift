#if os(macOS)
import AppKit
import SwiftUI

/// Pure SwiftUI top-bar drag surface making borderless windows draggable and double-click zoomable
/// while respecting SwiftUI `ZStack` hit-testing order and avoiding `isMovableByWindowBackground`.
public struct LGWindowDragStrip: View {
    public var height: CGFloat

    public init(height: CGFloat = 52) {
        self.height = max(0, height)
    }

    public var body: some View {
        VStack(spacing: 0) {
            strip
                .frame(height: height)
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .ignoresSafeArea(.container, edges: .top)
    }

    @ViewBuilder
    private var strip: some View {
        if #available(macOS 15.0, *) {
            Color.clear
                .contentShape(Rectangle())
                .gesture(WindowDragGesture())
                .onTapGesture(count: 2) {
                    (NSApp.keyWindow ?? NSApp.mainWindow)?.performZoom(nil)
                }
        } else {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    (NSApp.keyWindow ?? NSApp.mainWindow)?.performZoom(nil)
                }
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { _ in
                            guard let event = NSApp.currentEvent,
                                  event.type == .leftMouseDown || event.type == .leftMouseDragged else { return }
                            (NSApp.keyWindow ?? NSApp.mainWindow)?.performDrag(with: event)
                        }
                )
        }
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
