import Observation
import SwiftUI

/// Non-reactive scroll position anchor for paginated grids and collections.
@MainActor
@Observable
public final class LGCardScrollAnchor {
    @ObservationIgnored public var id: String?

    public init(id: String? = nil) {
        self.id = id
    }
}

/// Switches a card between a lightweight tap target and full interactive focus controls on demand.
public struct LGCardInteractionLayer<InteractiveContent: View>: View {
    public let loadsInteractiveContent: Bool
    public let accessibilityLabel: String
    public var accessibilityValue: String?
    public var accessibilityHint: String?
    public var isSelected: Bool
    public let action: () -> Void
    @ViewBuilder public var interactiveContent: () -> InteractiveContent

    public init(
        loadsInteractiveContent: Bool,
        accessibilityLabel: String,
        accessibilityValue: String? = nil,
        accessibilityHint: String? = nil,
        isSelected: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder interactiveContent: @escaping () -> InteractiveContent
    ) {
        self.loadsInteractiveContent = loadsInteractiveContent
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityValue = accessibilityValue
        self.accessibilityHint = accessibilityHint
        self.isSelected = isSelected
        self.action = action
        self.interactiveContent = interactiveContent
    }

    public var body: some View {
        if loadsInteractiveContent {
            interactiveContent()
        } else {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: action)
                .accessibilityElement()
                .accessibilityLabel(accessibilityLabel)
                .accessibilityValue(accessibilityValue ?? "")
                .accessibilityHint(accessibilityHint ?? "")
                .accessibilityAddTraits(.isButton)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityAction { action() }
        }
    }
}
