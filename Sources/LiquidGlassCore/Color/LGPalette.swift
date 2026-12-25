import Foundation

/// A curated pigment palette definition used to derive light and dark semantic colors.
public struct LGPalette: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let primary: LGColor
    public let secondary: LGColor
    public let companions: [LGColor]
    public let paper: LGColor
    public let sourceSwatches: [LGColor]

    /// Optional palette-tuned semantic defaults (fall back cleanly in `LGThemeResolver` when nil).
    public let cardTint: LGColor?
    public let highlight: LGColor?
    public let chartTertiary: LGColor?
    public let chartQuaternary: LGColor?
    public let info: LGColor?
    public let success: LGColor?
    public let warning: LGColor?
    public let danger: LGColor?

    public init(
        id: String,
        name: String,
        subtitle: String,
        primary: LGColor,
        secondary: LGColor,
        companions: [LGColor],
        paper: LGColor,
        sourceSwatches: [LGColor]? = nil,
        cardTint: LGColor? = nil,
        highlight: LGColor? = nil,
        chartTertiary: LGColor? = nil,
        chartQuaternary: LGColor? = nil,
        info: LGColor? = nil,
        success: LGColor? = nil,
        warning: LGColor? = nil,
        danger: LGColor? = nil
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.primary = primary
        self.secondary = secondary
        self.companions = companions
        self.paper = paper
        self.sourceSwatches = sourceSwatches ?? ([primary, secondary] + companions + [paper])
        self.cardTint = cardTint
        self.highlight = highlight
        self.chartTertiary = chartTertiary
        self.chartQuaternary = chartQuaternary
        self.info = info
        self.success = success
        self.warning = warning
        self.danger = danger
    }
}

/// Built-in mineral/ink and contemporary color-blocked palette catalog with thread-safe custom registration.
public enum LGPaletteCatalog {
    public static let defaultID = "yunshan"

