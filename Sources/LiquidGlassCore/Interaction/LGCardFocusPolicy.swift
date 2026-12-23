import Foundation

/// Policy determining when grid/list cards mount full interactive focus controls vs lightweight tap targets.
///
/// Keyboard navigation takes priority over scroll suppression so Tab targets are always reachable.
public struct LGCardFocusPolicy: Equatable, Sendable {
    public var isEnabled: Bool
    public let pointerHovered: Bool
    public let pointerScrolling: Bool
    public let keyboardNavigation: Bool
    public var alwaysShowsControls: Bool

    public init(
        isEnabled: Bool = true,
        pointerHovered: Bool,
        pointerScrolling: Bool,
        keyboardNavigation: Bool,
        alwaysShowsControls: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.pointerHovered = pointerHovered
        self.pointerScrolling = pointerScrolling
        self.keyboardNavigation = keyboardNavigation
        self.alwaysShowsControls = alwaysShowsControls
    }

    public var loadsInteractiveContent: Bool {
        isEnabled
            && (keyboardNavigation || alwaysShowsControls || (pointerHovered && !pointerScrolling))
    }

    public var showsHoverFeedback: Bool {
        isEnabled && pointerHovered && !pointerScrolling
    }
}
