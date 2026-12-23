import SwiftUI

public struct LGTableColumn<Row: Identifiable>: Identifiable {
    public let id: String
    public let title: String
    public var width: CGFloat?
    public var alignment: Alignment
    public var isSortable: Bool
    public let cell: (Row) -> AnyView

    public init<Cell: View>(
        id: String,
        title: String,
        width: CGFloat? = nil,
        alignment: Alignment = .leading,
        isSortable: Bool = false,
        @ViewBuilder cell: @escaping (Row) -> Cell
    ) {
        self.id = id
        self.title = title
        self.width = width
        self.alignment = alignment
        self.isSortable = isSortable
        self.cell = { AnyView(cell($0)) }
    }
}

/// Full-featured frosted glass data table with sortable headers, row selection, striping, empty & loading states.
public struct LGDataTable<Row: Identifiable>: View where Row.ID: Hashable {
    public let rows: [Row]
    public let columns: [LGTableColumn<Row>]
    public var isLoading: Bool
    public var striped: Bool
    public var showsSelection: Bool
    @Binding public var selection: Set<Row.ID>
    @Binding public var sortColumnID: String?
    @Binding public var sortAscending: Bool
    public var emptyTitle: String?

    @Environment(\.lgThemeTokens) private var theme

    public init(
        rows: [Row],
        columns: [LGTableColumn<Row>],
        isLoading: Bool = false,
        striped: Bool = true,
        showsSelection: Bool = false,
        selection: Binding<Set<Row.ID>> = .constant([]),
        sortColumnID: Binding<String?> = .constant(nil),
        sortAscending: Binding<Bool> = .constant(true),
        emptyTitle: String? = nil
    ) {
        self.rows = rows
        self.columns = columns
        self.isLoading = isLoading
        self.striped = striped
        self.showsSelection = showsSelection
        _selection = selection
        _sortColumnID = sortColumnID
        _sortAscending = sortAscending
        self.emptyTitle = emptyTitle
    }

    private var allSelected: Bool {
        !rows.isEmpty && rows.allSatisfy { selection.contains($0.id) }
    }

    public var body: some View {
        LGTableSurface {
            ZStack {
                VStack(spacing: 0) {
                    LGTableHeaderRow {
                        HStack(spacing: LG.Space.sm) {
                            if showsSelection {
                                LGCheckboxTrack(isOn: allSelected)
                                    .frame(width: 24)
                                    .onTapGesture {
                                        // Only touch the ids currently shown so selections on other pages survive.
                                        let visible = Set(rows.map(\.id))
                                        if allSelected {
                                            selection.subtract(visible)
                                        } else {
                                            selection.formUnion(visible)
                                        }
                                    }
                            }
                            ForEach(columns) { col in
                                headerCell(col)
                            }
                        }
                    }

                    if rows.isEmpty && !isLoading {
                        LGEmptyState(
                            systemImage: "tray",
                            title: emptyTitle ?? LGStrings.text("lg.table.empty", defaultValue: "暂无数据"),
                            style: .compact
                        )
                        .frame(maxWidth: .infinity, minHeight: 96)
                        .padding(.vertical, LG.Space.lg)
                    } else {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { idx, row in
                            let selected = selection.contains(row.id)
                            HStack(spacing: LG.Space.sm) {
                                if showsSelection {
                                    LGCheckboxTrack(isOn: selected)
                                        .frame(width: 24)
                                        .onTapGesture {
                                            if selected { selection.remove(row.id) } else { selection.insert(row.id) }
                                        }
                                }
                                ForEach(columns) { col in
                                    col.cell(row)
                                        .frame(
                                            minWidth: col.width,
                                            idealWidth: col.width,
                                            maxWidth: col.width ?? .infinity,
                                            alignment: col.alignment
                                        )
                                }
                            }
                            .padding(.horizontal, LG.Space.md)
                            .padding(.vertical, LG.Space.sm)
                            .background(
                                selected
                                    ? theme.selectionFill
                                    : (striped && idx % 2 == 1 ? Color.primary.opacity(0.025) : Color.clear)
                            )
                            if idx < rows.count - 1 {
                                LGRowDivider()
                            }
                        }
                    }
                }

                if isLoading {
                    theme.windowBase.opacity(theme.isDark ? 0.34 : 0.45)
                        .overlay { LGProgressRing(progress: nil, size: 24) }
                }
            }
        }
    }

    private func headerCell(_ col: LGTableColumn<Row>) -> some View {
        let isSorted = sortColumnID == col.id
        return HStack(spacing: 4) {
            Text(col.title)
            if col.isSortable {
                Image(systemName: isSorted ? (sortAscending ? "chevron.up" : "chevron.down") : "chevron.up.chevron.down")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(isSorted ? theme.accent : .secondary)
            }
        }
        .frame(minWidth: col.width, idealWidth: col.width, maxWidth: col.width ?? .infinity, alignment: col.alignment)
        .contentShape(Rectangle())
        .accessibilityAddTraits(col.isSortable ? .isButton : [])
        .onTapGesture {
            guard col.isSortable else { return }
            if isSorted {
                sortAscending.toggle()
            } else {
                sortColumnID = col.id
                sortAscending = true
            }
        }
    }
}
