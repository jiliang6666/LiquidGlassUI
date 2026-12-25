import LiquidGlassCore
import SwiftUI
import UniformTypeIdentifiers

/// Node model for `LGCascader` and `LGTree`.
public struct LGTreeNode: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var systemImage: String?
    public var children: [LGTreeNode]

    public var isLeaf: Bool { children.isEmpty }

    public init(id: String, title: String, systemImage: String? = nil, children: [LGTreeNode] = []) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.children = children
    }
}

/// Multi-column cascading hierarchical selector (`Cascader`).
public struct LGCascader: View {
    public let nodes: [LGTreeNode]
    @Binding public var selectedPath: [String]
    public var placeholder: String?
    public var tint: Color?
    public var height: CGFloat?
    public var minWidth: CGFloat?
    public var cornerRadius: CGFloat?
    public var columnWidth: CGFloat?

    @State private var isOpen = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        nodes: [LGTreeNode],
        selectedPath: Binding<[String]>,
        placeholder: String? = nil,
        tint: Color? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        columnWidth: CGFloat? = nil
    ) {
        self.nodes = nodes
        _selectedPath = selectedPath
        self.placeholder = placeholder
        self.tint = tint
        self.height = height
        self.minWidth = minWidth
        self.cornerRadius = cornerRadius
        self.columnWidth = columnWidth
    }

    private var displayText: String {
        var titles: [String] = []
        var level = nodes
        for id in selectedPath {
            guard let found = level.first(where: { $0.id == id }) else { break }
            titles.append(found.title)
            level = found.children
        }
        return titles.isEmpty ? (placeholder ?? LGStrings.text("lg.cascader.placeholder", defaultValue: "请选择分类路径")) : titles.joined(separator: " / ")
    }

    private var columns: [[LGTreeNode]] {
        var result: [[LGTreeNode]] = [nodes]
        var level = nodes
        for id in selectedPath {
            guard let found = level.first(where: { $0.id == id }), !found.children.isEmpty else { break }
            result.append(found.children)
            level = found.children
        }
        return result
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: config.scaledSpace(LG.Layout.controlHeight))
        let resolvedMinWidth = minWidth.flatMap { $0.isFinite ? max(80, $0) : nil } ?? 180
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let resolvedColumnWidth = columnWidth.flatMap { $0.isFinite ? max(96, $0) : nil } ?? config.scaledSpace(148)
        let itemRadius = config.scaledRadius(6)

        LGFocusButton(cornerRadius: effectiveRadius, accessibilityText: displayText, interaction: .row, liftsOnHover: false, scalesCornerRadius: false) {
            isOpen.toggle()
        } label: { _ in
            HStack {
                Text(displayText)
                    .font(LG.Font.callout)
                    .foregroundStyle(selectedPath.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                Spacer(minLength: LG.Space.sm)
                Image(systemName: "chevron.right.circle")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, config.scaledSpace(11))
            .frame(minWidth: resolvedMinWidth, minHeight: resolvedHeight)
            .lgControlSurface(active: isOpen, cornerRadius: LG.Radius.sm, cornerRadiusOverride: cornerRadius, tint: resolvedTint)
        }
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(columns.enumerated()), id: \.offset) { colIndex, items in
                    if colIndex > 0 { LGSoftVerticalDivider() }
                    ScrollView(.vertical) {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(items) { node in
                                let selected = colIndex < selectedPath.count && selectedPath[colIndex] == node.id
                                LGFocusButton(cornerRadius: itemRadius, interaction: .row, liftsOnHover: false, scalesCornerRadius: false) {
                                    var next = Array(selectedPath.prefix(colIndex))
                                    next.append(node.id)
                                    selectedPath = next
                                    if node.isLeaf { isOpen = false }
                                } label: { hovered in
                                    let itemFill = resolvedTint.map {
                                        selected ? $0.opacity(0.16) : (hovered ? $0.opacity(0.09) : .clear)
                                    } ?? (selected ? theme.selectionFill : (hovered ? theme.selectionFill.opacity(0.58) : .clear))
                                    HStack {
                                        Text(node.title).font(LG.Font.callout.weight(selected ? .semibold : .regular))
                                        Spacer(minLength: 10)
                                        if !node.isLeaf {
                                            Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(itemFill, in: RoundedRectangle(cornerRadius: itemRadius, style: .continuous))
                                    .contentShape(Rectangle())
                                }
                            }
                        }
                        .padding(6)
                    }
                    .frame(width: resolvedColumnWidth)
                    .frame(maxHeight: 240)
                }
            }
            .lgPopoverBody()
        }
    }
}

