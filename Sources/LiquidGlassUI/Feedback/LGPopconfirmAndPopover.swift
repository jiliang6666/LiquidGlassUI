import SwiftUI

/// Lightweight anchor-attached glass confirmation bubble.
public struct LGPopconfirm<Trigger: View>: View {
    public let title: String
    public var confirmTitle: String?
    public var cancelTitle: String?
    public var isDestructive: Bool
    public var tint: Color?
    public let onConfirm: () -> Void
    @ViewBuilder public var trigger: () -> Trigger

    @State private var isOpen = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        title: String,
        confirmTitle: String? = nil,
        cancelTitle: String? = nil,
        isDestructive: Bool = true,
        tint: Color? = nil,
        onConfirm: @escaping () -> Void,
        @ViewBuilder trigger: @escaping () -> Trigger
    ) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.isDestructive = isDestructive
        self.tint = tint
        self.onConfirm = onConfirm
        self.trigger = trigger
    }

    public var body: some View {
        let iconTint = isDestructive ? theme.warning : overrides.resolvedTint(explicit: tint, fallback: theme.info)
        let pad = config.scaledSpace(LG.Space.md)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        Button { isOpen.toggle() } label: {
            trigger()
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: LG.Space.md) {
                HStack(spacing: LG.Space.xs) {
                    Image(systemName: isDestructive ? "exclamationmark.triangle.fill" : "questionmark.circle.fill")
                        .foregroundStyle(iconTint)
                    Text(title)
                        .font(.system(size: config.scaledFont(12), weight: .medium, design: config.fontDesign))
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: LG.Space.xs) {
                    Spacer(minLength: 16)
                    LGPillButton(cancelTitle ?? LGStrings.text("lg.common.cancel", defaultValue: "取消"), tone: .neutral) { isOpen = false }
                    LGPillButton(confirmTitle ?? LGStrings.text("lg.common.confirm", defaultValue: "确认"), tone: isDestructive ? .danger : .accent) {
                        isOpen = false
                        onConfirm()
                    }
                }
            }
            .padding(contentInsets)
            .frame(minWidth: 210, maxWidth: 280)
            .lgPopoverBody()
        }
    }
}

/// Declarative glass popover trigger wrapping any arbitrary popover content.
public struct LGPopover<Trigger: View, PopoverContent: View>: View {
    public var arrowEdge: Edge
    @ViewBuilder public var trigger: () -> Trigger
    @ViewBuilder public var content: () -> PopoverContent

    @State private var isOpen = false
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        arrowEdge: Edge = .bottom,
        @ViewBuilder trigger: @escaping () -> Trigger,
        @ViewBuilder content: @escaping () -> PopoverContent
    ) {
        self.arrowEdge = arrowEdge
        self.trigger = trigger
        self.content = content
    }

    public var body: some View {
        let pad = config.scaledSpace(LG.Space.md)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad))
        Button { isOpen.toggle() } label: {
            trigger()
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isOpen, arrowEdge: arrowEdge) {
            content()
                .padding(contentInsets)
                .lgPopoverBody()
        }
    }
}
