import SwiftUI

/// Interactive draggable split container supporting horizontal & vertical axes.
public struct LGSplitter<First: View, Second: View>: View {
    public enum Axis: Sendable {
        case horizontal
        case vertical
    }

    public var axis: Axis
    @Binding public var ratio: CGFloat
    public var minRatio: CGFloat
    public var maxRatio: CGFloat
    public var handleThickness: CGFloat
    @ViewBuilder public var first: () -> First
    @ViewBuilder public var second: () -> Second

    @State private var isHovered = false
    @State private var isDragging = false
    @State private var dragStartRatio: CGFloat?
    @Environment(\.lgThemeTokens) private var theme

    public init(
        axis: Axis = .horizontal,
        ratio: Binding<CGFloat>,
        minRatio: CGFloat = 0.2,
        maxRatio: CGFloat = 0.8,
        handleThickness: CGFloat = 10,
        @ViewBuilder first: @escaping () -> First,
        @ViewBuilder second: @escaping () -> Second
    ) {
        self.axis = axis
        _ratio = ratio
        self.minRatio = minRatio
        self.maxRatio = maxRatio
        self.handleThickness = handleThickness
        self.first = first
        self.second = second
    }

    private var safeMinRatio: CGFloat {
        let lo = minRatio.isFinite ? minRatio : 0.2
        let hi = maxRatio.isFinite ? maxRatio : 0.8
        return min(max(0.05, min(lo, hi)), 0.95)
    }

    private var safeMaxRatio: CGFloat {
        let lo = minRatio.isFinite ? minRatio : 0.2
        let hi = maxRatio.isFinite ? maxRatio : 0.8
        return min(max(safeMinRatio, max(lo, hi)), 0.95)
    }

    private var sanitizedRatio: CGFloat {
        let raw = ratio.isFinite ? ratio : 0.5
        return min(max(raw, safeMinRatio), safeMaxRatio)
    }

    public var body: some View {
        GeometryReader { proxy in
            let total = axis == .horizontal ? max(1, proxy.size.width - handleThickness) : max(1, proxy.size.height - handleThickness)
            let clamped = sanitizedRatio
            let firstSpan = total * clamped
            let secondSpan = total - firstSpan

            if axis == .horizontal {
                HStack(spacing: 0) {
                    first().frame(width: firstSpan, height: proxy.size.height)
                    handle(total: total)
                        .frame(width: handleThickness, height: proxy.size.height)
                    second().frame(width: secondSpan, height: proxy.size.height)
                }
            } else {
                VStack(spacing: 0) {
                    first().frame(width: proxy.size.width, height: firstSpan)
                    handle(total: total)
                        .frame(width: proxy.size.width, height: handleThickness)
                    second().frame(width: proxy.size.width, height: secondSpan)
                }
            }
        }
        .onDisappear {
            isDragging = false
            dragStartRatio = nil
        }
    }

    private func handle(total: CGFloat) -> some View {
        let active = isHovered || isDragging
        return ZStack {
            Color.clear
            Capsule()
                .fill(active ? theme.accent.opacity(0.65) : theme.border.opacity(0.55))
                .frame(
                    width: axis == .horizontal ? (active ? 3.5 : 2) : (active ? 38 : 26),
                    height: axis == .horizontal ? (active ? 38 : 26) : (active ? 3.5 : 2)
                )
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onTapGesture(count: 2) {
            withAnimation(LG.Motion.panel) {
                ratio = min(max(0.5, safeMinRatio), safeMaxRatio)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .onChanged { value in
                    isDragging = true
                    let start = dragStartRatio ?? sanitizedRatio
                    if dragStartRatio == nil { dragStartRatio = start }
                    let delta = axis == .horizontal ? value.translation.width : value.translation.height
                    let proposed = start + delta / max(1, total)
                    if proposed.isFinite {
                        ratio = min(max(proposed, safeMinRatio), safeMaxRatio)
                    }
                }
                .onEnded { _ in
                    isDragging = false
                    dragStartRatio = nil
                }
        )
        .accessibilityLabel(LGStrings.text("lg.splitter.adjust", defaultValue: "调整分栏比例"))
        .accessibilityValue("\(Int((sanitizedRatio * 100).rounded()))%")
    }
}
