import LiquidGlassCore
import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Data Grid Logic & Models

/// Tri-state sort direction for `LGDataGrid`.
public enum LGGridSortDirection: String, Equatable, Hashable, Sendable {
    case none
    case ascending
    case descending

    /// Cycles `.none` -> `.ascending` -> `.descending` -> `.none`.
    public var next: LGGridSortDirection {
        switch self {
        case .none: .ascending
        case .ascending: .descending
        case .descending: .none
        }
    }
}

/// Active sort state for `LGDataGrid`.
public struct LGGridSortState: Equatable, Hashable, Sendable {
    public var columnID: String?
    public var direction: LGGridSortDirection

    public init(columnID: String? = nil, direction: LGGridSortDirection = .none) {
        self.columnID = direction == .none ? nil : columnID
        self.direction = columnID == nil ? .none : direction
    }

    public static let unsorted = LGGridSortState()
}

/// Row vertical density modes for `LGDataGrid`.
public enum LGGridDensity: String, CaseIterable, Sendable {
    case compact
    case regular
    case comfortable

    public var rowMinHeight: CGFloat {
        switch self {
        case .compact: 30
        case .regular: 38
        case .comfortable: 48
        }
    }

    public var verticalPadding: CGFloat {
        switch self {
        case .compact: 4
        case .regular: 8
        case .comfortable: 12
        }
    }
}

/// Selection policy for `LGDataGrid`.
public enum LGGridSelectionMode: String, CaseIterable, Sendable {
    case none
    case single
    case multiple
}

/// Pure sorting and Shift-range selection algorithms shared by `LGDataGrid` and unit tests.
public enum LGDataGridLogic {
    /// Computes the next tri-state sort state when a column header is tapped.
    public static func nextSortState(current: LGGridSortState, tappedColumnID: String) -> LGGridSortState {
        if current.columnID == tappedColumnID {
            let nextDir = current.direction.next
            return nextDir == .none ? .unsorted : LGGridSortState(columnID: tappedColumnID, direction: nextDir)
        }
        return LGGridSortState(columnID: tappedColumnID, direction: .ascending)
    }

    /// Updates selection state for single select, multi select toggle, and Shift-click contiguous range selection.
    public static func updatedSelection<ID: Hashable>(
        current: Set<ID>,
        clickedID: ID,
        orderedIDs: [ID],
        anchorID: ID?,
        mode: LGGridSelectionMode,
        isShiftPressed: Bool = false,
        isToggleModifierPressed: Bool = false
    ) -> (selection: Set<ID>, anchorID: ID?) {
        switch mode {
        case .none:
            return (current, anchorID)
        case .single:
            if current.contains(clickedID) && isToggleModifierPressed {
                return ([], nil)
            }
            return ([clickedID], clickedID)
        case .multiple:
            if isShiftPressed,
               let anchor = anchorID,
               let startIndex = orderedIDs.firstIndex(of: anchor),
               let endIndex = orderedIDs.firstIndex(of: clickedID) {
                let lo = min(startIndex, endIndex)
                let hi = max(startIndex, endIndex)
                var next = current
                for idx in lo...hi {
                    next.insert(orderedIDs[idx])
                }
                return (next, anchor)
            }
            var next = current
            if next.contains(clickedID) {
                next.remove(clickedID)
            } else {
                next.insert(clickedID)
            }
            return (next, clickedID)
        }
    }

    /// Returns rows sorted according to `sortState` using the column's comparator, preserving order when `.none`.
    public static func sortedRows<Row>(
        _ rows: [Row],
        sortState: LGGridSortState,
        comparatorForColumn: (String) -> ((Row, Row) -> ComparisonResult)?
    ) -> [Row] {
        guard sortState.direction != .none,
              let columnID = sortState.columnID,
              let compare = comparatorForColumn(columnID) else {
            return rows
        }
        return rows.sorted { lhs, rhs in
            let result = compare(lhs, rhs)
            switch sortState.direction {
            case .ascending: return result == .orderedAscending
            case .descending: return result == .orderedDescending
            case .none: return false
            }
        }
    }
}

/// Column descriptor for `LGDataGrid`.
public struct LGDataGridColumn<Row: Identifiable & Sendable>: Identifiable {
    public let id: String
    public let title: String
    public var width: CGFloat
    public var minWidth: CGFloat
    public var maxWidth: CGFloat
    public var alignment: Alignment
    public var isSortable: Bool
    public var isResizable: Bool
    public var isPinnedLeading: Bool
    public var comparator: (@Sendable (Row, Row) -> ComparisonResult)?
    public let cell: (Row) -> AnyView

