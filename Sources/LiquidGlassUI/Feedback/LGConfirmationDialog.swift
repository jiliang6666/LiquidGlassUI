import SwiftUI
#if os(macOS)
import AppKit
#endif

public enum LGConfirmationRole: Equatable, Sendable {
    case informational
    case primary
    case destructive

    public var confirmKind: LGButtonKind {
        switch self {
        case .informational, .destructive: .bordered
        case .primary: .prominent
        }
    }
}

public enum LGConfirmationCancelPlacement: Equatable, Sendable {
    case headerClose
    case footer
    case both
}

public extension View {
    /// Presents a themed glass confirmation dialog replacing system alerts with custom focus rules.
    func lgConfirmationDialog(
        _ title: String,
        isPresented: Binding<Bool>,
        message: String,
        confirmTitle: String,
        cancelTitle: String? = nil,
        cancelPlacement: LGConfirmationCancelPlacement = .both,
        role: LGConfirmationRole = .informational,
        onConfirm: @escaping () -> Void = {},
        onCancel: (() -> Void)? = nil
    ) -> some View {
        let resolvedCancel = cancelTitle ?? LGStrings.text("lg.common.cancel", defaultValue: "取消")
        return modifier(
            LGConfirmationDialogModifier(
                title: title,
                isPresented: isPresented,
                message: message,
                confirmTitle: confirmTitle,
                cancelTitle: resolvedCancel,
                cancelPlacement: cancelPlacement,
                role: role,
                onConfirm: onConfirm,
                onCancel: onCancel
            )
        )
    }
}

