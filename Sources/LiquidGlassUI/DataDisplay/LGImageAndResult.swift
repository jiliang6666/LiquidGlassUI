import LiquidGlassCore
import SwiftUI

/// Glass async image view with skeleton loading placeholder and error retry fallback.
public struct LGImage: View {
    public let url: URL?
    public var contentMode: ContentMode
    public var cornerRadius: CGFloat

    @State private var reloadToken = UUID()
    @Environment(\.lgThemeTokens) private var theme

    public init(url: URL?, contentMode: ContentMode = .fill, cornerRadius: CGFloat = LG.Radius.md) {
        self.url = url
        self.contentMode = contentMode
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: LG.Motion.content)) { phase in
            switch phase {
            case .empty:
                LGSkeleton(cornerRadius: cornerRadius, height: 120)
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            case .failure:
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(.secondary)
                    LGPillButton(LGStrings.text("lg.common.retry", defaultValue: "重试"), systemImage: "arrow.clockwise", tone: .neutral) {
                        reloadToken = UUID()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .lgSubtleFill(radius: cornerRadius)
            @unknown default:
                EmptyView()
            }
        }
        .id(reloadToken)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Full status result card/page.
public struct LGResult<Actions: View>: View {
    public let tone: LGStatusTone
    public let title: String
    public var subtitle: String?
    @ViewBuilder public var actions: () -> Actions

    @Environment(\.lgThemeTokens) private var theme

    public init(
        tone: LGStatusTone,
        title: String,
        subtitle: String? = nil,
        @ViewBuilder actions: @escaping () -> Actions = { EmptyView() }
    ) {
        self.tone = tone
        self.title = title
        self.subtitle = subtitle
        self.actions = actions
    }

    public var body: some View {
        let color = theme.statusColor(for: tone)
        VStack(spacing: LG.Space.md) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [color.opacity(0.28), color.opacity(0.02)], center: .center, startRadius: 0, endRadius: 48))
                    .frame(width: 92, height: 92)
                Image(systemName: tone.lgSymbolName)
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(color)
            }
            Text(title).font(LG.Font.title)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(LG.Font.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
            }
            HStack(spacing: LG.Space.sm) {
                actions()
            }
            .padding(.top, LG.Space.xs)
        }
        .padding(LG.Space.xl)
        .frame(maxWidth: .infinity)
        .lgCard()
    }
}

public struct LGTourStep: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let description: String

    public init(id: String = UUID().uuidString, title: String, description: String) {
        self.id = id
        self.title = title
        self.description = description
    }
}

/// Interactive step-by-step coachmark overlay (`Tour`).
public struct LGTourOverlay: View {
    @Binding public var isPresented: Bool
    public let steps: [LGTourStep]
    @State private var currentIndex = 0
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(isPresented: Binding<Bool>, steps: [LGTourStep]) {
        _isPresented = isPresented
        self.steps = steps
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var modalAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.drawerCurve(overrides.scaledDuration(0.22))
    }

    public var body: some View {
        ZStack {
            if isPresented, !steps.isEmpty {
                let safeIndex = min(currentIndex, steps.count - 1)
                let step = steps[safeIndex]
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .onTapGesture {}
                    .transition(.opacity)

                VStack(alignment: .leading, spacing: LG.Space.md) {
                    HStack {
                        LGStatusChip(text: "\(safeIndex + 1) / \(steps.count)", tint: theme.accent, compact: true)
                        Spacer()
                        LGIconButton(systemImage: "xmark", label: LGStrings.text("lg.tour.skip", defaultValue: "跳过引导"), tooltip: "", size: 22) {
                            isPresented = false
                            currentIndex = 0
                        }
                    }
                    Text(step.title).font(LG.Font.title)
                    Text(step.description).font(LG.Font.body).foregroundStyle(.secondary)
                    HStack {
                        if safeIndex > 0 {
                            LGPillButton(LGStrings.text("lg.tour.previous", defaultValue: "上一步"), tone: .neutral) {
                                withAnimation(modalAnimation) { currentIndex -= 1 }
                            }
                        }
                        Spacer()
                        if safeIndex < steps.count - 1 {
                            LGPillButton(LGStrings.text("lg.tour.next", defaultValue: "下一步"), tone: .accent) {
                                withAnimation(modalAnimation) { currentIndex += 1 }
                            }
                        } else {
                            LGPillButton(LGStrings.text("lg.tour.done", defaultValue: "完成"), tone: .positive) {
                                isPresented = false
                                currentIndex = 0
                            }
                        }
                    }
                }
                .padding(LG.Space.lg)
                .frame(maxWidth: 360)
                .lgPopoverGlass(radius: LG.Radius.xl)
                .transition(allowsMotion ? .scale(scale: 0.94).combined(with: .opacity) : .opacity)
            }
        }
        .allowsHitTesting(isPresented)
        .animation(modalAnimation, value: isPresented)
    }
}

