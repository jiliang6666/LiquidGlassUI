import Foundation

/// Pure Foundation design metrics shared across platforms and exportable without SwiftUI.
public enum LGDesignMetrics {
    public enum Space {
        public static let xxs: Double = 4
        public static let xs: Double = 6
        public static let sm: Double = 8
        public static let md: Double = 12
        public static let lg: Double = 16
        public static let xl: Double = 24
        public static let xxl: Double = 32
    }

    public enum Radius {
        public static let xs: Double = 6
        public static let sm: Double = 8
        public static let md: Double = 12
        public static let lg: Double = 16
        public static let xl: Double = 22
    }

    public enum Motion {
        public static let focusRing: Double = 0.12
        public static let hover: Double = 0.14
        public static let selection: Double = 0.16
        public static let content: Double = 0.18
        public static let panel: Double = 0.22
        public static let inputHoverResponse: Double = 0.25
        public static let switchResponse: Double = 0.26
        public static let switchDamping: Double = 0.85
        public static let driftCycle: Double = 20.0
    }

    public enum Layout {
        public static let sidebarWidth: Double = 168
        public static let sidebarCollapsedWidth: Double = 74
        public static let trailingPanelWidth: Double = 320
        public static let minContentWidth: Double = 520
        public static let minPanelWidth: Double = 280
        public static let maxPanelWidth: Double = 480
        public static let pageBarHeight: Double = 60
        public static let sheetTopBarHeight: Double = 56
        public static let sheetTopBarPadding: Double = 20
        public static let pageSheetWidth: Double = 960
        public static let pageSheetHeight: Double = 640
        public static let compactSheetWidth: Double = 520
        public static let compactSheetHeight: Double = 460
        public static let controlHeight: Double = 34
        public static let searchMinWidth: Double = 180
        public static let searchIdealWidth: Double = 240
        public static let searchMaxWidth: Double = 280
        public static let backSlotWidth: Double = 30
    }

    public enum Pagination {
        public static let defaultPageSize = 20
        public static let defaultOptions: [Int] = [20, 50, 100]
    }
}
