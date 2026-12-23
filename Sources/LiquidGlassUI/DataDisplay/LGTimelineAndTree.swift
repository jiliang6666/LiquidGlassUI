import LiquidGlassCore
import SwiftUI

public struct LGTimelineItem: Identifiable, Sendable {
    public let id: String
    public let title: String
    public var detail: String?
    public var timestamp: String?
    public var tone: LGStatusTone

    public init(
        id: String = UUID().uuidString,
        title: String,
        detail: String? = nil,
        timestamp: String? = nil,
        tone: LGStatusTone = .info
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.timestamp = timestamp
        self.tone = tone
    }
}

/// Vertical glass timeline showing chronological milestones with semantic node dots.
public struct LGTimeline: View {
    public let items: [LGTimelineItem]
    @Environment(\.lgThemeTokens) private var theme

    public init(items: [LGTimelineItem]) {
        self.items = items
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let tint = theme.statusColor(for: item.tone)
                HStack(alignment: .top, spacing: LG.Space.md) {
                    VStack(spacing: 4) {
                        Circle()
                            .fill(tint)
                            .frame(width: 10, height: 10)
                            .overlay { Circle().strokeBorder(tint.opacity(0.32), lineWidth: 3) }
                            .padding(.top, 4)
                        if index < items.count - 1 {
                            Rectangle()
                                .fill(theme.border.opacity(0.55))
                                .frame(width: 1)
                                .frame(minHeight: 28, maxHeight: .infinity)
                        }
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.title).font(LG.Font.callout.weight(.semibold))
                            Spacer()
                            if let timestamp = item.timestamp {
                                Text(timestamp)
                                    .font(.system(size: 10.5).monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        if let detail = item.detail, !detail.isEmpty {
                            Text(detail)
                                .font(LG.Font.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.bottom, index < items.count - 1 ? LG.Space.md : 0)
                }
            }
        }
    }
}

/// Hierarchical expandable tree view with optional multi-select checkboxes and single-selection highlight.
public struct LGTree: View {
    public let nodes: [LGTreeNode]
    @Binding public var expandedIDs: Set<String>
    @Binding public var selectedID: String?
    public var showsCheckboxes: Bool
    @Binding public var checkedIDs: Set<String>

    @Environment(\.lgThemeTokens) private var theme

    public init(
        nodes: [LGTreeNode],
        expandedIDs: Binding<Set<String>>,
        selectedID: Binding<String?> = .constant(nil),
        showsCheckboxes: Bool = false,
        checkedIDs: Binding<Set<String>> = .constant([])
    ) {
        self.nodes = nodes
        _expandedIDs = expandedIDs
        _selectedID = selectedID
        self.showsCheckboxes = showsCheckboxes
        _checkedIDs = checkedIDs
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(nodes) { node in
                nodeRow(node, depth: 0)
            }
        }
    }

    private func nodeRow(_ node: LGTreeNode, depth: Int) -> AnyView {
        let isExpanded = expandedIDs.contains(node.id)
        let isSelected = selectedID == node.id
        let isChecked = checkedIDs.contains(node.id)

        return AnyView(
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: LG.Space.xs) {
                    Spacer().frame(width: CGFloat(depth) * 16)
                    if !node.isLeaf {
                        LGIconButton(
                            systemImage: isExpanded ? "chevron.down" : "chevron.right",
                            label: isExpanded ? LGStrings.text("lg.tree.collapse", defaultValue: "折叠") : LGStrings.text("lg.tree.expand", defaultValue: "展开"),
                            tooltip: "",
                            size: 20
                        ) {
                            if isExpanded { expandedIDs.remove(node.id) } else { expandedIDs.insert(node.id) }
                        }
                    } else {
                        Spacer().frame(width: 20)
                    }

                    if showsCheckboxes {
                        LGCheckboxTrack(isOn: isChecked)
                            .onTapGesture {
                                if isChecked { checkedIDs.remove(node.id) } else { checkedIDs.insert(node.id) }
                            }
                    }

                    if let icon = node.systemImage {
                        Image(systemName: icon)
                            .font(.system(size: 12))
                            .foregroundStyle(isSelected ? theme.accent : theme.icon)
                    }

                    Text(node.title)
                        .font(LG.Font.callout.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? theme.accent : .primary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    isSelected ? theme.selectionFill : .clear,
                    in: RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous)
                )
                .contentShape(Rectangle())
                .onTapGesture { selectedID = node.id }

                if isExpanded {
                    ForEach(node.children) { child in
                        nodeRow(child, depth: depth + 1)
                    }
                }
            }
        )
    }
}

/// Multi-column description key-value grid (`Descriptions`).
public struct LGDescriptionItem: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let value: String
    public var copyable: Bool

    public init(id: String? = nil, label: String, value: String, copyable: Bool = false) {
        self.id = id ?? label
        self.label = label
        self.value = value
        self.copyable = copyable
    }
}

public struct LGDescriptions: View {
    public let items: [LGDescriptionItem]
    public var columns: Int

    public init(items: [LGDescriptionItem], columns: Int = 2) {
        self.items = items
        self.columns = max(1, columns)
    }

    public var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: LG.Space.md), count: columns),
            alignment: .leading,
            spacing: LG.Space.sm
        ) {
            ForEach(items) { item in
                HStack(alignment: .firstTextBaseline, spacing: LG.Space.sm) {
                    Text(item.label)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Text(item.value)
                        .font(LG.Font.callout.weight(.medium))
                        .textSelection(.enabled)
                    if item.copyable {
                        LGCopyButton(item.value)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .lgSubtleFill(radius: LG.Radius.sm)
            }
        }
    }
}

/// Single- or multi-expand accordion container (`Collapse`).
public struct LGCollapseItem: Identifiable {
    public let id: String
    public let title: String
    public var subtitle: String?
    public let content: () -> AnyView

    public init<Content: View>(id: String, title: String, subtitle: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.content = { AnyView(content()) }
    }
}

public struct LGCollapse: View {
    public let items: [LGCollapseItem]
    @Binding public var expandedIDs: Set<String>
    public var accordion: Bool

    public init(items: [LGCollapseItem], expandedIDs: Binding<Set<String>>, accordion: Bool = false) {
        self.items = items
        _expandedIDs = expandedIDs
        self.accordion = accordion
    }

    public var body: some View {
        VStack(spacing: LG.Space.sm) {
            ForEach(items) { item in
                LGDisclosureCard(
                    title: item.title,
                    subtitle: item.subtitle,
                    isExpanded: Binding(
                        get: { expandedIDs.contains(item.id) },
                        set: { expand in
                            if expand {
                                if accordion {
                                    expandedIDs = [item.id]
                                } else {
                                    expandedIDs.insert(item.id)
                                }
                            } else {
                                expandedIDs.remove(item.id)
                            }
                        }
                    ),
                    content: item.content
                )
            }
        }
    }
}
