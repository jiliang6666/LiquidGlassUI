import SwiftUI

public enum LGDialogSize: Sendable {
    case small
    case medium
    case large

    var maxWidth: CGFloat {
        switch self {
        case .small: 380
        case .medium: 540
        case .large: 760
        }
    }
}

private struct LGDialogModifier<DialogContent: View, Footer: View>: ViewModifier {
    @Binding var isPresented: Bool
    let title: String
    let size: LGDialogSize
    let dismissOnBackdropTap: Bool
    @ViewBuilder let dialogContent: () -> DialogContent
    @ViewBuilder let footer: () -> Footer

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay {
                if isPresented {
                    ZStack {
                        Color.black.opacity(0.26)
                            .ignoresSafeArea()
                            .onTapGesture {
                                if dismissOnBackdropTap { isPresented = false }
                            }
                            .transition(.opacity)

                        VStack(alignment: .leading, spacing: 0) {
                            LGSheetTopBar(
                                leading: {
                                    Text(title).font(LG.Font.title)
                                },
                                closeAction: { isPresented = false }
                            )
                            ScrollView {
                                dialogContent()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(LG.Space.lg)
                            }
                            .frame(maxHeight: 460)
                            if Footer.self != EmptyView.self {
                                LGSoftDivider()
                                HStack {
                                    Spacer(minLength: 0)
                                    footer()
                                }
                                .padding(.horizontal, LG.Space.lg)
                                .padding(.vertical, LG.Space.md)
                            }
                        }
                        .frame(maxWidth: size.maxWidth)
                        .lgPopoverGlass(radius: LG.Radius.xl)
                        .padding(LG.Space.xl)
                        .transition(reduceMotion ? .opacity : LGMotion.scaleFadeTransition)
                    }
                    #if os(macOS)
                    .onExitCommand { isPresented = false }
                    #endif
                    .zIndex(LGLayer.modal)
                }
            }
            .animation(reduceMotion ? nil : LG.Motion.panel, value: isPresented)
    }
}

public extension View {
    /// Presents a general-purpose frosted glass modal dialog with arbitrary content and footer.
    func lgDialog<DialogContent: View, Footer: View>(
        isPresented: Binding<Bool>,
        title: String,
        size: LGDialogSize = .medium,
        dismissOnBackdropTap: Bool = true,
        @ViewBuilder content: @escaping () -> DialogContent,
        @ViewBuilder footer: @escaping () -> Footer = { EmptyView() }
    ) -> some View {
        modifier(
            LGDialogModifier(
                isPresented: isPresented,
                title: title,
                size: size,
                dismissOnBackdropTap: dismissOnBackdropTap,
                dialogContent: content,
                footer: footer
            )
        )
    }
}

private struct LGDrawerModifier<DrawerContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let edge: Edge
    let title: String?
    let breadth: CGFloat
    @ViewBuilder let drawerContent: () -> DrawerContent

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var alignment: Alignment {
        switch edge {
        case .leading: .leading
        case .trailing: .trailing
        case .top: .top
        case .bottom: .bottom
        }
    }

    private var isHorizontal: Bool { edge == .leading || edge == .trailing }

    func body(content: Content) -> some View {
        content
            .overlay {
                if isPresented {
                    ZStack(alignment: alignment) {
                        Color.black.opacity(0.24)
                            .ignoresSafeArea()
                            .onTapGesture { isPresented = false }
                            .transition(.opacity)

                        VStack(spacing: 0) {
                            if let title {
                                LGSheetTopBar(
                                    leading: { Text(title).font(LG.Font.title) },
                                    closeAction: { isPresented = false }
                                )
                            }
                            ScrollView {
                                drawerContent()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(LG.Space.lg)
                            }
                        }
                        .frame(
                            width: isHorizontal ? breadth : nil,
                            height: isHorizontal ? nil : breadth
                        )
                        .frame(
                            maxWidth: isHorizontal ? breadth : .infinity,
                            maxHeight: isHorizontal ? .infinity : breadth
                        )
                        .lgPopoverGlass(radius: LG.Radius.xl)
                        .padding(LG.Space.sm)
                        .transition(reduceMotion ? .opacity : LGMotion.slideTransition(from: edge))
                    }
                    #if os(macOS)
                    .onExitCommand { isPresented = false }
                    #endif
                    .zIndex(LGLayer.modal - 10)
                }
            }
            .animation(reduceMotion ? nil : LG.Motion.panel, value: isPresented)
    }
}

public extension View {
    /// Slides in a frosted glass drawer panel from any window edge (`leading / trailing / top / bottom`).
    func lgDrawer<DrawerContent: View>(
        isPresented: Binding<Bool>,
        edge: Edge = .trailing,
        title: String? = nil,
        size: CGFloat = 340,
        @ViewBuilder content: @escaping () -> DrawerContent
    ) -> some View {
        modifier(
            LGDrawerModifier(
                isPresented: isPresented,
                edge: edge,
                title: title,
                breadth: size,
                drawerContent: content
            )
        )
    }
}