private struct LGConfirmationDialogModifier: ViewModifier {
    let title: String
    @Binding var isPresented: Bool
    let message: String
    let confirmTitle: String
    let cancelTitle: String?
    let cancelPlacement: LGConfirmationCancelPlacement
    let role: LGConfirmationRole
    let onConfirm: () -> Void
    let onCancel: (() -> Void)?

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        #if os(macOS)
        content.background {
            LGConfirmationDialogPresenterMacOS(
                isPresented: isPresented,
                title: title,
                message: message,
                confirmTitle: confirmTitle,
                cancelTitle: cancelTitle,
                cancelPlacement: cancelPlacement,
                role: role,
                theme: theme,
                colorScheme: colorScheme,
                confirm: {
                    onConfirm()
                    isPresented = false
                },
                cancel: {
                    onCancel?()
                    isPresented = false
                }
            )
            .frame(width: 0, height: 0)
        }
        #else
        content.overlay {
            if isPresented {
                LGConfirmationDialogOverlay(
                    title: title,
                    message: message,
                    confirmTitle: confirmTitle,
                    cancelTitle: cancelTitle,
                    cancelPlacement: cancelPlacement,
                    role: role,
                    onConfirm: {
                        onConfirm()
                        isPresented = false
                    },
                    onCancel: {
                        onCancel?()
                        isPresented = false
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        #endif
    }
}

#if os(macOS)
private struct LGConfirmationDialogPresenterMacOS: NSViewRepresentable {
    let isPresented: Bool
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String?
    let cancelPlacement: LGConfirmationCancelPlacement
    let role: LGConfirmationRole
    let theme: LGThemeTokens
    let colorScheme: ColorScheme
    let confirm: () -> Void
    let cancel: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.windowChanged = { [weak coordinator = context.coordinator] in
            coordinator?.synchronize()
        }
        context.coordinator.anchor = view
        return view
    }

    func updateNSView(_ view: AnchorView, context: Context) {
        context.coordinator.update(
            isPresented: isPresented,
            title: title,
            message: message,
            confirmTitle: confirmTitle,
            cancelTitle: cancelTitle,
            cancelPlacement: cancelPlacement,
            role: role,
            theme: theme,
            colorScheme: colorScheme,
            confirm: confirm,
            cancel: cancel
        )
    }

    static func dismantleNSView(_ view: AnchorView, coordinator: Coordinator) {
        view.windowChanged = nil
        coordinator.dismiss()
    }

    final class AnchorView: NSView {
        var windowChanged: (() -> Void)?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            windowChanged?()
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }

    final class DialogPanel: NSPanel {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { false }
    }

    @MainActor final class Coordinator {
        weak var anchor: AnchorView?
        private var presented = false
        private var title = ""
        private var message = ""
        private var confirmTitle = ""
        private var cancelTitle: String?
        private var cancelPlacement: LGConfirmationCancelPlacement = .both
        private var role: LGConfirmationRole = .informational
        private var theme: LGThemeTokens = .fallback
        private var colorScheme: ColorScheme = .light
        private var confirm: (() -> Void)?
        private var cancel: (() -> Void)?
        private var panel: DialogPanel?
        private var host: NSHostingView<AnyView>?
        private weak var owner: NSWindow?
        private weak var root: NSWindow?
        private var observations: [NSObjectProtocol] = []
        private var keyMonitor: Any?

        func update(
            isPresented: Bool,
            title: String,
            message: String,
            confirmTitle: String,
            cancelTitle: String?,
            cancelPlacement: LGConfirmationCancelPlacement,
            role: LGConfirmationRole,
            theme: LGThemeTokens,
            colorScheme: ColorScheme,
            confirm: @escaping () -> Void,
            cancel: @escaping () -> Void
        ) {
            self.presented = isPresented
            self.title = title
            self.message = message
            self.confirmTitle = confirmTitle
            self.cancelTitle = cancelTitle
            self.cancelPlacement = cancelPlacement
            self.role = role
            self.theme = theme
            self.colorScheme = colorScheme
            self.confirm = confirm
            self.cancel = cancel
            synchronize()
        }

        func synchronize() {
            guard presented, let window = anchor?.window else {
                dismiss()
                return
            }
            if let panel, owner === window {
                host?.rootView = dialogContent()
                updateFrame(panel)
                return
            }

            dismiss()
            owner = window
            var rootWindow = window
            while let parent = rootWindow.sheetParent ?? rootWindow.parent {
                rootWindow = parent
            }
            root = rootWindow

            let dialog = DialogPanel(
                contentRect: rootWindow.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            dialog.isReleasedWhenClosed = false
            dialog.isOpaque = false
            dialog.backgroundColor = .clear
            dialog.hasShadow = false
            dialog.hidesOnDeactivate = false
            dialog.worksWhenModal = true
            dialog.isMovable = false
            dialog.title = title

            let hosting = NSHostingView(rootView: dialogContent())
            hosting.focusRingType = .none
            dialog.contentView = hosting
            panel = dialog
            host = hosting

            window.addChildWindow(dialog, ordered: .above)
            dialog.makeKeyAndOrderFront(nil)
            observeFrame(of: rootWindow)
            observeKeyPresses()
            for closingWindow in window === rootWindow ? [window] : [window, rootWindow] {
                observations.append(
                    NotificationCenter.default.addObserver(
                        forName: NSWindow.willCloseNotification,
                        object: closingWindow,
                        queue: .main
                    ) { [weak self] _ in
                        MainActor.assumeIsolated {
                            self?.presented = false
                            self?.dismiss(restoreFocus: false)
                        }
                    }
                )
            }
        }

        private func dialogContent() -> AnyView {
            AnyView(
                LGConfirmationDialogOverlay(
                    title: title,
                    message: message,
                    confirmTitle: confirmTitle,
                    cancelTitle: cancelTitle,
                    cancelPlacement: cancelPlacement,
                    role: role,
                    onConfirm: { [weak self] in self?.finishConfirm() },
                    onCancel: { [weak self] in self?.finishCancel() }
                )
                .environment(\.lgThemeTokens, theme)
                .preferredColorScheme(colorScheme)
                .lgFocusVisibilityScope()
            )
        }

        private func observeFrame(of window: NSWindow) {
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
                observations.append(
                    NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                        MainActor.assumeIsolated {
                            if let self, let panel = self.panel { self.updateFrame(panel) }
                        }
                    }
                )
            }
        }

        private func updateFrame(_ panel: DialogPanel) {
            guard let root else { return }
            if panel.frame != root.frame { panel.setFrame(root.frame, display: true) }
        }

        private func observeKeyPresses() {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                // AppKit delivers local event monitors synchronously on the main thread.
                nonisolated(unsafe) let localEvent = event
                let handled = MainActor.assumeIsolated {
                    guard self.presented, localEvent.window === self.panel else { return false }
                    if localEvent.keyCode == 53 {
                        self.finishCancel()
                        return true
                    }
                    return false
                }
                return handled ? nil : event
            }
        }

        private func finishConfirm() {
            guard presented else { return }
            presented = false
            let action = confirm
            dismiss()
            action?()
        }

        private func finishCancel() {
            guard presented else { return }
            presented = false
            let action = cancel
            dismiss()
            action?()
        }

        func dismiss(restoreFocus: Bool = true) {
            if let keyMonitor {
                NSEvent.removeMonitor(keyMonitor)
                self.keyMonitor = nil
            }
            for observation in observations {
                NotificationCenter.default.removeObserver(observation)
            }
            observations.removeAll()
            guard let dialog = panel else {
                owner = nil
                root = nil
                return
            }
            let wasKey = dialog.isKeyWindow
            dialog.parent?.removeChildWindow(dialog)
            dialog.orderOut(nil)
            dialog.close()
            panel = nil
            host = nil
            if restoreFocus, wasKey, let owner, owner.isVisible {
                owner.makeKey()
            }
            owner = nil
            root = nil
        }
    }
}
#endif