/// Dual-list transfer component moving items cleanly between source and target collections.
public struct LGTransferItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

public struct LGTransfer: View {
    public let allItems: [LGTransferItem]
    @Binding public var targetIDs: Set<String>
    public var sourceTitle: String?
    public var targetTitle: String?
    public var tint: Color?
    public var listHeight: CGFloat?
    public var cornerRadius: CGFloat?

    @State private var selectedSource: Set<String> = []
    @State private var selectedTarget: Set<String> = []
    @State private var sourceQuery = ""
    @State private var targetQuery = ""
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(
        allItems: [LGTransferItem],
        targetIDs: Binding<Set<String>>,
        sourceTitle: String? = nil,
        targetTitle: String? = nil,
        tint: Color? = nil,
        listHeight: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.allItems = allItems
        _targetIDs = targetIDs
        self.sourceTitle = sourceTitle
        self.targetTitle = targetTitle
        self.tint = tint
        self.listHeight = listHeight
        self.cornerRadius = cornerRadius
    }

    private var sourceItems: [LGTransferItem] {
        allItems.filter { !targetIDs.contains($0.id) && (sourceQuery.isEmpty || $0.title.localizedCaseInsensitiveContains(sourceQuery)) }
    }

    private var targetItems: [LGTransferItem] {
        allItems.filter { targetIDs.contains($0.id) && (targetQuery.isEmpty || $0.title.localizedCaseInsensitiveContains(targetQuery)) }
    }

    public var body: some View {
        let currentSource = sourceItems
        let currentTarget = targetItems
        let hasMovableSource = currentSource.contains { selectedSource.contains($0.id) }
        let hasMovableTarget = currentTarget.contains { selectedTarget.contains($0.id) }
        let resolvedTint = tint ?? overrides.tint
        let resolvedListHeight = listHeight.flatMap { $0.isFinite ? max(60, $0) : nil } ?? config.scaledSpace(150)

        HStack(spacing: LG.Space.md) {
            listPane(title: sourceTitle ?? LGStrings.text("lg.transfer.available", defaultValue: "可选"), items: currentSource, query: $sourceQuery, selection: $selectedSource, resolvedTint: resolvedTint, listHeight: resolvedListHeight)
            VStack(spacing: LG.Space.sm) {
                LGIconButton(systemImage: "chevron.right", label: LGStrings.text("lg.transfer.moveRight", defaultValue: "移入右侧"), tint: resolvedTint, size: 30) {
                    let movable = selectedSource.intersection(Set(currentSource.map(\.id)))
                    targetIDs.formUnion(movable)
                    selectedSource.subtract(movable)
                }
                .disabled(!hasMovableSource)
                LGIconButton(systemImage: "chevron.left", label: LGStrings.text("lg.transfer.moveLeft", defaultValue: "移回左侧"), tint: resolvedTint, size: 30) {
                    let movable = selectedTarget.intersection(Set(currentTarget.map(\.id)))
                    targetIDs.subtract(movable)
                    selectedTarget.subtract(movable)
                }
                .disabled(!hasMovableTarget)
            }
            listPane(title: targetTitle ?? LGStrings.text("lg.transfer.selected", defaultValue: "已选"), items: currentTarget, query: $targetQuery, selection: $selectedTarget, resolvedTint: resolvedTint, listHeight: resolvedListHeight)
        }
    }