/// Fullscreen glass lightbox viewer supporting zoom, drag-to-pan, 90° rotation, prev/next navigation,
/// and keyboard shortcuts on macOS.
public struct LGImageLightbox: View {
    public let urls: [URL]
    @Binding public var isPresented: Bool
    @Binding public var currentIndex: Int

    @State private var scale: CGFloat = 1.0
    @State private var rotationDegrees: Double = 0
    @State private var panOffset: CGSize = .zero
    @State private var dragStartOffset: CGSize = .zero
    @FocusState private var isFocused: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(urls: [URL], isPresented: Binding<Bool>, currentIndex: Binding<Int>) {
        self.urls = urls
        _isPresented = isPresented
        _currentIndex = currentIndex
    }

    private var allowsMotion: Bool {
        !reduceMotion && config.motion != .instant && overrides.resolvedAnimationScale() > 0
    }

    private var modalAnimation: Animation? {
        guard allowsMotion else { return nil }
        return LGMotion.drawerCurve(overrides.scaledDuration(0.22))
    }

    private var safeIndex: Int {
        guard !urls.isEmpty else { return 0 }
        return min(max(0, currentIndex), urls.count - 1)
    }

    private func resetTransform() {
        scale = 1.0
        rotationDegrees = 0
        panOffset = .zero
        dragStartOffset = .zero
    }

    private func go(delta: Int) {
        guard urls.count > 1 else { return }
        let next = (safeIndex + delta + urls.count) % urls.count
        withAnimation(allowsMotion ? LG.Motion.content : nil) {
            currentIndex = next
            resetTransform()
        }
    }

