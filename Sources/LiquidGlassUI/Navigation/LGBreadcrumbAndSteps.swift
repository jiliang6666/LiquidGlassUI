import SwiftUI

public struct LGBreadcrumbItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var systemImage: String?

    public init(id: String, title: String, systemImage: String? = nil) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
    }
}

/// Interactive breadcrumb navigation bar with custom separators and overflow truncation.
public struct LGBreadcrumb: View {
    public let items: [LGBreadcrumbItem]
    public var separator: String
    public var maxVisible: Int
    public let onSelect: (LGBreadcrumbItem) -> Void

    @Environment(\.lgThemeTokens) private var theme

    public init(
        items: [LGBreadcrumbItem],
        separator: String = "chevron.right",
        maxVisible: Int = 5,
        onSelect: @escaping (LGBreadcrumbItem) -> Void
    ) {
        self.items = items
        self.separator = separator
        self.maxVisible = max(3, maxVisible)
        self.onSelect = onSelect
    }

    private var hiddenItems: [LGBreadcrumbItem] {
        guard items.count > maxVisible else { return [] }
        return Array(items[1..<(items.count - (maxVisible - 2))])
    }

    private var visibleItems: [LGBreadcrumbItem] {
        guard items.count > maxVisible else { return items }
        return [items[0]] + Array(items.suffix(maxVisible - 2))
    }

    public var body: some View {
        let visible = visibleItems
        HStack(spacing: LG.Space.xs) {
            ForEach(Array(visible.enumerated()), id: \.offset) { index, item in
                if index > 0 {
                    if index == 1, !hiddenItems.isEmpty {
                        overflowMenu
                    }
                    Image(systemName: separator)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.4))
                        .accessibilityHidden(true)
                }
                crumb(item, isLast: index == visible.count - 1)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(LGStrings.text("lg.breadcrumb.label", defaultValue: "面包屑"))
    }

    private var overflowMenu: some View {
        LGDropdown(
            items: hiddenItems.map { hidden in
                LGDropdownItem(id: hidden.id, title: hidden.title, systemImage: hidden.systemImage) { onSelect(hidden) }
            }
        ) {
            Text("…")
                .font(LG.Font.callout)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(LGStrings.text("lg.breadcrumb.more", defaultValue: "更多层级"))
    }

    private func crumb(_ item: LGBreadcrumbItem, isLast: Bool) -> some View {
        LGFocusButton(
            cornerRadius: 6,
            accessibilityText: item.title,
            interaction: .row,
            liftsOnHover: false,
            action: { if !isLast { onSelect(item) } }
        ) { hovered in
            HStack(spacing: 4) {
                if let icon = item.systemImage {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .medium))
                }
                Text(item.title)
                    .font(LG.Font.callout.weight(isLast ? .semibold : .regular))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .foregroundStyle(isLast ? Color.primary : (hovered ? theme.accent : .secondary))
            .padding(.horizontal, 5)
            .padding(.vertical, 3)
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .allowsHitTesting(!isLast)
        .accessibilityAddTraits(isLast ? .isSelected : [])
    }
}

public enum LGStepStatus: String, Sendable {
    case pending
    case active
    case completed
    case error
}

public struct LGStepItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public var description: String?
    public var status: LGStepStatus

    public init(id: String, title: String, description: String? = nil, status: LGStepStatus = .pending) {
        self.id = id
        self.title = title
        self.description = description
        self.status = status
    }
}

/// Multi-step progress indicator supporting horizontal and vertical layouts.
public struct LGSteps: View {
    public enum Axis: Sendable {
        case horizontal
        case vertical
    }

    public let steps: [LGStepItem]
    public var axis: Axis
    public var onSelect: ((LGStepItem) -> Void)?

    @Environment(\.lgThemeTokens) private var theme

    public init(
        steps: [LGStepItem],
        axis: Axis = .horizontal,
        onSelect: ((LGStepItem) -> Void)? = nil
    ) {
        self.steps = steps
        self.axis = axis
        self.onSelect = onSelect
    }