    @ViewBuilder
    private func paneBackground(tint resolvedTint: Color?) -> some View {
        let hasRadiusOverride = cornerRadius != nil || overrides.cornerRadius != nil
        if hasRadiusOverride {
            let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.md, config: config)
            let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            let isDark = scheme == .dark
            if usesGlass {
                shape
                    .fill(isDark ? Color.white.opacity(0.045) : Color.white.opacity(0.14))
                    .overlay {
                        if let resolvedTint {
                            shape.fill(resolvedTint.opacity(isDark ? 0.14 : 0.09))
                        }
                    }
                    .overlay {
                        shape.strokeBorder(
                            isDark
                                ? LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [.white.opacity(0.55), .black.opacity(0.08)], startPoint: .top, endPoint: .bottom),
                            lineWidth: config.borderWidth(0.65)
                        )
                        .allowsHitTesting(false)
                    }
            } else {
                shape
                    .fill(theme.cardTint.opacity(reduceTransparency ? 1 : (isDark ? 0.78 : 0.88)))
                    .overlay {
                        if let resolvedTint {
                            shape.fill(resolvedTint.opacity(isDark ? 0.13 : 0.08))
                        }
                    }
                    .overlay {
                        shape.strokeBorder(
                            isDark
                                ? LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [.black.opacity(0.10), .black.opacity(0.025)], startPoint: .top, endPoint: .bottom),
                            lineWidth: config.borderWidth(0.5)
                        )
                        .opacity(0.45)
                        .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity((isDark ? 0.20 : 0.08) * config.shadowIntensity), radius: 6, y: 2)
            }
        } else {
            Color.clear.lgPanelGlass(radius: LG.Radius.md, tint: resolvedTint)
        }
    }

    private func listPane(
        title: String,
        items: [LGTransferItem],
        query: Binding<String>,
        selection: Binding<Set<String>>,
        resolvedTint: Color?,
        listHeight: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack {
                Text(title).font(LG.Font.callout.weight(.semibold))
                Spacer()
                LGBadge(count: items.count, style: .soft)
            }
            LGSearchField(placeholder: LGStrings.text("lg.common.filter", defaultValue: "筛选…"), text: query, style: .compact)
                .lgOverrides(LGComponentOverrides(tint: resolvedTint))
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(items) { item in
                        let checked = selection.wrappedValue.contains(item.id)
                        HStack(spacing: LG.Space.sm) {
                            LGCheckboxTrack(isOn: checked, tint: resolvedTint)
                            Text(item.title).font(LG.Font.callout).lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if checked {
                                selection.wrappedValue.remove(item.id)
                            } else {
                                selection.wrappedValue.insert(item.id)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAddTraits(checked ? .isSelected : [])
                    }
                }
            }
            .scrollDisabled(CGFloat(items.count) * 28 <= listHeight)
            .frame(height: listHeight)
        }
        .padding(LG.Space.md)
        .background { paneBackground(tint: resolvedTint) }
    }
}

public struct LGUploadFileItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let name: String
    public var progress: Double
    public var status: LGStatusTone
    public init(id: UUID = UUID(), name: String, progress: Double = 1.0, status: LGStatusTone = .success) {
        self.id = id
        self.name = name
        self.progress = progress
        self.status = status
    }
}

/// Dashed glass drag-and-drop file upload zone with active hover glow and file list.
public struct LGUploadDropzone: View {
    public var title: String?
    public var subtitle: String?
    public var files: [LGUploadFileItem]
    public var onDropURLs: ([URL]) -> Void
    public var onRemoveFile: ((LGUploadFileItem) -> Void)?
    public var tint: Color?
    public var minHeight: CGFloat?
    public var cornerRadius: CGFloat?

    @State private var isTargeted = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        title: String? = nil,
        subtitle: String? = nil,
        files: [LGUploadFileItem] = [],
        onDropURLs: @escaping ([URL]) -> Void,
        onRemoveFile: ((LGUploadFileItem) -> Void)? = nil,
        tint: Color? = nil,
        minHeight: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.files = files
        self.onDropURLs = onDropURLs
        self.onRemoveFile = onRemoveFile
        self.tint = tint
        self.minHeight = minHeight
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let overrideTint = tint ?? overrides.tint
        let resolvedTint = overrideTint ?? theme.accent
        let resolvedMinHeight = minHeight.flatMap { $0.isFinite ? max(48, $0) : nil }
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.md, config: config)
        let dropShape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            VStack(spacing: LG.Space.sm) {
                Image(systemName: isTargeted ? "arrow.down.doc.fill" : "tray.and.arrow.up")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(isTargeted ? resolvedTint : .secondary)
                Text(title ?? LGStrings.text("lg.upload.title", defaultValue: "拖入文件至此上传")).font(LG.Font.body.weight(.medium))
                Text(subtitle ?? LGStrings.text("lg.upload.subtitle", defaultValue: "支持多文件拖放，松开自动开始处理")).font(LG.Font.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, LG.Space.xl)
            .frame(maxWidth: .infinity, minHeight: resolvedMinHeight)
            .background {
                let usesGlass = theme.usesDynamicGlass(reduceTransparency: false)
                dropShape
                    .fill(
                        isTargeted
                            ? resolvedTint.opacity(0.10)
                            : (usesGlass ? Color.white.opacity(theme.isDark ? 0.05 : 0.22) : Color.primary.opacity(0.02))
                    )
                    .overlay {
                        dropShape
                            .strokeBorder(
                                isTargeted
                                    ? resolvedTint.opacity(usesGlass ? 0.65 : 1)
                                    : (usesGlass ? Color.white.opacity(theme.isDark ? 0.24 : 0.58) : theme.border.opacity(0.75)),
                                style: StrokeStyle(lineWidth: config.borderWidth(isTargeted ? 1.4 : 1.0), dash: [6, 4])
                            )
                    }
            }
            .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted) { providers in
                let group = DispatchGroup()
                final class URLCollector: @unchecked Sendable {
                    let lock = NSLock()
                    var urls: [URL] = []
                    func append(_ url: URL) {
                        lock.lock()
                        urls.append(url)
                        lock.unlock()
                    }
                }
                let collector = URLCollector()
                for provider in providers {
                    group.enter()
                    _ = provider.loadObject(ofClass: URL.self) { url, _ in
                        if let url { collector.append(url) }
                        group.leave()
                    }
                }
                group.notify(queue: .main) {
                    onDropURLs(collector.urls)
                }
                return !providers.isEmpty
            }

            if !files.isEmpty {
                VStack(spacing: LG.Space.xs) {
                    ForEach(files) { file in
                        HStack(spacing: LG.Space.sm) {
                            Image(systemName: "doc").foregroundStyle(theme.statusColor(for: file.status))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(file.name).font(LG.Font.caption.weight(.medium)).lineLimit(1)
                                if file.progress < 1 {
                                    LGGradientProgressBar(fraction: file.progress, height: 4, glow: false, tint: overrideTint)
                                }
                            }
                            Spacer()
                            if let onRemoveFile {
                                LGIconButton(systemImage: "xmark", label: LGStrings.text("lg.upload.remove", defaultValue: "移除文件"), tooltip: "", size: 20) {
                                    onRemoveFile(file)
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .lgSubtleFill(radius: LG.Radius.sm)
                    }
                }
            }
        }
    }
}

