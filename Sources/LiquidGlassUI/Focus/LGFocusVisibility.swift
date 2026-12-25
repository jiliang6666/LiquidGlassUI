import Foundation
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Tracks whether keyboard navigation focus indicators should be visible.
///
/// Mirrors native macOS focus-visible behavior: pointer clicks hide keyboard focus rings,
/// navigation keys reveal them, and active scrolling suppresses hover-heavy card layers.
@MainActor
public final class LGFocusVisibilityModel: ObservableObject {
    public static let shared = LGFocusVisibilityModel()

    @Published public private(set) var visible = false
    public private(set) var pointerScrolling = false
    private var scrollPhaseActive = false

    #if os(macOS)
    private var monitors: [Any] = []
    private var started = false
    private var lastScrollEvent: ContinuousClock.Instant?
    private var scrollEndTask: Task<Void, Never>?

    private static let navigationKeyCodes: Set<UInt16> = [
        48,   // Tab
        49,   // Space
        53,   // Esc
        36,   // Return
        76,   // Keypad Enter
        115,  // Home
        116,  // PageUp
        119,  // End
        121,  // PageDown
        123,  // Left Arrow
        124,  // Right Arrow
        125,  // Down Arrow
        126,  // Up Arrow
    ]
    #endif

    private init() {}

    /// Installs local event monitors once per process (no-op on iOS).
    public func start() {
        #if os(macOS)
        guard !started else { return }
        started = true

        let key = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, Self.navigationKeyCodes.contains(event.keyCode) else { return event }
            MainActor.assumeIsolated {
                self.scrollPhaseActive = false
                self.cancelScrollEnd()
                if self.pointerScrolling { self.pointerScrolling = false }
                if !self.visible { self.visible = true }
            }
            return event
        }
        let mouse = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.visible { self.visible = false }
                if event.type == .scrollWheel {
                    if !self.pointerScrolling { self.pointerScrolling = true }
                    if !self.scrollPhaseActive { self.scheduleScrollEnd() }
                } else {
                    self.scrollPhaseActive = false
                    self.cancelScrollEnd()
                    if self.pointerScrolling { self.pointerScrolling = false }
                }
            }
            return event
        }
        monitors = [key, mouse].compactMap { $0 }
        #endif
    }

    /// Updates pointer-scrolling state without triggering `ObservableObject` view-graph invalidation.
    public func setPointerScrolling(_ active: Bool) {
        scrollPhaseActive = active
        #if os(macOS)
        cancelScrollEnd()
        #endif
        if pointerScrolling != active {
            pointerScrolling = active
        }
    }

    /// Removes installed event monitors and resets transient state (useful for tests or teardown).
    public func stop() {
        #if os(macOS)
        for monitor in monitors {
            NSEvent.removeMonitor(monitor)
        }
        monitors.removeAll()
        cancelScrollEnd()
        started = false
        #endif
        scrollPhaseActive = false
        visible = false
        pointerScrolling = false
    }

    #if os(macOS)
    private func scheduleScrollEnd() {
        lastScrollEvent = .now
        guard scrollEndTask == nil else { return }
        scrollEndTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(160))
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                guard let self, let lastScrollEvent = self.lastScrollEvent else { return }
                if self.scrollPhaseActive {
                    self.lastScrollEvent = nil
                    self.scrollEndTask = nil
                    return
                }
                guard lastScrollEvent.duration(to: .now) >= .milliseconds(160) else { continue }
                self.lastScrollEvent = nil
                self.scrollEndTask = nil
                if self.pointerScrolling { self.pointerScrolling = false }
                return
            }
        }
    }

    private func cancelScrollEnd() {
        scrollEndTask?.cancel()
        scrollEndTask = nil
        lastScrollEvent = nil
    }
    #endif
}

private struct LGFocusVisibleKey: EnvironmentKey {
    static let defaultValue = false
}

private struct LGPointerScrollingKey: EnvironmentKey {
    static let defaultValue = false
}

public extension EnvironmentValues {
    var lgFocusVisible: Bool {
        get { self[LGFocusVisibleKey.self] }
        set { self[LGFocusVisibleKey.self] = newValue }
    }

    var lgPointerScrolling: Bool {
        get { self[LGPointerScrollingKey.self] }
        set { self[LGPointerScrollingKey.self] = newValue }
    }
}

private struct LGFocusVisibilityScope: ViewModifier {
    @ObservedObject private var model = LGFocusVisibilityModel.shared

    func body(content: Content) -> some View {
        content
            .environment(\.lgFocusVisible, model.visible)
            .onAppear { model.start() }
    }
}

private struct LGFocusPageActivityModifier: ViewModifier {
    @Environment(\.lgFocusVisible) private var focusVisible
    @Environment(\.lgPointerScrolling) private var pointerScrolling
    let isActive: Bool

    func body(content: Content) -> some View {
        content
            .environment(\.lgFocusVisible, isActive && focusVisible)
            .environment(\.lgPointerScrolling, isActive && pointerScrolling)
    }
}

public extension View {
    /// Injects focus-visible and pointer-scrolling environment flags into the view subtree.
    func lgFocusVisibilityScope() -> some View {
        modifier(LGFocusVisibilityScope())
    }

    /// Freezes focus/scroll environment updates for retained off-screen pages.
    func lgFocusPageActivity(_ isActive: Bool) -> some View {
        modifier(LGFocusPageActivityModifier(isActive: isActive))
    }
}
