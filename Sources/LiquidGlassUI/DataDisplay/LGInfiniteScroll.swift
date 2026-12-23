import SwiftUI

private struct LGInfiniteScrollSentinelMaxYKey: PreferenceKey {
    static let defaultValue: CGFloat = .infinity
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = min(value, nextValue())
    }
}

private struct LGInfiniteScrollModifier: ViewModifier {
    let hasMore: Bool
    let isLoading: Bool
    let prefetchDistance: CGFloat
    let onReveal: () -> Void
    @State private var viewportBottom: CGFloat = 0
    @State private var sentinelBottom: CGFloat = .infinity
    /// Edge trigger: fires once per approach, re-arming after the sentinel moves away or loading ends.
    @State private var armed = true

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { viewportBottom = proxy.frame(in: .global).maxY }
                        .onChange(of: proxy.frame(in: .global).maxY) { _, maxY in viewportBottom = maxY }
                }
            }
            .onPreferenceChange(LGInfiniteScrollSentinelMaxYKey.self) { sentinelBottom = $0 }
            .onChange(of: sentinelBottom) { _, _ in checkReveal() }
            .onChange(of: viewportBottom) { _, _ in checkReveal() }
            .onChange(of: hasMore) { _, _ in
                armed = true
                checkReveal()
            }
            .onChange(of: isLoading) { _, loading in
                if !loading {
                    armed = true
                    checkReveal()
                }
            }
    }

    private func checkReveal() {
        guard hasMore, sentinelBottom.isFinite, viewportBottom > 0 else { return }
        let isNear = sentinelBottom <= viewportBottom + prefetchDistance
        if !isNear {
            armed = true
            return
        }
        guard armed, !isLoading else { return }
        armed = false
        onReveal()
    }
}

public extension View {
    /// Triggers `onReveal` once each time `LGInfiniteScrollSentinel` enters the viewport bottom plus `prefetchDistance`.
    ///
    /// Attach to the `ScrollView` (not to its content). Pass `isLoading` so a new reveal is only fired
    /// after the current load finishes.
    func lgInfiniteScroll(
        hasMore: Bool,
        isLoading: Bool = false,
        prefetchDistance: CGFloat = 600,
        onReveal: @escaping () -> Void
    ) -> some View {
        modifier(LGInfiniteScrollModifier(hasMore: hasMore, isLoading: isLoading, prefetchDistance: prefetchDistance, onReveal: onReveal))
    }
}

public struct LGInfiniteScrollSentinel: View {
    public init() {}

    public var body: some View {
        Color.clear
            .frame(maxWidth: .infinity, minHeight: 1)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: LGInfiniteScrollSentinelMaxYKey.self,
                        value: proxy.frame(in: .global).maxY
                    )
                }
            }
            .accessibilityHidden(true)
    }
}
