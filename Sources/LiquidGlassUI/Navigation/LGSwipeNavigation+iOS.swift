#if os(iOS)
import SwiftUI
import UIKit

/// Prevents SwiftUI buttons from accidentally firing immediately after a horizontal or edge-back swipe.
@MainActor
public enum LGSwipeInteractionGuard {
    private static var suppressTapUntil: Date = .distantPast

    public static func markSwipeActive(duration: TimeInterval = 0.28) {
        let target = Date().addingTimeInterval(duration)
        if target > suppressTapUntil {
            suppressTapUntil = target
        }
    }

    public static var isTapSuppressed: Bool {
        Date() < suppressTapUntil
    }
}

private struct LGDualEdgeSwipeBackModifier: ViewModifier {
    let onBack: () -> Void
    @State private var triggered = false

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            content
                .simultaneousGesture(
                    DragGesture(minimumDistance: 20, coordinateSpace: .local)
                        .onChanged { value in
                            let width = proxy.size.width
                            let startX = value.startLocation.x
                            let dx = value.translation.width
                            let dy = abs(value.translation.height)
                            let fromLeftEdge = startX <= 30 && dx > 20
                            let fromRightEdge = startX >= width - 30 && dx < -20
                            guard (fromLeftEdge || fromRightEdge), abs(dx) > dy * 1.6 else { return }
                            LGSwipeInteractionGuard.markSwipeActive()
                            guard !triggered else { return }
                            if (startX <= 30 && dx > 72) || (startX >= width - 30 && dx < -72) {
                                triggered = true
                                LGSwipeInteractionGuard.markSwipeActive(duration: 0.35)
                                onBack()
                            }
                        }
                        .onEnded { _ in
                            if triggered {
                                LGSwipeInteractionGuard.markSwipeActive(duration: 0.28)
                            }
                            triggered = false
                        }
                )
        }
    }
}

private struct LGHorizontalTabSwipeModifier: ViewModifier {
    let onPrevious: () -> Void
    let onNext: () -> Void
    @State private var triggered = false

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            content
                .simultaneousGesture(
                    DragGesture(minimumDistance: 26, coordinateSpace: .local)
                        .onChanged { value in
                            let width = proxy.size.width
                            let startX = value.startLocation.x
                            guard startX > 34 && startX < width - 34 else { return }
                            let dx = value.translation.width
                            let dy = abs(value.translation.height)
                            guard abs(dx) > dy * 2.0 else { return }
                            if abs(dx) > 28 {
                                LGSwipeInteractionGuard.markSwipeActive()
                            }
                            guard !triggered, abs(dx) > 65 else { return }
                            triggered = true
                            LGSwipeInteractionGuard.markSwipeActive(duration: 0.35)
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(LG.Motion.content) {
                                if dx < 0 {
                                    onNext()
                                } else {
                                    onPrevious()
                                }
                            }
                        }
                        .onEnded { _ in
                            if triggered {
                                LGSwipeInteractionGuard.markSwipeActive(duration: 0.28)
                            }
                            triggered = false
                        }
                )
        }
    }
}

public extension View {
    /// Enables swiping inward from either screen edge to pop or dismiss (iOS).
    func lgDualEdgeSwipeBack(onBack: @escaping () -> Void) -> some View {
        modifier(LGDualEdgeSwipeBackModifier(onBack: onBack))
    }

    /// Enables horizontal paging swipe away from screen edges to switch tabs (iOS).
    func lgHorizontalTabSwipe(onPrevious: @escaping () -> Void, onNext: @escaping () -> Void) -> some View {
        modifier(LGHorizontalTabSwipeModifier(onPrevious: onPrevious, onNext: onNext))
    }
}
#endif
