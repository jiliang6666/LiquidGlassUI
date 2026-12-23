import SwiftUI

/// Configurable column metrics shared by settings forms.
public enum LGSettingsFormMetrics {
    public static let defaultLabelColumn: CGFloat = 184
    public static let defaultInputWidth: CGFloat = 320
}

/// Choice card press-state style delegating hover and keyboard focus to `LGFocusButton`.
public struct LGSettingsChoiceButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ChoiceBody(configuration: configuration)
    }

    private struct ChoiceBody: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
                .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.9), value: configuration.isPressed)
        }
    }
}