/// Dropdown hierarchical tree selector (`TreeSelect`) supporting single- or multi-selection,
/// live search filtering, and one-click clear.
public struct LGTreeSelect: View {
    public let nodes: [LGTreeNode]
    @Binding public var selectedID: String?
    public var multiSelect: Bool
    @Binding public var selectedIDs: Set<String>
    public var placeholder: String?
    public var isClearable: Bool
    public var tint: Color?
    public var height: CGFloat?
    public var minWidth: CGFloat?
    public var cornerRadius: CGFloat?
    public var popoverWidth: CGFloat?
    public var maxPopoverHeight: CGFloat?

    @State private var isOpen = false
    @State private var query = ""
    @State private var expandedIDs: Set<String> = []
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        nodes: [LGTreeNode],
        selectedID: Binding<String?>,
        placeholder: String? = nil,
        isClearable: Bool = true,
        tint: Color? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        popoverWidth: CGFloat? = nil,
        maxPopoverHeight: CGFloat? = nil
    ) {
        self.nodes = nodes
        _selectedID = selectedID
        self.multiSelect = false
        _selectedIDs = .constant([])
        self.placeholder = placeholder
        self.isClearable = isClearable
        self.tint = tint
        self.height = height
        self.minWidth = minWidth
        self.cornerRadius = cornerRadius
        self.popoverWidth = popoverWidth
        self.maxPopoverHeight = maxPopoverHeight
    }

    public init(
        nodes: [LGTreeNode],
        selectedIDs: Binding<Set<String>>,
        placeholder: String? = nil,
        isClearable: Bool = true,
        tint: Color? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        popoverWidth: CGFloat? = nil,
        maxPopoverHeight: CGFloat? = nil
    ) {
        self.nodes = nodes
        _selectedID = .constant(nil)
        self.multiSelect = true
        _selectedIDs = selectedIDs
        self.placeholder = placeholder
        self.isClearable = isClearable
        self.tint = tint
        self.height = height
        self.minWidth = minWidth
        self.cornerRadius = cornerRadius
        self.popoverWidth = popoverWidth
        self.maxPopoverHeight = maxPopoverHeight
    }

    private func findTitle(id: String, in list: [LGTreeNode]) -> String? {
        for node in list {
            if node.id == id { return node.title }
            if let nested = findTitle(id: id, in: node.children) { return nested }
        }
        return nil
    }

    private func filteredNodes(_ list: [LGTreeNode]) -> [LGTreeNode] {
        guard !query.isEmpty else { return list }
        return list.compactMap { node in
            let matchesSelf = node.title.localizedCaseInsensitiveContains(query)
            let filteredChildren = filteredNodes(node.children)
            if matchesSelf || !filteredChildren.isEmpty {
                return LGTreeNode(
                    id: node.id,
                    title: node.title,
                    systemImage: node.systemImage,
                    children: filteredChildren
                )
            }
            return nil
        }
    }

    private func collectAllIDs(_ list: [LGTreeNode]) -> Set<String> {
        var ids = Set<String>()
        for node in list where !node.isLeaf {
            ids.insert(node.id)
            ids.formUnion(collectAllIDs(node.children))
        }
        return ids
    }

    private func collectSelectedTitles(in list: [LGTreeNode], into titles: inout [String]) {
        for node in list {
            if selectedIDs.contains(node.id) {
                titles.append(node.title)
            }
            if !node.children.isEmpty {
                collectSelectedTitles(in: node.children, into: &titles)
            }
        }
    }

    private var summaryText: String {
        if multiSelect {
            var titles: [String] = []
            if !selectedIDs.isEmpty {
                collectSelectedTitles(in: nodes, into: &titles)
            }
            if titles.isEmpty { return placeholder ?? LGStrings.text("lg.treeSelect.placeholderMulti", defaultValue: "请选择一个或多个节点") }
            return titles.count <= 2 ? titles.joined(separator: ", ") : "\(titles[0]) +\(titles.count - 1)"
        }
        if let selectedID, let title = findTitle(id: selectedID, in: nodes) {
            return title
        }
        return placeholder ?? LGStrings.text("lg.treeSelect.placeholder", defaultValue: "请选择节点")
    }

    private var hasValue: Bool {
        multiSelect ? !selectedIDs.isEmpty : selectedID != nil
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: config.scaledSpace(LG.Layout.controlHeight))
        let resolvedMinWidth = minWidth.flatMap { $0.isFinite ? max(80, $0) : nil } ?? 190
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let resolvedPopoverWidth = popoverWidth.flatMap { $0.isFinite ? max(160, $0) : nil } ?? config.scaledSpace(260)
        let resolvedMaxPopoverHeight = maxPopoverHeight.flatMap { $0.isFinite ? max(80, $0) : nil } ?? config.scaledSpace(240)

        HStack(spacing: 0) {
            LGFocusButton(cornerRadius: effectiveRadius, accessibilityText: summaryText, interaction: .row, liftsOnHover: false, scalesCornerRadius: false) {
                isOpen.toggle()
            } label: { _ in
                HStack(spacing: LG.Space.xs) {
                    Image(systemName: "list.bullet.indent")
                        .font(.system(size: 11.5))
                        .foregroundStyle(resolvedTint ?? theme.icon)
                    Text(summaryText)
                        .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                        .foregroundStyle(hasValue ? .primary : .secondary)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    if isClearable && hasValue {
                        Color.clear.frame(width: 18, height: 18)
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, config.scaledSpace(11))
                .frame(minWidth: resolvedMinWidth, minHeight: resolvedHeight)
                .lgControlSurface(active: isOpen, cornerRadius: LG.Radius.sm, cornerRadiusOverride: cornerRadius, tint: resolvedTint)
            }
            .overlay(alignment: .trailing) {
                if isClearable && hasValue {
                    LGIconButton(
                        systemImage: "xmark.circle.fill",
                        label: LGStrings.text("lg.common.clear", defaultValue: "清除选择"),
                        tooltip: "",
                        size: 20
                    ) {
                        if multiSelect { selectedIDs.removeAll() } else { selectedID = nil }
                    }
                    .padding(.trailing, 24)
                }
            }
        }
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            VStack(spacing: LG.Space.sm) {
                LGSearchField(placeholder: LGStrings.text("lg.treeSelect.filter", defaultValue: "筛选节点…"), text: $query, style: .compact)
                ScrollView {
                    LGTree(
                        nodes: filteredNodes(nodes),
                        expandedIDs: query.isEmpty ? $expandedIDs : .constant(collectAllIDs(nodes)),
                        selectedID: multiSelect ? Binding(
                            get: { nil },
                            set: { next in
                                guard let next else { return }
                                if selectedIDs.contains(next) { selectedIDs.remove(next) } else { selectedIDs.insert(next) }
                            }
                        ) : Binding(
                            get: { selectedID },
                            set: { next in
                                selectedID = next
                                if next != nil { isOpen = false }
                            }
                        ),
                        showsCheckboxes: multiSelect,
                        checkedIDs: $selectedIDs
                    )
                }
                .frame(maxHeight: resolvedMaxPopoverHeight)
            }
            .padding(LG.Space.sm)
            .frame(width: resolvedPopoverWidth)
            .lgOverrides(LGComponentOverrides(tint: resolvedTint))
            .lgPopoverBody()
            .onAppear {
                if expandedIDs.isEmpty {
                    expandedIDs = collectAllIDs(nodes)
                }
            }
            .onDisappear { query = "" }
        }
    }
}