    public init<Cell: View>(
        id: String,
        title: String,
        width: CGFloat = 140,
        minWidth: CGFloat = 68,
        maxWidth: CGFloat = 460,
        alignment: Alignment = .leading,
        isSortable: Bool = false,
        isResizable: Bool = true,
        isPinnedLeading: Bool = false,
        comparator: (@Sendable (Row, Row) -> ComparisonResult)? = nil,
        @ViewBuilder cell: @escaping (Row) -> Cell
    ) {
        self.id = id
        self.title = title
        self.minWidth = max(44, minWidth)
        self.maxWidth = max(self.minWidth, maxWidth)
        self.width = min(self.maxWidth, max(self.minWidth, width))
        self.alignment = alignment
        self.isSortable = isSortable || comparator != nil
        self.isResizable = isResizable
        self.isPinnedLeading = isPinnedLeading
        self.comparator = comparator
        self.cell = { AnyView(cell($0)) }
    }
}

// MARK: - High-Density Virtualized Data Grid

/// Pure memoization cache preventing hover and column-resize frames from rebuilding row dictionaries
/// or re-sorting unchanged row buffers. Retaining `cachedSourceRows` guarantees COW uniqueness so
/// identical buffer addresses cannot conceal in-place parent mutations.
@MainActor
private final class LGDataGridRowCache<Row: Identifiable & Sendable> where Row.ID: Hashable & Sendable {
    private var hasValue = false
    private var cachedSortState: LGGridSortState = .unsorted
    private var cachedSourceRows: [Row] = []
    private var cachedAddress: UInt = 0
    private var cachedCount: Int = 0
    private var cachedDisplayedRows: [Row] = []
    private var cachedOrderedIDs: [Row.ID] = []

    func resolve(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        sortState: LGGridSortState
    ) -> (rows: [Row], ids: [Row.ID]) {
        guard !rows.isEmpty else {
            if hasValue {
                hasValue = false
                cachedSourceRows = []
                cachedDisplayedRows = []
                cachedOrderedIDs = []
                cachedAddress = 0
                cachedCount = 0
            }
            return ([], [])
        }
        let address = rows.withUnsafeBufferPointer { buffer in
            buffer.baseAddress.map { UInt(bitPattern: $0) } ?? 0
        }
        if hasValue,
           cachedSortState == sortState,
           cachedAddress == address,
           cachedCount == rows.count {
            return (cachedDisplayedRows, cachedOrderedIDs)
        }
        let displayed: [Row]
        if sortState.direction != .none,
           let colID = sortState.columnID,
           let comp = columns.first(where: { $0.id == colID })?.comparator {
            displayed = LGDataGridLogic.sortedRows(rows, sortState: sortState) { id in
                guard id == colID else { return nil }
                return { comp($0, $1) }
            }
        } else {
            displayed = rows
        }
        let ids = displayed.map(\.id)
        cachedSourceRows = rows
        cachedAddress = address
        cachedCount = rows.count
        cachedSortState = sortState
        cachedDisplayedRows = displayed
        cachedOrderedIDs = ids
        hasValue = true
        return (displayed, ids)
    }
}

/// High-density virtualized `LazyVStack` data grid with sticky header, tri-state column sorting,
/// interactive column width resize handles, optional pinned leading column, expandable detail rows,
/// optional summary footer, Shift-click range selection, density modes, and zebra striping.
public struct LGDataGrid<Row: Identifiable & Sendable, Detail: View, Footer: View>: View where Row.ID: Hashable & Sendable {
    public let rows: [Row]
    public let columns: [LGDataGridColumn<Row>]
    public var density: LGGridDensity
    public var striped: Bool
    public var selectionMode: LGGridSelectionMode
    @Binding public var selection: Set<Row.ID>
    @Binding public var sortState: LGGridSortState
    public var maxHeight: CGFloat?
    public var emptyTitle: String?
    public var emptySubtitle: String?
    public var hasDetail: Bool
    public var hasFooter: Bool
    private let detailBuilder: (Row) -> Detail
    private let footerBuilder: () -> Footer