    public var body: some View {
        ZStack {
            if isPresented, !urls.isEmpty {
                ZStack {
                    Color.black.opacity(0.76)
                        .ignoresSafeArea()
                        .onTapGesture {
                            isPresented = false
                            resetTransform()
                        }

                    AsyncImage(url: urls[safeIndex]) { phase in
                        switch phase {
                        case .empty:
                            LGProgressRing(progress: nil, size: 32, lineWidth: 2.5, label: LGStrings.text("lg.image.loading", defaultValue: "加载图片"))
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .scaleEffect(scale)
                                .rotationEffect(.degrees(rotationDegrees))
                                .offset(panOffset)
                                .gesture(
                                    DragGesture(minimumDistance: 4, coordinateSpace: .global)
                                        .onChanged { value in
                                            panOffset = CGSize(
                                                width: dragStartOffset.width + value.translation.width,
                                                height: dragStartOffset.height + value.translation.height
                                            )
                                        }
                                        .onEnded { _ in dragStartOffset = panOffset }
                                )
                                .onTapGesture(count: 2) {
                                    withAnimation(allowsMotion ? LG.Motion.panel : nil) {
                                        if abs(scale - 1.0) < 0.05 {
                                            scale = 2.0
                                        } else {
                                            resetTransform()
                                        }
                                    }
                                }
                        case .failure:
                            VStack(spacing: LG.Space.sm) {
                                Image(systemName: "photo.badge.exclamationmark")
                                    .font(.system(size: 36, weight: .light))
                                    .foregroundStyle(.white.opacity(0.72))
                                Text(LGStrings.text("lg.image.failed", defaultValue: "图片加载失败"))
                                    .font(LG.Font.callout)
                                    .foregroundStyle(.white.opacity(0.72))
                            }
                        @unknown default:
                            EmptyView()
                        }
                    }
                    .padding(56)

                    // Top HUD
                    VStack {
                        HStack {
                            if urls.count > 1 {
                                Text("\(safeIndex + 1) / \(urls.count)")
                                    .font(LG.Font.callout.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .lgFloatingGlass(in: Capsule(), tone: .chrome)
                            }
                            Spacer()
                            LGIconButton(systemImage: "xmark", label: LGStrings.text("lg.lightbox.close", defaultValue: "关闭预览"), tooltip: "", tint: .white, size: 32) {
                                isPresented = false
                                resetTransform()
                            }
                            .lgFloatingGlass(in: Circle(), tone: .chrome)
                        }
                        .padding(LG.Space.lg)
                        Spacer()

                        // Bottom control pill
                        HStack(spacing: LG.Space.xs) {
                            LGIconButton(systemImage: "minus.magnifyingglass", label: LGStrings.text("lg.lightbox.zoomOut", defaultValue: "缩小"), tooltip: "", tint: .white, size: 30) {
                                withAnimation(allowsMotion ? LG.Motion.hover : nil) { scale = max(0.5, scale - 0.25) }
                            }
                            Text("\(Int((scale * 100).rounded()))%")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(width: 44)
                            LGIconButton(systemImage: "plus.magnifyingglass", label: LGStrings.text("lg.lightbox.zoomIn", defaultValue: "放大"), tooltip: "", tint: .white, size: 30) {
                                withAnimation(allowsMotion ? LG.Motion.hover : nil) { scale = min(4.0, scale + 0.25) }
                            }
                            LGSoftVerticalDivider().frame(height: 16).padding(.horizontal, 2)
                            LGIconButton(systemImage: "rotate.left", label: LGStrings.text("lg.lightbox.rotateLeft", defaultValue: "向左旋转"), tooltip: "", tint: .white, size: 30) {
                                withAnimation(allowsMotion ? LG.Motion.hover : nil) { rotationDegrees -= 90 }
                            }
                            LGIconButton(systemImage: "rotate.right", label: LGStrings.text("lg.lightbox.rotateRight", defaultValue: "向右旋转"), tooltip: "", tint: .white, size: 30) {
                                withAnimation(allowsMotion ? LG.Motion.hover : nil) { rotationDegrees += 90 }
                            }
                            LGIconButton(systemImage: "arrow.counterclockwise", label: LGStrings.text("lg.lightbox.reset", defaultValue: "重置视图"), tooltip: "", tint: .white, size: 30) {
                                withAnimation(allowsMotion ? LG.Motion.hover : nil) { resetTransform() }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .lgFloatingGlass(in: Capsule(), tone: .chrome)
                        .padding(.bottom, LG.Space.xl)
                    }

                    if urls.count > 1 {
                        HStack {
                            LGIconButton(systemImage: "chevron.left", label: LGStrings.text("lg.carousel.previous", defaultValue: "上一张"), tooltip: "", tint: .white, size: 38) {
                                go(delta: -1)
                            }
                            .lgFloatingGlass(in: Circle(), tone: .chrome)
                            Spacer()
                            LGIconButton(systemImage: "chevron.right", label: LGStrings.text("lg.carousel.next", defaultValue: "下一张"), tooltip: "", tint: .white, size: 38) {
                                go(delta: 1)
                            }
                            .lgFloatingGlass(in: Circle(), tone: .chrome)
                        }
                        .padding(.horizontal, LG.Space.lg)
                    }
                }
                #if os(macOS)
                .focusable()
                .focused($isFocused)
                .focusEffectDisabled()
                .onAppear { isFocused = true }
                .onExitCommand {
                    isPresented = false
                    resetTransform()
                }
                .onKeyPress(.leftArrow) {
                    go(delta: -1)
                    return .handled
                }
                .onKeyPress(.rightArrow) {
                    go(delta: 1)
                    return .handled
                }
                #endif
                .transition(allowsMotion ? .scale(scale: 0.96).combined(with: .opacity) : .opacity)
                .onChange(of: currentIndex) { _, _ in
                    resetTransform()
                }
            }
        }
        .allowsHitTesting(isPresented)
        .zIndex(LGLayer.modal + 50)
        .animation(modalAnimation, value: isPresented)
    }
}
