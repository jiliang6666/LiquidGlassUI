import SwiftUI

/// Collapsible trailing activity/inspector panel with smooth slide transition and non-jittery reflow.
public struct LGTrailingPanel<Content: View, Panel: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public let isPresented: Bool
    @Binding public var panelWidth: CGFloat
    public let minContentWidth: CGFloat
    public let minPanelWidth: CGFloat
    public let maxPanelWidth: CGFloat
    @ViewBuilder public let content: () -> Content
    @ViewBuilder public let panel: () -> Panel

    public init(
        isPresented: Bool,
        panelWidth: Binding<CGFloat>,
        minContentWidth: CGFloat = LG.Layout.minContentWidth,
        minPanelWidth: CGFloat = LG.Layout.minPanelWidth,
        maxPanelWidth: CGFloat = LG.Layout.maxPanelWidth,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder panel: @escaping () -> Panel
    ) {
        self.isPresented = isPresented
        _panelWidth = panelWidth
        self.minContentWidth = minContentWidth
        self.minPanelWidth = minPanelWidth
        self.maxPanelWidth = maxPanelWidth
        self.content = content
        self.panel = panel
    }

    public var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                content()
                    .frame(minWidth: minContentWidth, maxWidth: .infinity, maxHeight: .infinity)

                if isPresented {
                    Color.clear
                        .frame(width: 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)

                    panel()
                        .frame(width: clampedWidth(panelWidth, totalWidth: proxy.size.width))
                        .frame(maxHeight: .infinity)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .animation(reduceMotion ? nil : LG.Motion.panel, value: isPresented)
        }
    }

    private func clampedWidth(_ proposed: CGFloat, totalWidth: CGFloat) -> CGFloat {
        let lower = min(minPanelWidth, maxPanelWidth)
        let available = max(lower, totalWidth - minContentWidth - 8)
        return min(max(proposed, lower), min(maxPanelWidth, available))
    }
}