    @State private var columnWidths: [String: CGFloat] = [:]
    @State private var dragStartWidths: [String: CGFloat] = [:]
    @State private var containerWidth: CGFloat = 0
    @State private var expandedRowIDs: Set<Row.ID> = []
    @State private var selectionAnchorID: Row.ID?
    @State private var rowCache = LGDataGridRowCache<Row>()

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        density: LGGridDensity = .regular,
        striped: Bool = true,
        selectionMode: LGGridSelectionMode = .multiple,
        selection: Binding<Set<Row.ID>> = .constant([]),
        sortState: Binding<LGGridSortState> = .constant(.unsorted),
        maxHeight: CGFloat? = nil,
        emptyTitle: String? = nil,
        emptySubtitle: String? = nil,
        @ViewBuilder detail: @escaping (Row) -> Detail,
        @ViewBuilder footer: @escaping () -> Footer
    ) {
        self.rows = rows
        self.columns = columns
        self.density = density
        self.striped = striped
        self.selectionMode = selectionMode
        _selection = selection
        _sortState = sortState
        self.maxHeight = maxHeight
        self.emptyTitle = emptyTitle
        self.emptySubtitle = emptySubtitle
        self.hasDetail = true
        self.hasFooter = true
        self.detailBuilder = detail
        self.footerBuilder = footer
    }

    fileprivate init(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        density: LGGridDensity,
        striped: Bool,
        selectionMode: LGGridSelectionMode,
        selection: Binding<Set<Row.ID>>,
        sortState: Binding<LGGridSortState>,
        maxHeight: CGFloat?,
        emptyTitle: String?,
        emptySubtitle: String?,
        hasDetail: Bool,
        hasFooter: Bool,
        detail: @escaping (Row) -> Detail,
        footer: @escaping () -> Footer
    ) {
        self.rows = rows
        self.columns = columns
        self.density = density
        self.striped = striped
        self.selectionMode = selectionMode
        _selection = selection
        _sortState = sortState
        self.maxHeight = maxHeight
        self.emptyTitle = emptyTitle
        self.emptySubtitle = emptySubtitle
        self.hasDetail = hasDetail
        self.hasFooter = hasFooter
        self.detailBuilder = detail
        self.footerBuilder = footer
    }

    private var resolvedTint: Color {
        overrides.resolvedTint(fallback: theme.accent)
    }

    private var pinnedColumns: [LGDataGridColumn<Row>] {
        columns.filter(\.isPinnedLeading)
    }

    private var scrollableColumns: [LGDataGridColumn<Row>] {
        columns.filter { !$0.isPinnedLeading }
    }

    private var effectiveDensity: LGGridDensity {
        switch overrides.controlSize {
        case .small: .compact
        case .large: .comfortable
        default: density
        }
    }

    private func baseWidth(for column: LGDataGridColumn<Row>) -> CGFloat {
        columnWidths[column.id] ?? column.width
    }

    private func resolvedColumnWidths() -> [String: CGFloat] {
        var pinnedTotal: CGFloat = 0
        var scrollableBaseTotal: CGFloat = 0
        for column in columns {
            let base = baseWidth(for: column)
            if column.isPinnedLeading {
                pinnedTotal += base
            } else {
                scrollableBaseTotal += base
            }
        }
        let naturalTotal = leadingUtilityWidth + pinnedTotal + scrollableBaseTotal
        let extra: CGFloat = (scrollableBaseTotal > 0 && containerWidth > naturalTotal + 1)
            ? (containerWidth - naturalTotal)
            : 0

        var widths: [String: CGFloat] = [:]
        widths.reserveCapacity(columns.count)
        for column in columns {
            let base = baseWidth(for: column)
            if !column.isPinnedLeading, extra > 0 {
                widths[column.id] = base + extra * (base / scrollableBaseTotal)
            } else {
                widths[column.id] = base
            }
        }
        return widths
    }

    private var leadingUtilityWidth: CGFloat {
        var total: CGFloat = 0
        if selectionMode == .multiple { total += 34 }
        if hasDetail { total += 28 }
        return total
    }

    public var body: some View {
        let radius = overrides.resolvedCornerRadius(fallback: config.scaledRadius(LG.Radius.md))
        let resolved = rowCache.resolve(rows: rows, columns: columns, sortState: sortState)
        let rowsToRender = resolved.rows
        let orderedIDs = resolved.ids
        let allSelected = !orderedIDs.isEmpty && orderedIDs.allSatisfy { selection.contains($0) }
        let widths = resolvedColumnWidths()
        let pinnedCols = pinnedColumns
        let scrollableCols = scrollableColumns
        let estimatedBodyHeight = CGFloat(rowsToRender.count) * (effectiveDensity.rowMinHeight + 1)
            + 36
            + CGFloat(expandedRowIDs.count) * 80

        VStack(spacing: 0) {
            if rowsToRender.isEmpty {
                headerBar(for: columns, widths: widths, visibleIDs: orderedIDs, allSelected: false)
                LGEmptyPlaceholder(
                    size: .medium,
                    systemImage: "tablecells",
                    title: emptyTitle ?? LGStrings.text("lg.kit.grid.emptyTitle", defaultValue: "暂无记录"),
                    subtitle: emptySubtitle ?? LGStrings.text("lg.kit.grid.emptySubtitle", defaultValue: "调整筛选条件或添加新数据以显示内容。")
                )
                .frame(maxWidth: .infinity, minHeight: 160)
            } else if let maxH = maxHeight, estimatedBodyHeight > maxH {
                ScrollView(.vertical) {
                    gridBodyContent(
                        rowsToRender: rowsToRender,
                        orderedIDs: orderedIDs,
                        allSelected: allSelected,
                        pinnedCols: pinnedCols,
                        scrollableCols: scrollableCols,
                        widths: widths,
                        pinnedViews: [.sectionHeaders]
                    )
                }
                .frame(maxHeight: maxH)
            } else {
                gridBodyContent(
                    rowsToRender: rowsToRender,
                    orderedIDs: orderedIDs,
                    allSelected: allSelected,
                    pinnedCols: pinnedCols,
                    scrollableCols: scrollableCols,
                    widths: widths,
                    pinnedViews: []
                )
            }

            if hasFooter {
                LGRowDivider()
                footerBuilder()
                    .font(.system(size: config.scaledFont(11.5), weight: .medium, design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, LG.Space.md)
                    .padding(.vertical, LG.Space.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.selectionFill.opacity(theme.isDark ? 0.24 : 0.20))
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { newW in
            if abs(containerWidth - newW) > 0.5 {
                containerWidth = newW
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .lgSolidSurface(.surface, radius: radius)
    }

    @ViewBuilder
    private func gridBodyContent(
        rowsToRender: [Row],
        orderedIDs: [Row.ID],
        allSelected: Bool,
        pinnedCols: [LGDataGridColumn<Row>],
        scrollableCols: [LGDataGridColumn<Row>],
        widths: [String: CGFloat],
        pinnedViews: PinnedScrollableViews
    ) -> some View {
        if pinnedCols.isEmpty {
            let totalWidth = leadingUtilityWidth + columns.reduce(0) { $0 + (widths[$1.id] ?? $1.width) }
            ScrollView(.horizontal) {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: pinnedViews) {
                    Section {
                        ForEach(Array(rowsToRender.enumerated()), id: \.element.id) { idx, row in
                            rowBlock(row, index: idx, visibleColumns: columns, widths: widths, orderedIDs: orderedIDs)
                        }
                    } header: {
                        headerBar(for: columns, widths: widths, visibleIDs: orderedIDs, allSelected: allSelected)
                    }
                }
                .frame(minWidth: totalWidth, alignment: .leading)
            }
        } else {
            let pinnedWidth = leadingUtilityWidth + pinnedCols.reduce(0) { $0 + (widths[$1.id] ?? $1.width) }
            let scrollableWidth = scrollableCols.reduce(0) { $0 + (widths[$1.id] ?? $1.width) }
            // Pinned leading column(s) stay fixed while remaining columns scroll horizontally.
            LGDataGridPinnedHoverContainer(rowIDType: Row.ID.self) { hoveredRowID, onHoverChange in
                HStack(alignment: .top, spacing: 0) {
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: pinnedViews) {
                        Section {
                            ForEach(Array(rowsToRender.enumerated()), id: \.element.id) { idx, row in
                                pinnedRowSlice(
                                    row,
                                    index: idx,
                                    pinnedCols: pinnedCols,
                                    widths: widths,
                                    orderedIDs: orderedIDs,
                                    isHovered: hoveredRowID == row.id,
                                    onHoverChange: onHoverChange
                                )
                            }
                        } header: {
                            headerBar(for: pinnedCols, widths: widths, includeLeadingUtilities: true, visibleIDs: orderedIDs, allSelected: allSelected)
                        }
                    }
                    .frame(width: pinnedWidth)
                    .overlay(alignment: .trailing) {
                        Rectangle()
                            .fill(theme.border.opacity(0.75))
                            .frame(width: 1)
                    }

                    ScrollView(.horizontal) {
                        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: pinnedViews) {
                            Section {
                                ForEach(Array(rowsToRender.enumerated()), id: \.element.id) { idx, row in
                                    scrollableRowSlice(
                                        row,
                                        index: idx,
                                        scrollableCols: scrollableCols,
                                        widths: widths,
                                        orderedIDs: orderedIDs,
                                        isHovered: hoveredRowID == row.id,
                                        onHoverChange: onHoverChange
                                    )
                                }
                            } header: {
                                headerBar(for: scrollableCols, widths: widths, includeLeadingUtilities: false, visibleIDs: orderedIDs, allSelected: allSelected)
                            }
                        }
                        .frame(minWidth: scrollableWidth, alignment: .leading)
                    }
                }
            }
        }
    }

    private func headerBar(
        for cols: [LGDataGridColumn<Row>],
        widths: [String: CGFloat],
        includeLeadingUtilities: Bool = true,
        visibleIDs: [Row.ID] = [],
        allSelected: Bool = false
    ) -> some View {
        HStack(spacing: 0) {
            if includeLeadingUtilities {
                if selectionMode == .multiple {
                    LGCheckboxTrack(isOn: allSelected)
                        .frame(width: 34, height: 32)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let visible = Set(visibleIDs)
                            if allSelected {
                                selection.subtract(visible)
                            } else {
                                selection.formUnion(visible)
                            }
                        }
                        .accessibilityLabel(LGStrings.text("lg.kit.grid.selectAll", defaultValue: "全选当前行"))
                }
                if hasDetail {
                    Color.clear.frame(width: 28, height: 32)
                }
            }

            ForEach(cols) { column in
                headerCell(column, widths: widths)
            }
        }
        .frame(height: 34)
        .background(theme.windowBase)
        .overlay {
            Rectangle().fill(theme.selectionFill.opacity(theme.isDark ? 0.34 : 0.30))
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.border.opacity(0.65)).frame(height: 0.75)
        }
    }

    private func headerCell(_ column: LGDataGridColumn<Row>, widths: [String: CGFloat]) -> some View {
        let isActiveSort = sortState.columnID == column.id && sortState.direction != .none
        let sortIcon: String = switch (isActiveSort, sortState.direction) {
        case (true, .ascending): "chevron.up"
        case (true, .descending): "chevron.down"
        default: "chevron.up.chevron.down"
        }
        let columnWidth = widths[column.id] ?? column.width

        return ZStack(alignment: .trailing) {
            HStack(spacing: 4) {
                Text(column.title)
                    .font(.system(size: config.scaledFont(11), weight: .semibold, design: config.fontDesign))
                    .foregroundStyle(isActiveSort ? resolvedTint : .secondary)
                    .lineLimit(1)
                if column.isSortable {
                    Image(systemName: sortIcon)
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(isActiveSort ? resolvedTint : Color.secondary.opacity(0.65))
                }
            }
            .padding(.horizontal, LG.Space.sm)
            .frame(width: columnWidth, height: 34, alignment: column.alignment)
            .contentShape(Rectangle())
            .onTapGesture {
                guard column.isSortable else { return }
                sortState = LGDataGridLogic.nextSortState(current: sortState, tappedColumnID: column.id)
            }
            .accessibilityAddTraits(column.isSortable ? .isButton : [])

            if column.isResizable {
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: 10, height: 34)
                    .overlay {
                        Rectangle()
                            .fill(theme.border.opacity(0.65))
                            .frame(width: 1, height: 16)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        columnWidths[column.id] = column.width
                    }
                    .gesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .global)
                            .onChanged { value in
                                let origin = dragStartWidths[column.id] ?? columnWidth
                                if dragStartWidths[column.id] == nil {
                                    dragStartWidths[column.id] = origin
                                }
                                let proposed = origin + value.translation.width
                                columnWidths[column.id] = min(column.maxWidth, max(column.minWidth, proposed))
                            }
                            .onEnded { _ in
                                dragStartWidths[column.id] = nil
                            }
                    )
                    .accessibilityHidden(true)
            }
        }
    }

    private func rowBackground(isSelected: Bool, isHovered: Bool, index: Int) -> Color {
        if isSelected {
            return resolvedTint.opacity(theme.isDark ? 0.22 : 0.13)
        }
        if isHovered {
            return theme.selectionFill.opacity(0.55)
        }
        if striped && index % 2 == 1 {
            return Color.primary.opacity(theme.isDark ? 0.03 : 0.022)
        }
        return Color.clear
    }

    private func handleRowTap(_ rowID: Row.ID, orderedIDs: [Row.ID]) {
        guard selectionMode != .none else { return }
        #if os(macOS)
        let flags = NSEvent.modifierFlags
        let isShift = flags.contains(.shift)
        let isToggle = flags.contains(.command)
        #else
        let isShift = false
        let isToggle = false
        #endif
        let updated = LGDataGridLogic.updatedSelection(
            current: selection,
            clickedID: rowID,
            orderedIDs: orderedIDs,
            anchorID: selectionAnchorID,
            mode: selectionMode,
            isShiftPressed: isShift,
            isToggleModifierPressed: isToggle
        )
        selection = updated.selection
        selectionAnchorID = updated.anchorID
    }

    private func toggleExpand(_ rowID: Row.ID) {
        let anim: Animation? = reduceMotion ? nil : LGMotion.easeOut(0.18)
        withAnimation(anim) {
            if expandedRowIDs.contains(rowID) {
                expandedRowIDs.remove(rowID)
            } else {
                expandedRowIDs.insert(rowID)
            }
        }
    }

    private func rowBlock(
        _ row: Row,
        index: Int,
        visibleColumns: [LGDataGridColumn<Row>],
        widths: [String: CGFloat],
        orderedIDs: [Row.ID]
    ) -> some View {
        let isSelected = selection.contains(row.id)
        let isExpanded = expandedRowIDs.contains(row.id)

        return VStack(alignment: .leading, spacing: 0) {
            LGDataGridHoverRow(
                normalBackground: rowBackground(isSelected: isSelected, isHovered: false, index: index),
                hoveredBackground: rowBackground(isSelected: isSelected, isHovered: true, index: index),
                onTap: { handleRowTap(row.id, orderedIDs: orderedIDs) }
            ) {
                HStack(spacing: 0) {
                    if selectionMode == .multiple {
                        LGCheckboxTrack(isOn: isSelected)
                            .frame(width: 34, height: effectiveDensity.rowMinHeight)
                            .contentShape(Rectangle())
                            .onTapGesture { handleRowTap(row.id, orderedIDs: orderedIDs) }
                    }

                    if hasDetail {
                        Button {
                            toggleExpand(row.id)
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                                .frame(width: 28, height: effectiveDensity.rowMinHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            isExpanded
                                ? LGStrings.text("lg.kit.grid.collapseRow", defaultValue: "收起详情")
                                : LGStrings.text("lg.kit.grid.expandRow", defaultValue: "展开详情")
                        )
                    }

                    ForEach(visibleColumns) { column in
                        column.cell(row)
                            .padding(.horizontal, LG.Space.sm)
                            .padding(.vertical, effectiveDensity.verticalPadding)
                            .frame(width: widths[column.id] ?? column.width, alignment: column.alignment)
                            .frame(minHeight: effectiveDensity.rowMinHeight)
                    }
                }
            }

            if hasDetail && isExpanded {
                detailBuilder(row)
                    .padding(.horizontal, LG.Space.lg)
                    .padding(.vertical, LG.Space.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.primary.opacity(theme.isDark ? 0.04 : 0.025))
            }

            LGRowDivider()
        }
    }

    private func pinnedRowSlice(
        _ row: Row,
        index: Int,
        pinnedCols: [LGDataGridColumn<Row>],
        widths: [String: CGFloat],
        orderedIDs: [Row.ID],
        isHovered: Bool,
        onHoverChange: @escaping @MainActor (Row.ID, Bool) -> Void
    ) -> some View {
        let isSelected = selection.contains(row.id)
        let isExpanded = expandedRowIDs.contains(row.id)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                if selectionMode == .multiple {
                    LGCheckboxTrack(isOn: isSelected)
                        .frame(width: 34, height: effectiveDensity.rowMinHeight)
                        .contentShape(Rectangle())
                        .onTapGesture { handleRowTap(row.id, orderedIDs: orderedIDs) }
                }
                if hasDetail {
                    Button {
                        toggleExpand(row.id)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .frame(width: 28, height: effectiveDensity.rowMinHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        isExpanded
                            ? LGStrings.text("lg.kit.grid.collapseRow", defaultValue: "收起详情")
                            : LGStrings.text("lg.kit.grid.expandRow", defaultValue: "展开详情")
                    )
                }
                ForEach(pinnedCols) { column in
                    column.cell(row)
                        .padding(.horizontal, LG.Space.sm)
                        .padding(.vertical, effectiveDensity.verticalPadding)
                        .frame(width: widths[column.id] ?? column.width, alignment: column.alignment)
                        .frame(minHeight: effectiveDensity.rowMinHeight)
                }
            }
            .background(rowBackground(isSelected: isSelected, isHovered: isHovered, index: index))
            .contentShape(Rectangle())
            .onTapGesture { handleRowTap(row.id, orderedIDs: orderedIDs) }
            .onHover { hovering in
                onHoverChange(row.id, hovering)
            }

            if hasDetail && isExpanded {
                detailBuilder(row)
                    .padding(.horizontal, LG.Space.md)
                    .padding(.vertical, LG.Space.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 36)
                    .background(Color.primary.opacity(theme.isDark ? 0.04 : 0.025))
            }

            LGRowDivider()
        }
    }

    private func scrollableRowSlice(
        _ row: Row,
        index: Int,
        scrollableCols: [LGDataGridColumn<Row>],
        widths: [String: CGFloat],
        orderedIDs: [Row.ID],
        isHovered: Bool,
        onHoverChange: @escaping @MainActor (Row.ID, Bool) -> Void
    ) -> some View {
        let isSelected = selection.contains(row.id)
        let isExpanded = expandedRowIDs.contains(row.id)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                ForEach(scrollableCols) { column in
                    column.cell(row)
                        .padding(.horizontal, LG.Space.sm)
                        .padding(.vertical, effectiveDensity.verticalPadding)
                        .frame(width: widths[column.id] ?? column.width, alignment: column.alignment)
                        .frame(minHeight: effectiveDensity.rowMinHeight)
                }
            }
            .background(rowBackground(isSelected: isSelected, isHovered: isHovered, index: index))
            .contentShape(Rectangle())
            .onTapGesture { handleRowTap(row.id, orderedIDs: orderedIDs) }
            .onHover { hovering in
                onHoverChange(row.id, hovering)
            }

            if hasDetail && isExpanded {
                detailBuilder(row)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .padding(.horizontal, LG.Space.md)
                    .padding(.vertical, LG.Space.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 36)
                    .background(Color.primary.opacity(theme.isDark ? 0.04 : 0.025))
            }

            LGRowDivider()
        }
    }
}

