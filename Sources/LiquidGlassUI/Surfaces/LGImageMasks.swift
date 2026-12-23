import SwiftUI

public extension View {
    /// Seamless transparent bottom mask for hero backdrops so media fades directly into the flowing canvas.
    func lgSeamlessBottomFade() -> some View {
        mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black, location: 0.52),
                    .init(color: .black.opacity(0.32), location: 0.82),
                    .init(color: .clear, location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}