    public static let builtIn: [LGPalette] = [
        // MARK: 典雅矿彩（8 套经典）
        make(
            "bixiu", "碧岫流金", "青碧 · 浅绿 · 淡金",
            primary: "#1F8A80", secondary: "#5FC4B4",
            companions: ["#A9E3CB", "#E3F2B6", "#F7E08A"], paper: "#FAF5DD",
            cardTint: "#E9F5EE", highlight: "#C88A16",
            chartTertiary: "#C98C28", chartQuaternary: "#4B6FA8",
            info: "#2A7A9E", success: "#2A845A", warning: "#B6730D", danger: "#B84248"
        ),
        make(
            "zhexia", "赭霞凝露", "赭粉 · 杏白 · 暖金",
            primary: "#8A5A55", secondary: "#C98C86",
            companions: ["#E2B9AC", "#F2DDD0", "#D4A86A"], paper: "#F6EDE3",
            cardTint: "#F4E8E0", highlight: "#B87A24",
            chartTertiary: "#B88438", chartQuaternary: "#4F7D82",
            info: "#3D6F96", success: "#437E59", warning: "#AD6A12", danger: "#B43C44"
        ),
        make(
            "yunshan", "云山积雪", "黛蓝 · 蓝灰 · 雪白",
            primary: "#1F4577", secondary: "#5B86C0",
            companions: ["#8FC3E0", "#CFE6EE", "#B2BCCB"], paper: "#F0F4F1",
            cardTint: "#E8F0F6", highlight: "#C27D1E",
            chartTertiary: "#2E8A86", chartQuaternary: "#8258A8",
            info: "#2E70A6", success: "#318054", warning: "#A8660C", danger: "#B53D47"
        ),
        make(
            "qinglan", "青岚紫烟", "青碧 · 烟紫 · 米金",
            primary: "#137F8C", secondary: "#7A5FB0",
            companions: ["#1B4A5C", "#3FC0BF", "#BE9AD0", "#EBC27A"], paper: "#F6F1E5",
            cardTint: "#ECF2F3", highlight: "#C48622",
            chartTertiary: "#C78B28", chartQuaternary: "#B84E6F",
            info: "#23789C", success: "#2B825E", warning: "#B06C10", danger: "#B53E54"
        ),
        make(
            "qiuya", "秋崖照晚", "深赭 · 浅金 · 灰橄榄",
            primary: "#7F4126", secondary: "#C26A3C",
            companions: ["#E8A24E", "#F2C97C", "#A69466"], paper: "#F5E6CB",
            cardTint: "#F3E4CC", highlight: "#B86E14",
            chartTertiary: "#587D4E", chartQuaternary: "#3B6C8A",
            info: "#356B8C", success: "#4A7E4B", warning: "#A95E08", danger: "#AE3432"
        ),
        make(
            "jiangxue", "绛雪疏影", "绛红 · 淡粉 · 雪色",
            primary: "#9A2E58", secondary: "#D2587A",
            companions: ["#4A2040", "#EFA0B6", "#D0AE72"], paper: "#F2D9DE",
            cardTint: "#F5E6EA", highlight: "#B88424",
            chartTertiary: "#B88A38", chartQuaternary: "#3D6C94",
            info: "#3B6B9A", success: "#3A7E5C", warning: "#AD6A10", danger: "#B82E42"
        ),
        make(
            "yanluo", "烟萝映棠", "烟紫 · 棠粉 · 素白",
            primary: "#6E589E", secondary: "#C47D99",
            companions: ["#4B3E6A", "#C2B0E0", "#E3D9F0"], paper: "#F5EDF0",
            cardTint: "#EFEAF5", highlight: "#C4822A",
            chartTertiary: "#2E8A8C", chartQuaternary: "#C28632",
            info: "#3E70A6", success: "#3A8262", warning: "#AF6C12", danger: "#B83D58"
        ),
        make(
            "songfeng", "松风留白", "墨绿 · 灰绿 · 米纸",
            primary: "#2A5A45", secondary: "#6FA07C",
            companions: ["#B4CBA6", "#DDE8CB", "#C5A869"], paper: "#F3EEDD",
            cardTint: "#ECF0E4", highlight: "#B48422",
            chartTertiary: "#B6862C", chartQuaternary: "#4B6E8C",
            info: "#346F8F", success: "#2B7D52", warning: "#A66A10", danger: "#B23E3E"
        ),

        // MARK: 现代美学与艺术撞色（6 套扩展）
        make(
            "canglan", "苍澜炽金", "深海钴蓝 · 炽烈流金 · 冰湖青",
            primary: "#1A3E78", secondary: "#C87A1E",
            companions: ["#3BA6B8", "#E6B86A", "#8FB5DB"], paper: "#F2F4F8",
            cardTint: "#EAF0F7", highlight: "#CC7B14",
            chartTertiary: "#228A9E", chartQuaternary: "#C24E42",
            info: "#246CA8", success: "#278260", warning: "#BD7010", danger: "#BC3B3E"
        ),
        make(
            "feicui", "翡翠丹朱", "孔雀翡翠 · 丹朱赤红 · 鎏金",
            primary: "#146B5E", secondary: "#C4453A",
            companions: ["#6CC4B0", "#E6B65C", "#E89A8E"], paper: "#F3F5F2",
            cardTint: "#EBF3EF", highlight: "#C68618",
            chartTertiary: "#C48A20", chartQuaternary: "#445E9C",
            info: "#2B7296", success: "#1D7F5C", warning: "#B8720C", danger: "#BE3732"
        ),
        make(
            "muxiao", "暮霄流紫", "暮夜靛紫 · 落霞珊瑚 · 湖水青",
            primary: "#4C3896", secondary: "#D45650",
            companions: ["#2A9D9E", "#E6B056", "#B6A6E6"], paper: "#F4F1F8",
            cardTint: "#EFEBF7", highlight: "#D08420",
            chartTertiary: "#1E8C90", chartQuaternary: "#CA8622",
            info: "#386CAE", success: "#288568", warning: "#BE7414", danger: "#C43B4B"
        ),
        make(
            "moyu", "墨羽松石", "玄墨青灰 · 绿松石青 · 琥珀铜",
            primary: "#2C3A47", secondary: "#1A8E92",
            companions: ["#C97A2E", "#8EA3B5", "#8ED1CE"], paper: "#F1F3F5",
            cardTint: "#EAEFF2", highlight: "#BE6F22",
            chartTertiary: "#BC6E24", chartQuaternary: "#824A86",
            info: "#2A7298", success: "#278062", warning: "#B56A16", danger: "#B53D44"
        ),
        make(
            "liuli", "琉璃青橙", "琉璃群青 · 澄橘暖阳 · 碧青",
            primary: "#2552B8", secondary: "#D46422",
            companions: ["#229682", "#88A8EA", "#F0B680"], paper: "#F5F3EF",
            cardTint: "#EEF1F8", highlight: "#CE6E18",
            chartTertiary: "#1C8876", chartQuaternary: "#7848AE",
            info: "#2668B2", success: "#228264", warning: "#C26A10", danger: "#BE3A40"
        ),
        make(
            "shanhu", "珊瑚海盐", "珊瑚玫橘 · 海盐青蓝 · 鼠尾草绿",
            primary: "#C24E4A", secondary: "#267496",
            companions: ["#4B8F6C", "#F0A89E", "#96C8DC"], paper: "#F7F3F0",
            cardTint: "#F5ECE8", highlight: "#C2841E",
            chartTertiary: "#3A8260", chartQuaternary: "#7C529E",
            info: "#28729A", success: "#34805C", warning: "#B67212", danger: "#BA3638"
        ),

        // MARK: 淡雅浅色（2 套低饱和柔雾留白）
        make(
            "suwu", "素雾微光", "雾白青灰 · 晨露蓝 · 软银",
            primary: "#8EA6B5", secondary: "#BDCBD4",
            companions: ["#DCE4EA", "#EAF0F4", "#C8D2D9"], paper: "#F8FAFB",
            cardTint: "#F3F6F8", highlight: "#9E8E76",
            chartTertiary: "#7D9E9E", chartQuaternary: "#9496AD",
            info: "#5C82A0", success: "#5E8C76", warning: "#9F8054", danger: "#AB6B70"
        ),
        make(
            "ruanmi", "暖杏轻纱", "米白亚麻 · 浅燕麦 · 柔雾杏",
            primary: "#BEA797", secondary: "#DCD0C5",
            companions: ["#ECE4DC", "#F4EFEA", "#D5CCC2"], paper: "#FBF9F6",
            cardTint: "#F8F4F0", highlight: "#AA8F70",
            chartTertiary: "#849B8E", chartQuaternary: "#A0909D",
            info: "#68849C", success: "#648A74", warning: "#A38252", danger: "#AC6D6A"
        ),
    ]