private struct LGDataGridHoverRow<Content: View>: View {
    let normalBackground: Color
    let hoveredBackground: Color
    let onTap: () -> Void
    let content: Content

    @State private var isHovered = false

    init(
        normalBackground: Color,
        hoveredBackground: Color,
        onTap: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.normalBackground = normalBackground
        self.hoveredBackground = hoveredBackground
        self.onTap = onTap
        self.content = content()
    }

    var body: some View {
        content
            .background(isHovered ? hoveredBackground : normalBackground)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .onHover { next in
                if next {
                    guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                    if !isHovered { isHovered = true }
                } else if isHovered {
                    isHovered = false
                }
            }
    }
}

private struct LGDataGridPinnedHoverContainer<RowID: Hashable, Content: View>: View {
    @State private var hoveredRowID: RowID?
    let content: (RowID?, @escaping @MainActor (RowID, Bool) -> Void) -> Content

    init(
        rowIDType: RowID.Type = RowID.self,
        @ViewBuilder content: @escaping (RowID?, @escaping @MainActor (RowID, Bool) -> Void) -> Content
    ) {
        self.content = content
    }

    var body: some View {
        content(hoveredRowID) { rowID, hovering in
            if hovering {
                guard !LGFocusVisibilityModel.shared.pointerScrolling else { return }
                if hoveredRowID != rowID {
                    hoveredRowID = rowID
                }
            } else if hoveredRowID == rowID {
                hoveredRowID = nil
            }
        }
    }
}

