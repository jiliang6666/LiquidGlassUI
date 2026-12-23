import LiquidGlassCore
import Observation
import SwiftUI

/// Payload describing one transient floating glass toast notification.
public struct LGToastItem: Identifiable, Equatable {
    public let id: UUID
    public let message: String
    public var tone: LGStatusTone
    public var actionTitle: String?
    public var duration: Duration
    public let onAction: (@MainActor () -> Void)?

    public init(
        id: UUID = UUID(),
        message: String,
        tone: LGStatusTone = .info,
        actionTitle: String? = nil,
        duration: Duration = .seconds(3.2),
        onAction: (@MainActor () -> Void)? = nil
    ) {
        self.id = id
        self.message = message
        self.tone = tone
        self.actionTitle = actionTitle
        self.duration = duration
        self.onAction = onAction
    }

    public static func == (lhs: LGToastItem, rhs: LGToastItem) -> Bool {
        lhs.id == rhs.id && lhs.message == rhs.message && lhs.tone == rhs.tone && lhs.actionTitle == rhs.actionTitle
    }
}

/// Observable toast presenter managing auto-dismiss timers cleanly.
@MainActor
@Observable
public final class LGToastManager {
    public private(set) var current: LGToastItem?
    private var dismissTask: Task<Void, Never>?

    public init() {}

    public func show(
        _ message: String,
        tone: LGStatusTone = .info,
        actionTitle: String? = nil,
        duration: Duration = .seconds(3.2),
        onAction: (@MainActor () -> Void)? = nil
    ) {
        show(
            LGToastItem(
                message: message,
                tone: tone,
                actionTitle: actionTitle,
                duration: duration,
                onAction: onAction
            )
        )
    }

    public func show(_ item: LGToastItem) {
        dismissTask?.cancel()
        current = item
        guard item.duration > .zero else { return }
        let targetID = item.id
        dismissTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: item.duration)
            } catch {
                return
            }
            guard !Task.isCancelled, let self, self.current?.id == targetID else { return }
            self.current = nil
        }
    }

    public func dismiss() {
        dismissTask?.cancel()
        dismissTask = nil
        current = nil
    }
}

/// Floating glass toast pill styled with `.lgFloatingGlass(tone: .adaptive)`.
public struct LGToastView: View {
    public let item: LGToastItem
    public let onDismiss: () -> Void

    @Environment(\.lgThemeTokens) private var theme

    public init(item: LGToastItem, onDismiss: @escaping () -> Void) {
        self.item = item
        self.onDismiss = onDismiss
    }

    public var body: some View {
        let tint = theme.statusColor(for: item.tone)
        HStack(spacing: LG.Space.sm) {
            Image(systemName: item.tone.lgSymbolName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)

            Text(item.message)
                .font(LG.Font.callout)
                .foregroundStyle(.primary)
                .lineLimit(2)

            if let actionTitle = item.actionTitle, let onAction = item.onAction {
                LGPillButton(actionTitle, tone: .accent) {
                    onAction()
                    onDismiss()
                }
            }

            LGIconButton(
                systemImage: "xmark",
                label: LGStrings.text("lg.toast.dismiss", defaultValue: "关闭提示"),
                tooltip: "",
                size: 22,
                action: onDismiss
            )
        }
        .padding(.leading, LG.Space.md)
        .padding(.trailing, LG.Space.sm)
        .padding(.vertical, LG.Space.sm)
        .lgFloatingGlass(in: Capsule(), tone: .adaptive, tint: tint.opacity(0.14))
        .shadow(color: .black.opacity(theme.isDark ? 0.34 : 0.12), radius: 14, y: 6)
        .accessibilityElement(children: .contain)
    }
}

private struct LGToastHostModifier: ViewModifier {
    let manager: LGToastManager
    let alignment: Alignment
    let bottomPadding: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay(alignment: alignment) {
            if let item = manager.current {
                LGToastView(item: item, onDismiss: { manager.dismiss() })
                    .padding(.horizontal, LG.Space.lg)
                    .padding(alignment.vertical == .top ? .top : .bottom, bottomPadding)
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .move(edge: alignment.vertical == .top ? .top : .bottom).combined(with: .opacity)
                    )
                    .zIndex(LGLayer.toast)
            }
        }
        .animation(reduceMotion ? nil : LG.Motion.panel, value: manager.current?.id)
    }
}

public extension View {
    func lgToastHost(
        manager: LGToastManager,
        alignment: Alignment = .bottom,
        bottomPadding: CGFloat = 20
    ) -> some View {
        modifier(LGToastHostModifier(manager: manager, alignment: alignment, bottomPadding: bottomPadding))
    }
}