    private static let builtInByID: [String: LGPalette] = Dictionary(
        uniqueKeysWithValues: builtIn.map { ($0.id, $0) }
    )

    /// All available palettes (built-in followed by host-registered custom palettes).
    public static var all: [LGPalette] {
        registry.all()
    }

    public static func palette(id: String) -> LGPalette? {
        if let found = builtInByID[id] { return found }
        return registry.palette(id: id)
    }

    /// Registers or replaces a custom palette for the current process.
    /// Built-in palette identifiers cannot be overwritten.
    public static func register(_ palette: LGPalette) {
        guard builtInByID[palette.id] == nil else { return }
        registry.register(palette)
    }

    /// Removes all host-registered custom palettes (primarily for test isolation).
    public static func resetCustomPalettes() {
        registry.reset()
    }

    /// Migrates a legacy single background hex color to the perceptually nearest palette paper color.
    public static func migratedID(legacyLightBackground: String?) -> String {
        guard let legacyLightBackground, let color = LGColor(hex: legacyLightBackground) else {
            return defaultID
        }
        return all.min { lhs, rhs in
            color.perceptualDistanceSquared(to: lhs.paper) < color.perceptualDistanceSquared(to: rhs.paper)
        }?.id ?? defaultID
    }

    private static let registry = CustomPaletteRegistry()

    private final class CustomPaletteRegistry: @unchecked Sendable {
        // Synchronizes access to `custom` across threads.
        private let lock = NSLock()
        private var custom: [LGPalette] = []

        func all() -> [LGPalette] {
            lock.lock()
            defer { lock.unlock() }
            return custom.isEmpty ? builtIn : (builtIn + custom)
        }

        func palette(id: String) -> LGPalette? {
            lock.lock()
            defer { lock.unlock() }
            return custom.first { $0.id == id }
        }

        func register(_ palette: LGPalette) {
            lock.lock()
            defer { lock.unlock() }
            if let index = custom.firstIndex(where: { $0.id == palette.id }) {
                custom[index] = palette
            } else {
                custom.append(palette)
            }
        }

        func reset() {
            lock.lock()
            defer { lock.unlock() }
            custom.removeAll()
        }
    }

    private static func make(
        _ id: String,
        _ name: String,
        _ subtitle: String,
        primary: String,
        secondary: String,
        companions: [String],
        paper: String,
        cardTint: String? = nil,
        highlight: String? = nil,
        chartTertiary: String? = nil,
        chartQuaternary: String? = nil,
        info: String? = nil,
        success: String? = nil,
        warning: String? = nil,
        danger: String? = nil
    ) -> LGPalette {
        let colors = ([primary, secondary] + companions + [paper]).compactMap(LGColor.init(hex:))
        precondition(colors.count == companions.count + 3, "Invalid built-in palette hex values for \(id)")
        return LGPalette(
            id: id,
            name: name,
            subtitle: subtitle,
            primary: colors[0],
            secondary: colors[1],
            companions: Array(colors.dropFirst(2).dropLast()),
            paper: colors.last!,
            sourceSwatches: colors,
            cardTint: cardTint.flatMap(LGColor.init(hex:)),
            highlight: highlight.flatMap(LGColor.init(hex:)),
            chartTertiary: chartTertiary.flatMap(LGColor.init(hex:)),
            chartQuaternary: chartQuaternary.flatMap(LGColor.init(hex:)),
            info: info.flatMap(LGColor.init(hex:)),
            success: success.flatMap(LGColor.init(hex:)),
            warning: warning.flatMap(LGColor.init(hex:)),
            danger: danger.flatMap(LGColor.init(hex:))
        )
    }
}