    private func statusText(_ status: LGStepStatus) -> String {
        switch status {
        case .pending: LGStrings.text("lg.steps.pending", defaultValue: "未开始")
        case .active: LGStrings.text("lg.steps.active", defaultValue: "进行中")
        case .completed: LGStrings.text("lg.steps.completed", defaultValue: "已完成")
        case .error: LGStrings.text("lg.steps.error", defaultValue: "出错")
        }
    }

    private func lineColor(_ completed: Bool) -> Color {
        completed ? theme.accent : Color.primary.opacity(0.18)
    }

    public var body: some View {
        Group {
            if axis == .horizontal {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        stepNode(step, index: index)
                            .frame(maxWidth: .infinity)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        verticalStep(step, index: index)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func verticalStep(_ step: LGStepItem, index: Int) -> some View {
        HStack(alignment: .top, spacing: LG.Space.md) {
            VStack(spacing: 4) {
                circleBadge(step, number: index + 1)
                if index < steps.count - 1 {
                    Rectangle()
                        .fill(lineColor(step.status == .completed))
                        .frame(width: 1.5)
                        .frame(maxHeight: .infinity)
                        .frame(minHeight: 18)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(step.title)
                    .font(LG.Font.callout.weight(step.status == .active ? .semibold : .medium))
                    .foregroundStyle(step.status == .error ? theme.danger : (step.status == .pending ? .secondary : .primary))
                if let desc = step.description {
                    Text(desc)
                        .font(LG.Font.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 2)
            .padding(.bottom, index < steps.count - 1 ? LG.Space.sm : 0)
            Spacer(minLength: 0)
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(LGStepInteraction(step: step, index: index, statusText: statusText(step.status), onSelect: onSelect))
    }

    private func stepNode(_ step: LGStepItem, index: Int) -> some View {
        VStack(spacing: LG.Space.xs) {
            // Connector halves meet the neighbouring cells, so the line is always centred between circles.
            HStack(spacing: 0) {
                Rectangle()
                    .fill(lineColor(index > 0 && steps[index - 1].status == .completed))
                    .frame(height: 1.5)
                    .opacity(index == 0 ? 0 : 1)
                circleBadge(step, number: index + 1)
                    .padding(.horizontal, 6)
                Rectangle()
                    .fill(lineColor(step.status == .completed))
                    .frame(height: 1.5)
                    .opacity(index == steps.count - 1 ? 0 : 1)
            }
            Text(step.title)
                .font(LG.Font.caption.weight(step.status == .active ? .semibold : .medium))
                .foregroundStyle(step.status == .error ? theme.danger : (step.status == .pending ? .secondary : .primary))
                .multilineTextAlignment(.center)
                .lineLimit(1)
            if let desc = step.description {
                Text(desc)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
        .contentShape(Rectangle())
        .modifier(LGStepInteraction(step: step, index: index, statusText: statusText(step.status), onSelect: onSelect))
    }

    private func circleBadge(_ step: LGStepItem, number: Int) -> some View {
        let color: Color = switch step.status {
        case .completed, .active: theme.accent
        case .error: theme.danger
        case .pending: theme.border
        }
        return ZStack {
            // Opaque base so connector lines never show through the translucent badge fill.
            Circle()
                .fill(theme.windowBase)
                .frame(width: 24, height: 24)
            Circle()
                .fill(step.status == .active || step.status == .error ? color : color.opacity(step.status == .completed ? 0.16 : 0.08))
                .frame(width: 24, height: 24)
                .overlay {
                    Circle().strokeBorder(color.opacity(step.status == .pending ? 0.9 : 1), lineWidth: 1.2)
                }
            switch step.status {
            case .completed:
                Image(systemName: "checkmark")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(theme.accent)
            case .error:
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
            case .active:
                Text("\(number)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white)
            case .pending:
                Text("\(number)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

}

private struct LGStepInteraction: ViewModifier {
    let step: LGStepItem
    let index: Int
    let statusText: String
    let onSelect: ((LGStepItem) -> Void)?

    func body(content: Content) -> some View {
        let base = content
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(index + 1). \(step.title)")
            .accessibilityValue(statusText)
        if let onSelect {
            base
                .onTapGesture { onSelect(step) }
                .accessibilityAddTraits(.isButton)
                .accessibilityAddTraits(step.status == .active ? .isSelected : [])
        } else {
            base
        }
    }
}