public extension LGDataGrid where Detail == EmptyView, Footer == EmptyView {
    init(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        density: LGGridDensity = .regular,
        striped: Bool = true,
        selectionMode: LGGridSelectionMode = .multiple,
        selection: Binding<Set<Row.ID>> = .constant([]),
        sortState: Binding<LGGridSortState> = .constant(.unsorted),
        maxHeight: CGFloat? = nil,
        emptyTitle: String? = nil,
        emptySubtitle: String? = nil
    ) {
        self.init(
            rows: rows,
            columns: columns,
            density: density,
            striped: striped,
            selectionMode: selectionMode,
            selection: selection,
            sortState: sortState,
            maxHeight: maxHeight,
            emptyTitle: emptyTitle,
            emptySubtitle: emptySubtitle,
            hasDetail: false,
            hasFooter: false,
            detail: { _ in EmptyView() },
            footer: { EmptyView() }
        )
    }
}

public extension LGDataGrid where Footer == EmptyView {
    init(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        density: LGGridDensity = .regular,
        striped: Bool = true,
        selectionMode: LGGridSelectionMode = .multiple,
        selection: Binding<Set<Row.ID>> = .constant([]),
        sortState: Binding<LGGridSortState> = .constant(.unsorted),
        maxHeight: CGFloat? = nil,
        emptyTitle: String? = nil,
        emptySubtitle: String? = nil,
        @ViewBuilder detail: @escaping (Row) -> Detail
    ) {
        self.init(
            rows: rows,
            columns: columns,
            density: density,
            striped: striped,
            selectionMode: selectionMode,
            selection: selection,
            sortState: sortState,
            maxHeight: maxHeight,
            emptyTitle: emptyTitle,
            emptySubtitle: emptySubtitle,
            hasDetail: true,
            hasFooter: false,
            detail: detail,
            footer: { EmptyView() }
        )
    }
}

