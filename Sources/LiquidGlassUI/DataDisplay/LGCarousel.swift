import SwiftUI

/// Interactive glass carousel with swipe/drag paging, indicator pills, prev/next controls, and auto-play.
public struct LGCarousel<Item: Identifiable, Content: View>: View {
    public let items: [Item]
    public var height: CGFloat
    public var autoPlayInterval: Duration?
    public var showsArrows: Bool
    public var showsIndicators: Bool
    public var tint: Color?
    public var cornerRadius: CGFloat?
    @ViewBuilder public var content: (Item) -> Content

    @State private var index = 0
    @GestureState private var dragTranslation: CGFloat = 0
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        items: [Item],
        height: CGFloat = 180,
        autoPlayInterval: Duration? = nil,
        showsArrows: Bool = true,
        showsIndicators: Bool = true,
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) {
        self.items = items
        self.height = height
        self.autoPlayInterval = autoPlayInterval
        self.showsArrows = showsArrows
        self.showsIndicators = showsIndicators
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.content = content
    }

    private var safeIndex: Int {
        guard !items.isEmpty else { return 0 }
        return min(max(0, index), items.count - 1)
    }

    public var body: some View {
        let currentIndex = safeIndex
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)
        let resolvedRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.lg, config: config)
        let scale = overrides.resolvedAnimationScale()
        let disableMotion = reduceMotion || config.motion == .instant || scale == 0
        let pageAnimation: Animation? = disableMotion ? nil : .spring(response: overrides.scaledDuration(0.36), dampingFraction: 0.86)
        let panelAnimation: Animation? = disableMotion ? nil : (scale == 1 ? LG.Motion.panel : LG.Motion.panel.speed(1 / scale))
        ZStack {
            GeometryReader { geo in
                let width = max(1, geo.size.width)
                HStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { offset, item in
                        content(item)
                            .frame(width: width, height: height)
                            .accessibilityHidden(offset != currentIndex)
                            .allowsHitTesting(offset == currentIndex)
                    }
                }
                .offset(x: -CGFloat(currentIndex) * width + dragTranslation)
                .animation(pageAnimation, value: currentIndex)
                .animation(panelAnimation, value: dragTranslation == 0)
                .frame(width: width, height: height, alignment: .leading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 12, coordinateSpace: .global)
                        .updating($dragTranslation) { value, state, _ in
                            state = value.translation.width
                        }
                        .onEnded { value in
                            let threshold = width * 0.22
                            if value.translation.width < -threshold {
                                step(1)
                            } else if value.translation.width > threshold {
                                step(-1)
                            }
                        }
                )
            }
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous))

            if showsArrows && items.count > 1 {
                HStack {
                    LGIconButton(systemImage: "chevron.left", label: LGStrings.text("lg.carousel.previous", defaultValue: "上一张"), tooltip: "", size: 30) { step(-1) }
                        .lgFloatingGlass(in: Circle(), tone: .chrome)
                    Spacer()
                    LGIconButton(systemImage: "chevron.right", label: LGStrings.text("lg.carousel.next", defaultValue: "下一张"), tooltip: "", size: 30) { step(1) }
                        .lgFloatingGlass(in: Circle(), tone: .chrome)
                }
                .padding(.horizontal, LG.Space.sm)
            }

            if showsIndicators && items.count > 1 {
                VStack {
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(0..<items.count, id: \.self) { idx in
                            Button {
                                withAnimation(panelAnimation) { index = idx }
                            } label: {
                                Capsule()
                                    .fill(idx == currentIndex ? resolvedTint : Color.white.opacity(0.55))
                                    .frame(width: idx == currentIndex ? 18 : 6, height: 6)
                                    .frame(minWidth: 18, minHeight: 18)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(LGStrings.formatted("lg.carousel.page", defaultValue: "第 %lld 页，共 %lld 页", idx + 1, items.count))
                            .accessibilityAddTraits(idx == currentIndex ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .lgFloatingGlass(in: Capsule(), tone: .darkOverlay)
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(height: height)
        .onChange(of: items.count) { _, count in
            if index >= count { index = max(0, count - 1) }
        }
        .task(id: "\(String(describing: autoPlayInterval))-\(items.count)") {
            guard let interval = autoPlayInterval, items.count > 1, !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled else { return }
                // Never advance underneath an active drag.
                if dragTranslation == 0 { step(1) }
            }
        }
    }

    private func step(_ delta: Int) {
        guard !items.isEmpty else { return }
        index = (safeIndex + delta + items.count) % items.count
    }
}
