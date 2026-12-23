import SwiftUI

/// Adaptive subtle divider matching the borderless glass design language (0.5pt at 28% opacity).
public struct LGSoftDivider: View {
    public init() {}

    public var body: some View {
        Divider().opacity(0.28)
    }
}