private struct LGConfirmationDialogOverlay: View {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String?
    let cancelPlacement: LGConfirmationCancelPlacement
    let role: LGConfirmationRole
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @Environment(\.lgThemeTokens) private var theme
    @FocusState private var cancelFocused: Bool
    @FocusState private var confirmFocused: Bool

    private var confirmTint: Color? {
        switch role {
        case .informational: nil
        case .primary: theme.accent
        case .destructive: theme.danger
        }
    }

    private var showsHeaderClose: Bool {
        cancelTitle != nil && (cancelPlacement == .headerClose || cancelPlacement == .both)
    }

    private var showsFooterCancel: Bool {
        cancelTitle != nil && (cancelPlacement == .footer || cancelPlacement == .both)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.24)
                .ignoresSafeArea()
                .onTapGesture {
                    if cancelTitle != nil { onCancel() }
                }
            card
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityAddTraits(.isModal)
        .onAppear(perform: focusInitialButton)
        #if os(macOS)
        .onExitCommand(perform: onCancel)
        #endif
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Text(title)
                    .font(LG.Font.title)
                Spacer(minLength: 12)
                if showsHeaderClose, let cancelTitle {
                    LGFocusButton(
                        cornerRadius: LG.Radius.sm,
                        accessibilityText: cancelTitle,
                        chrome: LGFocusChrome(cornerRadius: LG.Radius.sm, minWidth: 26, minHeight: 26),
                        focus: $cancelFocused,
                        action: onCancel
                    ) { _ in
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(theme.icon)
                            .frame(width: 26, height: 26)
                            .contentShape(Rectangle())
                    }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel(cancelTitle)
                }
            }

            Text(message)
                .font(LG.Font.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Spacer(minLength: 0)
                if showsFooterCancel, let cancelTitle {
                    LGFocusButton(
                        accessibilityText: cancelTitle,
                        kind: .bordered,
                        focus: showsHeaderClose ? nil : $cancelFocused,
                        action: onCancel
                    ) { _ in
                        Text(cancelTitle)
                    }
                    .keyboardShortcut(.cancelAction)
                }
                LGFocusButton(
                    accessibilityText: confirmTitle,
                    kind: role.confirmKind,
                    tint: confirmTint,
                    focus: $confirmFocused,
                    action: onConfirm
                ) { _ in
                    if role == .destructive {
                        Text(confirmTitle).foregroundStyle(theme.danger)
                    } else {
                        Text(confirmTitle)
                    }
                }
            }
        }
        .padding(22)
        .frame(maxWidth: 440, alignment: .leading)
        .lgPopoverGlass(radius: LG.Radius.xl)
        .padding(LG.Space.lg)
    }

    private func focusInitialButton() {
        Task { @MainActor in
            await Task.yield()
            if cancelTitle != nil {
                cancelFocused = true
            } else {
                confirmFocused = true
            }
        }
    }
}
