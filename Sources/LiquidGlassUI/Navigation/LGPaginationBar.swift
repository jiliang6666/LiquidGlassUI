import LiquidGlassCore
import SwiftUI

/// Docked or floating glass pagination bar with configurable page sizes.
public struct LGPaginationBar: View {
    public let page: Int
    public let pageCount: Int
    public let rangeText: String
    @Binding public var pageSize: Int
    public var pageSizeOptions: [Int]
    public var totalCount: Int?
    public var showsJumper: Bool
    public var simple: Bool
    public var navigationDisabled: Bool
    public var floating: Bool
    public var identifier: String
    public var tint: Color?
    public var cornerRadius: CGFloat?
    public var height: CGFloat?
    public let onPage: (Int) -> Void

    @State private var jumpText = ""
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        page: Int,
        pageCount: Int,
        rangeText: String,
        pageSize: Binding<Int>,
        pageSizeOptions: [Int] = LGDesignMetrics.Pagination.defaultOptions,
        totalCount: Int? = nil,
        showsJumper: Bool = false,
        simple: Bool = false,
        navigationDisabled: Bool = false,
        floating: Bool = false,
        identifier: String = "lg.pagination",
        tint: Color? = nil,
        cornerRadius: CGFloat? = nil,
        height: CGFloat? = nil,
        onPage: @escaping (Int) -> Void
    ) {
        self.page = page
        self.pageCount = pageCount
        self.rangeText = rangeText
        _pageSize = pageSize
        self.pageSizeOptions = pageSizeOptions
        self.totalCount = totalCount
        self.showsJumper = showsJumper
        self.simple = simple
        self.navigationDisabled = navigationDisabled
        self.floating = floating
        self.identifier = identifier
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.height = height
        self.onPage = onPage
    }

    private var totalPages: Int { max(1, pageCount) }
    private var currentPage: Int { min(max(1, page), totalPages) }
    private var usesGlassChrome: Bool {
        theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
    }

    /// Parses jumper input, accepting full-width digits and ignoring non-digit characters.
    static func parsePage(_ text: String) -> Int? {
        let halfWidth = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        let digits = halfWidth.filter { $0.isASCII && $0.isNumber }
        return digits.isEmpty ? nil : Int(digits.prefix(9))
    }

    private var visiblePages: [Int] {
        let start = max(1, min(currentPage - 2, totalPages - 4))
        return Array(start...min(totalPages, start + 4))
    }

    private var resolvedTint: Color? {
        tint ?? overrides.tint
    }

    private var explicitRadius: CGFloat? {
        (cornerRadius ?? overrides.cornerRadius).map { max(0, $0) }
    }

    private var resolvedControlHeight: CGFloat {
        overrides.resolvedControlHeight(explicit: height, fallback: max(24, config.scaledSpace(30)))
    }

    private var hasExplicitHeight: Bool {
        height != nil || overrides.controlHeight != nil
    }

    private var contentInsets: EdgeInsets {
        overrides.resolvedContentInsets(
            fallback: EdgeInsets(
                top: floating ? 14 : 9,
                leading: 20,
                bottom: floating ? 12 : 9,
                trailing: 20
            )
        )
    }

    public var body: some View {
        let jumperHeight: CGFloat = hasExplicitHeight ? max(22, resolvedControlHeight - 6) : 24
        let jumperRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: 6, config: config)
        HStack(spacing: 10) {
            Text(rangeText)
                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                .monospacedDigit()
                .foregroundStyle(usesGlassChrome ? Color.primary.opacity(0.78) : .secondary)
                .lineLimit(1)

            Spacer(minLength: 8)

            if totalPages > 1 {
                pageControlsGroup.disabled(navigationDisabled)
            }

            if showsJumper && totalPages > 1 && !simple {
                HStack(spacing: 4) {
                    Text(verbatim: LGStrings.text("lg.pagination.goTo", defaultValue: "跳至"))
                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                    TextField("\(currentPage)", text: $jumpText)
                        .textFieldStyle(.plain)
                        .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign).monospacedDigit())
                        .multilineTextAlignment(.center)
                        .frame(width: 40, height: jumperHeight)
                        .background {
                            if explicitRadius != nil {
                                RoundedRectangle(cornerRadius: jumperRadius, style: .continuous)
                                    .fill(
                                        usesGlassChrome
                                            ? (theme.isDark ? Color.white.opacity(0.08) : Color.white.opacity(0.36))
                                            : theme.windowBase.opacity(reduceTransparency ? 1 : (theme.isDark ? 0.24 : 0.42))
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: jumperRadius, style: .continuous)
                                            .strokeBorder(
                                                resolvedTint != nil
                                                    ? resolvedTint!.opacity(usesGlassChrome ? 0.36 : 0.50)
                                                    : (usesGlassChrome ? Color.white.opacity(theme.isDark ? 0.18 : 0.58) : theme.border.opacity(0.35)),
                                                lineWidth: config.borderWidth(0.6)
                                            )
                                    }
                            } else {
                                Color.clear.lgSubtleFill(radius: 6)
                            }
                        }
                        .onSubmit {
                            if let target = Self.parsePage(jumpText) {
                                let clamped = min(max(1, target), totalPages)
                                if clamped != currentPage { onPage(clamped) }
                            }
                            jumpText = ""
                        }
                    Text(verbatim: LGStrings.text("lg.pagination.pageUnit", defaultValue: "页"))
                        .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                }
                .disabled(navigationDisabled)
            }

            if !simple {
                pageSizeMenu
            }

            Text(totalCount.map { "\(currentPage)/\(totalPages) · \($0)" } ?? "\(currentPage) / \(totalPages)")
                .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                .monospacedDigit()
                .foregroundStyle(usesGlassChrome ? Color.primary.opacity(0.72) : .secondary)
                .frame(minWidth: 42, alignment: .trailing)
        }
        .padding(contentInsets)
        .frame(maxWidth: .infinity)
        .background { backdrop }
        .overlay(alignment: .top) {
            if !floating {
                Rectangle()
                    .fill(usesGlassChrome ? Color.white.opacity(theme.isDark ? 0.12 : 0.42) : theme.border)
                    .frame(height: config.borderWidth(0.5))
            }
        }
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var pageControlsGroup: some View {
        let firstLabel = LGStrings.text("lg.pagination.first", defaultValue: "第一页")
        let prevLabel = LGStrings.text("lg.pagination.previous", defaultValue: "上一页")
        let nextLabel = LGStrings.text("lg.pagination.next", defaultValue: "下一页")
        let lastLabel = LGStrings.text("lg.pagination.last", defaultValue: "最后一页")

        let controls = HStack(spacing: 4) {
            navButton(firstLabel, symbol: "backward.end", suffix: "first", target: 1)
                .disabled(navigationDisabled || currentPage <= 1)
            navButton(prevLabel, symbol: "chevron.left", suffix: "previous", target: currentPage - 1)
                .disabled(navigationDisabled || currentPage <= 1)

            if let first = visiblePages.first, first > 1 {
                pageNumberButton(1)
                if first == 3 {
                    pageNumberButton(2)
                } else if first > 3 {
                    Text("…")
                        .foregroundStyle(usesGlassChrome ? Color.primary.opacity(0.55) : .secondary)
                        .padding(.horizontal, 2)
                }
            }
            ForEach(visiblePages, id: \.self) { pageNumberButton($0) }
            if let last = visiblePages.last, last < totalPages {
                if last == totalPages - 2 {
                    pageNumberButton(totalPages - 1)
                } else if last < totalPages - 2 {
                    Text("…")
                        .foregroundStyle(usesGlassChrome ? Color.primary.opacity(0.55) : .secondary)
                        .padding(.horizontal, 2)
                }
                pageNumberButton(totalPages)
            }

            navButton(nextLabel, symbol: "chevron.right", suffix: "next", target: currentPage + 1)
                .disabled(navigationDisabled || currentPage >= totalPages)
            navButton(lastLabel, symbol: "forward.end", suffix: "last", target: totalPages)
                .disabled(navigationDisabled || currentPage >= totalPages)
        }
        .foregroundStyle(Color.primary.opacity(0.86))
        .padding(.horizontal, 6)
        .padding(.vertical, 2)

        if let r = explicitRadius {
            let shell = RoundedRectangle(cornerRadius: r, style: .continuous)
            if usesGlassChrome {
                controls.lgFloatingGlass(in: shell, tone: .chrome)
            } else {
                controls
                    .background(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.92), in: shell)
                    .overlay { shell.strokeBorder(theme.border, lineWidth: config.borderWidth(0.6)) }
            }
        } else if usesGlassChrome {
            controls.lgFloatingGlass(in: Capsule(), tone: .chrome)
        } else {
            controls
                .background(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.92), in: Capsule())
                .overlay { Capsule().strokeBorder(theme.border, lineWidth: config.borderWidth(0.6)) }
        }
    }

    private var pageSizeMenu: some View {
        let menuTitle = LGStrings.text("lg.pagination.pageSize", defaultValue: "每页数量")
        return Menu {
            Section(menuTitle) {
                ForEach(pageSizeOptions, id: \.self) { value in
                    let optionLabel = LGStrings.formatted("lg.pagination.pageSizeFormat", defaultValue: "每页 %lld 项", value)
                    Button {
                        pageSize = value
                    } label: {
                        if pageSize == value {
                            Label(optionLabel, systemImage: "checkmark")
                        } else {
                            Text(optionLabel)
                        }
                    }
                }
            }
        } label: {
            let currentLabel = LGStrings.formatted("lg.pagination.pageSizeFormat", defaultValue: "每页 %lld 项", pageSize)
            HStack(spacing: 6) {
                Text(currentLabel)
                    .font(.system(size: config.scaledFont(11), weight: .medium, design: config.fontDesign))
                    .monospacedDigit()
                    .foregroundStyle(Color.primary.opacity(0.86))
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.primary.opacity(0.65))
            }
            .padding(.horizontal, 12)
            .frame(height: hasExplicitHeight ? resolvedControlHeight : 30)
            .contentShape(Rectangle())
            .background {
                if let r = explicitRadius {
                    let shell = RoundedRectangle(cornerRadius: r, style: .continuous)
                    if usesGlassChrome {
                        shell.fill(Color.clear).lgFloatingGlass(in: shell, tone: .chrome)
                    } else {
                        shell
                            .fill(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.92))
                            .overlay { shell.strokeBorder(theme.border, lineWidth: config.borderWidth(0.6)) }
                    }
                } else if usesGlassChrome {
                    Capsule().fill(Color.clear).lgFloatingGlass(in: Capsule(), tone: .chrome)
                } else {
                    Capsule()
                        .fill(reduceTransparency ? theme.windowBase : theme.windowBase.opacity(0.92))
                        .overlay { Capsule().strokeBorder(theme.border, lineWidth: config.borderWidth(0.6)) }
                }
            }
        }
        #if os(macOS)
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        #endif
        .lgMenuTrigger(cornerRadius: explicitRadius ?? LG.Radius.lg)
        .fixedSize()
        .accessibilityLabel(menuTitle)
        .accessibilityIdentifier("\(identifier).pageSize")
    }

    @ViewBuilder
    private var backdrop: some View {
        if floating {
            let midOpacity: Double = usesGlassChrome ? 0.18 : (reduceTransparency ? 0.94 : 0.78)
            let endOpacity: Double = usesGlassChrome ? 0.42 : (reduceTransparency ? 1.0 : 0.94)
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: theme.windowBase.opacity(midOpacity), location: 0.45),
                    .init(color: theme.windowBase.opacity(endOpacity), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        } else {
            theme.windowBase.opacity(0.96)
        }
    }

    private func pageNumberButton(_ value: Int) -> some View {
        let selected = value == currentPage
        let label = LGStrings.formatted("lg.pagination.pageFormat", defaultValue: "第 %lld 页", value)
        let activeTint = resolvedTint
        let pillRadius = explicitRadius.map { max(0, $0 - 2) } ?? LG.Radius.sm
        return LGFocusButton(
            cornerRadius: pillRadius,
            accessibilityText: label,
            selected: selected,
            chrome: LGFocusChrome(selected: selected && activeTint == nil, cornerRadius: pillRadius),
            scalesCornerRadius: explicitRadius == nil,
            action: { onPage(value) }
        ) { _ in
            Text("\(value)")
                .font(.system(size: config.scaledFont(11), weight: selected ? .semibold : .medium, design: config.fontDesign))
                .foregroundStyle(selected ? (activeTint ?? .primary) : .primary)
                .monospacedDigit()
                .frame(minWidth: 24, minHeight: 24)
                .background {
                    if selected, let activeTint {
                        RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                            .fill(activeTint.opacity(theme.isDark ? 0.24 : 0.14))
                            .overlay {
                                RoundedRectangle(cornerRadius: pillRadius, style: .continuous)
                                    .strokeBorder(activeTint.opacity(theme.isDark ? 0.42 : 0.28), lineWidth: config.borderWidth(0.75))
                            }
                    }
                }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("\(identifier).page.\(value)")
    }

    private func navButton(_ label: String, symbol: String, suffix: String, target: Int) -> some View {
        LGFocusButton(
            accessibilityText: label,
            chrome: LGFocusChrome(),
            action: { onPage(min(max(1, target), totalPages)) }
        ) { _ in
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
        }
        .accessibilityIdentifier("\(identifier).\(suffix)")
        .lgTooltip(label)
    }
}