public extension LGDataGrid where Detail == EmptyView {
    init(
        rows: [Row],
        columns: [LGDataGridColumn<Row>],
        density: LGGridDensity = .regular,
        striped: Bool = true,
        selectionMode: LGGridSelectionMode = .multiple,
        selection: Binding<Set<Row.ID>> = .constant([]),
        sortState: Binding<LGGridSortState> = .constant(.unsorted),
        maxHeight: CGFloat? = nil,
        emptyTitle: String? = nil,
        emptySubtitle: String? = nil,
        @ViewBuilder footer: @escaping () -> Footer
    ) {
        self.init(
            rows: rows,
            columns: columns,
            density: density,
            striped: striped,
            selectionMode: selectionMode,
            selection: selection,
            sortState: sortState,
            maxHeight: maxHeight,
            emptyTitle: emptyTitle,
            emptySubtitle: emptySubtitle,
            hasDetail: false,
            hasFooter: true,
            detail: { _ in EmptyView() },
            footer: footer
        )
    }
}

// MARK: - Sized Empty Placeholder

/// Sized empty state placeholder tailored for inline cards (`.small`), tables/panels (`.medium`),
/// and full workspace pages (`.large`).
public struct LGEmptyPlaceholder<Action: View>: View {
    public enum Size: String, CaseIterable, Sendable {
        case small
        case medium
        case large

