import SwiftUI

/// Transparent toolbar backing with an optional hairline separator.
private struct LGToolbarSurfaceModifier: ViewModifier {
    var showsHairline: Bool
    @Environment(\.lgThemeTokens) private var theme

    func body(content: Content) -> some View {
        content
            .background { Color.clear }
            .overlay(alignment: .bottom) {
                if showsHairline {
                    Rectangle()
                        .fill(theme.border.opacity(0.28))
                        .frame(height: 0.5)
                }
            }
    }
}

public extension View {
    func lgToolbarSurface(showsHairline: Bool = false) -> some View {
        modifier(LGToolbarSurfaceModifier(showsHairline: showsHairline))
    }
}
