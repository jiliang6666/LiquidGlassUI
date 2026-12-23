import LiquidGlassCore
import SwiftUI

/// Central SwiftUI design tokens for the LiquidGlassUI design system.
public enum LG {
    public enum Space {
        public static let xxs: CGFloat = LGDesignMetrics.Space.xxs
        public static let xs: CGFloat = LGDesignMetrics.Space.xs
        public static let sm: CGFloat = LGDesignMetrics.Space.sm
        public static let md: CGFloat = LGDesignMetrics.Space.md
        public static let lg: CGFloat = LGDesignMetrics.Space.lg
        public static let xl: CGFloat = LGDesignMetrics.Space.xl
        public static let xxl: CGFloat = LGDesignMetrics.Space.xxl
    }

    public enum Radius {
        public static let xs: CGFloat = LGDesignMetrics.Radius.xs
        public static let sm: CGFloat = LGDesignMetrics.Radius.sm
        public static let md: CGFloat = LGDesignMetrics.Radius.md
        public static let lg: CGFloat = LGDesignMetrics.Radius.lg
        public static let xl: CGFloat = LGDesignMetrics.Radius.xl
    }

    public enum Layout {
        public static let sidebarWidth: CGFloat = LGDesignMetrics.Layout.sidebarWidth
        public static let sidebarCollapsedWidth: CGFloat = LGDesignMetrics.Layout.sidebarCollapsedWidth
        public static let trailingPanelWidth: CGFloat = LGDesignMetrics.Layout.trailingPanelWidth
        public static let minContentWidth: CGFloat = LGDesignMetrics.Layout.minContentWidth
        public static let minPanelWidth: CGFloat = LGDesignMetrics.Layout.minPanelWidth
        public static let maxPanelWidth: CGFloat = LGDesignMetrics.Layout.maxPanelWidth
        public static let pageBarHeight: CGFloat = LGDesignMetrics.Layout.pageBarHeight
        public static let sheetTopBarHeight: CGFloat = LGDesignMetrics.Layout.sheetTopBarHeight
        public static let sheetTopBarPadding: CGFloat = LGDesignMetrics.Layout.sheetTopBarPadding
        public static let pageSheetWidth: CGFloat = LGDesignMetrics.Layout.pageSheetWidth
        public static let pageSheetHeight: CGFloat = LGDesignMetrics.Layout.pageSheetHeight
        public static let compactSheetWidth: CGFloat = LGDesignMetrics.Layout.compactSheetWidth
        public static let compactSheetHeight: CGFloat = LGDesignMetrics.Layout.compactSheetHeight
        public static let controlHeight: CGFloat = LGDesignMetrics.Layout.controlHeight
        public static let searchMinWidth: CGFloat = LGDesignMetrics.Layout.searchMinWidth
        public static let searchIdealWidth: CGFloat = LGDesignMetrics.Layout.searchIdealWidth
        public static let searchMaxWidth: CGFloat = LGDesignMetrics.Layout.searchMaxWidth
        public static let backSlotWidth: CGFloat = LGDesignMetrics.Layout.backSlotWidth
    }

    public enum Font {
        #if os(macOS)
        public static let largeTitle = SwiftUI.Font.system(size: 26, weight: .semibold, design: .rounded)
        public static let title = SwiftUI.Font.system(size: 17, weight: .semibold)
        public static let body = SwiftUI.Font.system(size: 13)
        public static let callout = SwiftUI.Font.system(size: 12, weight: .medium)
        public static let caption = SwiftUI.Font.system(size: 11)
        public static let metric = SwiftUI.Font.system(size: 20, weight: .semibold).monospacedDigit()
        #else
        public static let largeTitle = SwiftUI.Font.system(size: 26, weight: .semibold, design: .rounded)
        public static let title = SwiftUI.Font.system(size: 18, weight: .semibold)
        public static let body = SwiftUI.Font.system(size: 14)
        public static let callout = SwiftUI.Font.system(size: 13, weight: .medium)
        public static let caption = SwiftUI.Font.system(size: 11)
        public static let metric = SwiftUI.Font.system(size: 22, weight: .semibold, design: .rounded).monospacedDigit()
        #endif
    }

    public enum Motion {
        // Shared curve family: short color/focus changes use the "ease-out" bezier; sliding indicators,
        // content and panels use the "drawer" bezier so everything decelerates the same way.
        public static let focusRing = Animation.timingCurve(0.23, 1, 0.32, 1, duration: LGDesignMetrics.Motion.focusRing)
        public static let hover = Animation.timingCurve(0.23, 1, 0.32, 1, duration: LGDesignMetrics.Motion.hover)
        public static let selection = Animation.timingCurve(0.32, 0.72, 0, 1, duration: LGDesignMetrics.Motion.selection)
        public static let content = Animation.timingCurve(0.32, 0.72, 0, 1, duration: LGDesignMetrics.Motion.content)
        public static let panel = Animation.timingCurve(0.32, 0.72, 0, 1, duration: LGDesignMetrics.Motion.panel)
        public static let inputHover = Animation.spring(response: LGDesignMetrics.Motion.inputHoverResponse, dampingFraction: 0.9)
        public static let switchToggle = Animation.spring(
            response: LGDesignMetrics.Motion.switchResponse,
            dampingFraction: LGDesignMetrics.Motion.switchDamping
        )
    }

    public enum SheetKind: Equatable, Sendable {
        case page
        case compact
        case custom(width: CGFloat, height: CGFloat)

        public var size: CGSize {
            switch self {
            case .page:
                CGSize(width: Layout.pageSheetWidth, height: Layout.pageSheetHeight)
            case .compact:
                CGSize(width: Layout.compactSheetWidth, height: Layout.compactSheetHeight)
            case .custom(let width, let height):
                CGSize(width: width, height: height)
            }
        }
    }
}