        var badgeSize: CGFloat {
            switch self {
            case .small: 36
            case .medium: 52
            case .large: 72
            }
        }

        var iconSize: CGFloat {
            switch self {
            case .small: 16
            case .medium: 22
            case .large: 30
            }
        }

        var titleSize: CGFloat {
            switch self {
            case .small: 13
            case .medium: 15
            case .large: 18
            }
        }

        var subtitleSize: CGFloat {
            switch self {
            case .small: 11
            case .medium: 12
            case .large: 13.5
            }
        }

        var verticalPadding: CGFloat {
            switch self {
            case .small: 16
            case .medium: 28
            case .large: 44
            }
        }
    }

    public var size: Size
    public var systemImage: String
    public var title: String
    public var subtitle: String?
    public var tint: Color?
    @ViewBuilder public let action: () -> Action

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        size: Size = .medium,
        systemImage: String = "tray",
        title: String,
        subtitle: String? = nil,
        tint: Color? = nil,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.size = size
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        let resolvedTint = overrides.resolvedTint(explicit: tint, fallback: theme.accent)

        VStack(spacing: size == .small ? LG.Space.sm : LG.Space.md) {
            ZStack {
                Circle()
                    .fill(resolvedTint.opacity(theme.isDark ? 0.16 : 0.10))
                    .frame(width: size.badgeSize, height: size.badgeSize)
                Image(systemName: systemImage)
                    .font(.system(size: size.iconSize, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(resolvedTint)
            }
            .accessibilityHidden(true)

            VStack(spacing: LG.Space.xxs) {
                Text(title)
                    .font(.system(size: config.scaledFont(size.titleSize), weight: .semibold, design: config.fontDesign))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: config.scaledFont(size.subtitleSize), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: size == .large ? 420 : 300)
                }
            }

            action()
        }
        .padding(.horizontal, LG.Space.lg)
        .padding(.vertical, config.scaledSpace(size.verticalPadding))
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

public extension LGEmptyPlaceholder where Action == EmptyView {
    init(
        size: Size = .medium,
        systemImage: String = "tray",
        title: String,
        subtitle: String? = nil,
        tint: Color? = nil
    ) {
        self.init(
            size: size,
            systemImage: systemImage,
            title: title,
            subtitle: subtitle,
            tint: tint,
            action: { EmptyView() }
        )
    }
}

// MARK: - Anti-Flicker Skeleton Group

/// Default three-line text skeleton used when `LGSkeletonGroup` is constructed without a custom placeholder.
public struct LGDefaultSkeletonPlaceholder: View {
    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.sm) {
            LGSkeleton(width: 140, height: 16)
            LGSkeleton(height: 12)
            LGSkeleton(height: 12)
                .frame(maxWidth: 220, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Anti-flicker skeleton container that delays revealing skeleton placeholders by `showAfter`
/// (default 300ms) so fast responses never flash loading chrome.
public struct LGSkeletonGroup<Content: View, Placeholder: View>: View {
    public var isLoading: Bool
    public var showAfter: Duration
    public var loadingLabel: String?
    @ViewBuilder public let placeholder: () -> Placeholder
    @ViewBuilder public let content: () -> Content

    @State private var showsSkeleton = false
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        isLoading: Bool,
        showAfter: Duration = .milliseconds(300),
        loadingLabel: String? = nil,
        @ViewBuilder placeholder: @escaping () -> Placeholder,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.isLoading = isLoading
        self.showAfter = showAfter
        self.loadingLabel = loadingLabel
        self.placeholder = placeholder
        self.content = content
    }

    private var transitionAnimation: Animation? {
        let scale = overrides.resolvedAnimationScale()
        guard !reduceMotion, scale > 0 else { return nil }
        return LGMotion.easeOut(0.18 * scale)
    }

    public var body: some View {
        Group {
            if showsSkeleton {
                placeholder()
                    .transition(.opacity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(loadingLabel ?? LGStrings.text("lg.kit.skeleton.loading", defaultValue: "正在加载内容"))
            } else {
                content()
                    .transition(.opacity)
            }
        }
        .animation(transitionAnimation, value: showsSkeleton)
        .task(id: isLoading) {
            guard isLoading else {
                showsSkeleton = false
                return
            }
            if showAfter <= .zero {
                showsSkeleton = true
                return
            }
            try? await Task.sleep(for: showAfter)
            guard !Task.isCancelled, isLoading else { return }
            showsSkeleton = true
        }
    }
}

public extension LGSkeletonGroup where Placeholder == LGDefaultSkeletonPlaceholder {
    init(
        isLoading: Bool,
        showAfter: Duration = .milliseconds(300),
        loadingLabel: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(
            isLoading: isLoading,
            showAfter: showAfter,
            loadingLabel: loadingLabel,
            placeholder: { LGDefaultSkeletonPlaceholder() },
            content: content
        )
    }
}
