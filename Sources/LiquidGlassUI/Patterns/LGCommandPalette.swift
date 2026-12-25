import Foundation
import LiquidGlassCore
import Observation
import SwiftUI

// MARK: - Pure-Swift Fuzzy Matcher

/// Result of a fuzzy match containing its ranking score and matched character indices in the target string.
public struct LGFuzzyMatch: Equatable, Sendable {
    public let score: Int
    public let matchedIndices: [Int]

    public init(score: Int, matchedIndices: [Int]) {
        self.score = score
        self.matchedIndices = matchedIndices
    }
}

/// Pure-Swift fuzzy string matcher rewarding prefix matches, consecutive character runs,
/// and word-boundary hits (whitespace, punctuation, and camelCase transitions).
public enum LGFuzzy {
    private static let boundaryDelimiters: Set<Character> = [" ", "-", "_", "/", ".", ":", "(", "["]

    /// Matches `query` as a case-insensitive subsequence of `target`, returning the highest-scoring
    /// alignment and its 0-based character indices, or `nil` if `target` does not contain `query`.
    public static func match(query rawQuery: String, target: String) -> LGFuzzyMatch? {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return LGFuzzyMatch(score: 0, matchedIndices: [])
        }
        let prepared = PreparedQuery(trimmed: query)
        return match(prepared: prepared, target: target)
    }

    private struct PreparedQuery {
        let isASCII: Bool
        let isSingleScalar: Bool
        let asciiBytes: [UInt8]
        let lowerScalars: [UInt32]
        let lowerChars: [Character]

        init(trimmed: String) {
            let lower = trimmed.lowercased()
            let ascii = trimmed.utf8.allSatisfy { $0 < 0x80 }
            let chars = Array(lower)
            let scalars = lower.unicodeScalars.map(\.value)
            self.isASCII = ascii
            self.isSingleScalar = scalars.count == chars.count
            self.asciiBytes = ascii ? Array(lower.utf8) : []
            self.lowerScalars = scalars
            self.lowerChars = chars
        }
    }

    @inline(__always)
    private static func asciiLower(_ byte: UInt8) -> UInt8 {
        (byte >= 65 && byte <= 90) ? (byte &+ 32) : byte
    }

    @inline(__always)
    private static func isASCIIBoundaryDelimiter(_ byte: UInt8) -> Bool {
        switch byte {
        case 32, 45, 95, 47, 46, 58, 40, 91: true // " ", "-", "_", "/", ".", ":", "(", "["
        default: false
        }
    }

    @inline(__always)
    private static func isScalarBoundaryDelimiter(_ v: UInt32) -> Bool {
        switch v {
        case 32, 45, 95, 47, 46, 58, 40, 91: true
        default: false
        }
    }

    @inline(__always)
    private static func scalarLowerFast(_ v: UInt32) -> UInt32 {
        (v >= 65 && v <= 90) ? (v &+ 32) : v
    }

    /// Returns `true` when every scalar in `v` is a standalone 1-scalar grapheme (ASCII, CJK, BMP punctuation/digits).
    @inline(__always)
    private static func isSimpleStandaloneScalar(_ v: UInt32) -> Bool {
        // ASCII printable (excluding CR/LF), CJK Unified Ideographs, CJK punctuation, fullwidth forms.
        (v >= 0x20 && v <= 0x7E)
            || (v >= 0x4E00 && v <= 0x9FFF)
            || (v >= 0x3000 && v <= 0x303F)
            || (v >= 0xFF00 && v <= 0xFFEF)
    }

    private static func match(prepared: PreparedQuery, target: String) -> LGFuzzyMatch? {
        let m = prepared.lowerChars.count
        if m == 0 {
            return LGFuzzyMatch(score: 0, matchedIndices: [])
        }

        // Ultra-fast UInt32 scalar path for ASCII + CJK strings (avoids Character grapheme breaking
        // and Unicode canonical-equivalence Character == overhead while keeping exact 1:1 Character indices).
        if prepared.isSingleScalar {
            var allSimple = true
            var tOrigScalars = [UInt32]()
            var tLowerScalars = [UInt32]()
            tOrigScalars.reserveCapacity(min(target.utf8.count, 128))
            tLowerScalars.reserveCapacity(min(target.utf8.count, 128))
            let qScalars = prepared.lowerScalars
            var qi = 0

            for scalar in target.unicodeScalars {
                let v = scalar.value
                if !isSimpleStandaloneScalar(v) {
                    allSimple = false
                    break
                }
                let low = scalarLowerFast(v)
                tOrigScalars.append(v)
                tLowerScalars.append(low)
                if qi < m && low == qScalars[qi] {
                    qi += 1
                }
            }

            if allSimple {
                guard qi == m else { return nil }
                let n = tLowerScalars.count
                guard m <= n else { return nil }

                var isBoundary = [Bool](repeating: false, count: n)
                isBoundary[0] = true
                for idx in 1..<n {
                    let prev = tOrigScalars[idx - 1]
                    let curr = tOrigScalars[idx]
                    if isScalarBoundaryDelimiter(prev) || (prev >= 97 && prev <= 122 && curr >= 65 && curr <= 90) {
                        isBoundary[idx] = true
                    }
                }
                return runDP(
                    m: m,
                    n: n,
                    matchesAt: { i, j in tLowerScalars[j] == qScalars[i] },
                    isBoundary: isBoundary
                )
            }
        }

        // General Unicode fallback (combining accents, emoji ZWJ sequences, non-BMP scripts).
        let qLower = prepared.lowerChars
        var tOrig = [Character]()
        var tLower = [Character]()
        tOrig.reserveCapacity(min(target.utf8.count, 128))
        tLower.reserveCapacity(min(target.utf8.count, 128))
        var qi = 0
        for ch in target {
            tOrig.append(ch)
            let low: Character
            if let ascii = ch.asciiValue {
                low = (ascii >= 65 && ascii <= 90) ? Character(UnicodeScalar(ascii &+ 32)) : ch
            } else if ch.isUppercase {
                low = ch.lowercased().first ?? ch
            } else {
                low = ch
            }
            tLower.append(low)
            if qi < m && low == qLower[qi] {
                qi += 1
            }
        }
        guard qi == m else { return nil }
        let n = tOrig.count
        guard m <= n else { return nil }

        var isBoundary = [Bool](repeating: false, count: n)
        isBoundary[0] = true
        for idx in 1..<n {
            let prev = tOrig[idx - 1]
            let curr = tOrig[idx]
            if boundaryDelimiters.contains(prev) || (prev.isLowercase && curr.isUppercase) {
                isBoundary[idx] = true
            }
        }

        return runDP(
            m: m,
            n: n,
            matchesAt: { i, j in tLower[j] == qLower[i] },
            isBoundary: isBoundary
        )
    }

    /// Flat 1D DP scorer eliminating nested `[[Int]]` heap allocations while preserving exact ranking scores.
    private static func runDP(
        m: Int,
        n: Int,
        matchesAt: (Int, Int) -> Bool,
        isBoundary: [Bool]
    ) -> LGFuzzyMatch? {
        let negInf = Int.min / 4
        let total = m * n
        var dp = [Int](repeating: negInf, count: total)
        var prevIdx = [Int](repeating: -1, count: total)
        var runLen = [Int](repeating: 0, count: total)

        for j in 0..<n where matchesAt(0, j) {
            var s = 12
            if j == 0 { s += 24 }
            else if isBoundary[j] { s += 16 }
            else { s -= min(j, 12) }
            dp[j] = s
            runLen[j] = 1
        }

        if m > 1 {
            for i in 1..<m {
                let rowOffset = i * n
                let prevRowOffset = (i - 1) * n
                for j in i..<n where matchesAt(i, j) {
                    var bestScore = negInf
                    var bestPrev = -1
                    var bestRun = 1

                    for p in (i - 1)..<j {
                        let prevScore = dp[prevRowOffset + p]
                        guard prevScore > negInf else { continue }
                        var candidate = prevScore + 10
                        let nextRun: Int
                        if p == j - 1 {
                            nextRun = runLen[prevRowOffset + p] + 1
                            candidate += 14 + min(nextRun * 3, 18)
                        } else {
                            nextRun = 1
                            let gap = j - p - 1
                            candidate -= min(gap * 2, 16)
                            if isBoundary[j] {
                                candidate += 15
                            }
                        }

                        if candidate > bestScore {
                            bestScore = candidate
                            bestPrev = p
                            bestRun = nextRun
                        }
                    }

                    if bestPrev != -1 {
                        dp[rowOffset + j] = bestScore
                        prevIdx[rowOffset + j] = bestPrev
                        runLen[rowOffset + j] = bestRun
                    }
                }
            }
        }

        var bestFinalScore = negInf
        var bestEnd = -1
        let lastRowOffset = (m - 1) * n
        for j in (m - 1)..<n {
            let score = dp[lastRowOffset + j]
            guard score > negInf else { continue }
            var finalScore = score
            if n == m { finalScore += 20 }
            else { finalScore -= min((n - m) / 2, 10) }

            if finalScore > bestFinalScore {
                bestFinalScore = finalScore
                bestEnd = j
            }
        }

        guard bestEnd != -1 else { return nil }

        var indices = [Int](repeating: 0, count: m)
        var curr = bestEnd
        for i in stride(from: m - 1, through: 0, by: -1) {
            indices[i] = curr
            curr = prevIdx[i * n + curr]
        }

        return LGFuzzyMatch(score: bestFinalScore, matchedIndices: indices)
    }

    /// Ranks items by fuzzy score against their primary text and optional keyword aliases.
    public static func rank<T>(
        _ items: [T],
        query rawQuery: String,
        text: (T) -> String,
        keywords: (T) -> [String] = { _ in [] }
    ) -> [(item: T, match: LGFuzzyMatch)] {
        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return items.map { ($0, LGFuzzyMatch(score: 0, matchedIndices: [])) }
        }

        let prepared = PreparedQuery(trimmed: trimmed)
        var results: [(index: Int, item: T, isPrimary: Bool, match: LGFuzzyMatch)] = []
        results.reserveCapacity(min(items.count, 64))
        for (idx, item) in items.enumerated() {
            if let primaryMatch = match(prepared: prepared, target: text(item)) {
                results.append((idx, item, true, primaryMatch))
                continue
            }

            var bestKeyword: LGFuzzyMatch?
            for kw in keywords(item) {
                if let kwMatch = match(prepared: prepared, target: kw) {
                    let adjusted = LGFuzzyMatch(score: kwMatch.score, matchedIndices: [])
                    if bestKeyword == nil || adjusted.score > bestKeyword!.score {
                        bestKeyword = adjusted
                    }
                }
            }

            if let bestKeyword {
                results.append((idx, item, false, bestKeyword))
            }
        }

        results.sort { lhs, rhs in
            if lhs.isPrimary != rhs.isPrimary {
                return lhs.isPrimary
            }
            if lhs.match.score != rhs.match.score {
                return lhs.match.score > rhs.match.score
            }
            return lhs.index < rhs.index
        }
        return results.map { ($0.item, $0.match) }
    }

    /// Builds an `AttributedString` with bold (and optionally tinted) highlighting on matched character indices.
    public static func highlightedText(
        _ text: String,
        indices: [Int],
        highlightColor: Color? = nil
    ) -> AttributedString {
        var result = AttributedString(text)
        guard !indices.isEmpty else { return result }
        let indexSet = Set(indices)

        for (offset, charIndex) in text.indices.enumerated() where indexSet.contains(offset) {
            let nextIndex = text.index(after: charIndex)
            if let attrStart = AttributedString.Index(charIndex, within: result),
               let attrEnd = AttributedString.Index(nextIndex, within: result) {
                result[attrStart..<attrEnd].inlinePresentationIntent = .stronglyEmphasized
                if let highlightColor {
                    result[attrStart..<attrEnd].foregroundColor = highlightColor
                }
            }
        }
        return result
    }
}

// MARK: - Command Item & Recents Ring Buffer

/// Executable entry displayed inside `LGCommandPalette`.
public struct LGCommandItem: Identifiable, Equatable, Sendable {
    public let id: String
    public var title: String
    public var subtitle: String?
    public var category: String
    public var systemImage: String?
    public var shortcutHint: String?
    public var keywords: [String]
    public let action: @MainActor @Sendable () -> Void

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        category: String? = nil,
        systemImage: String? = nil,
        shortcutHint: String? = nil,
        keywords: [String] = [],
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category ?? LGStrings.text("lg.pattern.command.defaultCategory", defaultValue: "命令")
        self.systemImage = systemImage
        self.shortcutHint = shortcutHint
        self.keywords = keywords
        self.action = action
    }

    public static func == (lhs: LGCommandItem, rhs: LGCommandItem) -> Bool {
        lhs.id == rhs.id
            && lhs.title == rhs.title
            && lhs.subtitle == rhs.subtitle
            && lhs.category == rhs.category
            && lhs.systemImage == rhs.systemImage
            && lhs.shortcutHint == rhs.shortcutHint
            && lhs.keywords == rhs.keywords
    }
}

/// Bounded ring buffer recording recently executed command IDs with optional `UserDefaults` persistence.
@MainActor
@Observable
public final class LGCommandRecents {
    public let maxCount: Int
    public private(set) var recentIDs: [String]

    private let userDefaults: UserDefaults?
    private let storageKey: String

    public init(
        maxCount: Int = 5,
        userDefaults: UserDefaults? = nil,
        storageKey: String = "lg.commandPalette.recents"
    ) {
        self.maxCount = max(1, maxCount)
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        if let saved = userDefaults?.stringArray(forKey: storageKey) {
            self.recentIDs = Array(saved.prefix(max(1, maxCount)))
        } else {
            self.recentIDs = []
        }
    }

    public func record(_ id: String) {
        recentIDs.removeAll { $0 == id }
        recentIDs.insert(id, at: 0)
        if recentIDs.count > maxCount {
            recentIDs.removeSubrange(maxCount...)
        }
        persist()
    }

    public func clear() {
        recentIDs.removeAll()
        persist()
    }

    private func persist() {
        userDefaults?.set(recentIDs, forKey: storageKey)
    }
}

// MARK: - Command Palette View

private struct LGPaletteRow: Identifiable {
    let id: String
    let item: LGCommandItem
    let match: LGFuzzyMatch
    let section: String
}

/// Memoizes fuzzy ranking & section grouping so hover and keyboard navigation never re-rank unchanged inputs.
@MainActor
private final class LGCommandPaletteCache {
    private var hasValue = false
    private var cachedQuery: String = ""
    private var cachedItems: [LGCommandItem] = []
    private var cachedRecentIDs: [String] = []
    private var cachedSections: [(title: String, rows: [LGPaletteRow])] = []
    private var cachedFlatRows: [LGPaletteRow] = []

    func resolve(
        trimmedQuery: String,
        items: [LGCommandItem],
        recentIDs: [String],
        compute: () -> [(title: String, rows: [LGPaletteRow])]
    ) -> (sections: [(title: String, rows: [LGPaletteRow])], rows: [LGPaletteRow]) {
        if hasValue,
           cachedQuery == trimmedQuery,
           cachedRecentIDs == recentIDs,
           cachedItems == items {
            return (cachedSections, cachedFlatRows)
        }
        let sections = compute()
        let rows = sections.flatMap(\.rows)
        cachedQuery = trimmedQuery
        cachedItems = items
        cachedRecentIDs = recentIDs
        cachedSections = sections
        cachedFlatRows = rows
        hasValue = true
        return (sections, rows)
    }
}

/// Spotlight-inspired glass command palette with fuzzy search, match highlighting,
/// recent commands section, and keyboard navigation (`↑`/`↓`/`↵`/`Esc`).
public struct LGCommandPalette: View {
    @Binding public var isPresented: Bool
    public let items: [LGCommandItem]
    public var placeholder: String
    public var recents: LGCommandRecents?
    public var closeOnExecute: Bool

    @State private var query: String = ""
    @State private var selectedIndex: Int = 0
    @State private var hoveredRowID: String? = nil
    @State private var internalRecents = LGCommandRecents()
    @State private var rankCache = LGCommandPaletteCache()
    @FocusState private var searchFocused: Bool

    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    public init(
        isPresented: Binding<Bool>,
        items: [LGCommandItem],
        placeholder: String? = nil,
        recents: LGCommandRecents? = nil,
        closeOnExecute: Bool = true
    ) {
        _isPresented = isPresented
        self.items = items
        self.placeholder = placeholder ?? LGStrings.text("lg.pattern.command.placeholder", defaultValue: "搜索命令或跳转…")
        self.recents = recents
        self.closeOnExecute = closeOnExecute
    }

    private var activeRecents: LGCommandRecents {
        recents ?? internalRecents
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func resolveSectionsAndRows() -> (sections: [(title: String, rows: [LGPaletteRow])], rows: [LGPaletteRow]) {
        let q = trimmedQuery
        let recentIDs = activeRecents.recentIDs
        return rankCache.resolve(trimmedQuery: q, items: items, recentIDs: recentIDs) {
            computeGroupedSections(trimmedQuery: q, recentIDs: recentIDs)
        }
    }

    private func computeGroupedSections(trimmedQuery: String, recentIDs: [String]) -> [(title: String, rows: [LGPaletteRow])] {
        var sections: [(title: String, rows: [LGPaletteRow])] = []
        if trimmedQuery.isEmpty {
            let itemMap = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
            let recentItems = recentIDs.compactMap { itemMap[$0] }
            if !recentItems.isEmpty {
                let recentTitle = LGStrings.text("lg.pattern.command.recent", defaultValue: "最近使用")
                let rows = recentItems.map {
                    LGPaletteRow(id: "recent::\($0.id)", item: $0, match: LGFuzzyMatch(score: 0, matchedIndices: []), section: recentTitle)
                }
                sections.append((recentTitle, rows))
            }

            var categoryOrder: [String] = []
            var byCategory: [String: [LGCommandItem]] = [:]
            for item in items {
                if byCategory[item.category] == nil {
                    categoryOrder.append(item.category)
                }
                byCategory[item.category, default: []].append(item)
            }
            for cat in categoryOrder {
                let rows = (byCategory[cat] ?? []).map {
                    LGPaletteRow(id: "cat::\(cat)::\($0.id)", item: $0, match: LGFuzzyMatch(score: 0, matchedIndices: []), section: cat)
                }
                sections.append((cat, rows))
            }
        } else {
            let ranked = LGFuzzy.rank(items, query: trimmedQuery, text: \.title, keywords: \.keywords)
            var categoryOrder: [String] = []
            var byCategory: [String: [(LGCommandItem, LGFuzzyMatch)]] = [:]
            for entry in ranked {
                if byCategory[entry.item.category] == nil {
                    categoryOrder.append(entry.item.category)
                }
                byCategory[entry.item.category, default: []].append(entry)
            }
            for cat in categoryOrder {
                let rows = (byCategory[cat] ?? []).map { pair in
                    LGPaletteRow(id: "match::\(cat)::\(pair.0.id)", item: pair.0, match: pair.1, section: cat)
                }
                sections.append((cat, rows))
            }
        }
        return sections
    }

    private var presentationAnimation: Animation {
        reduceMotion ? LGMotion.reducedFade() : LGMotion.popover
    }

    public var body: some View {
        ZStack(alignment: .top) {
            if isPresented {
                Color.black.opacity(scheme == .dark ? 0.45 : 0.24)
                    .ignoresSafeArea()
                    .onTapGesture { dismiss() }
                    .transition(.opacity)
                    .accessibilityHidden(true)

                paletteCard
                    .padding(.top, 72)
                    .padding(.horizontal, LG.Space.lg)
                    .transition(reduceMotion ? .opacity : LGMotion.glassRevealTransition)
            }
        }
        .zIndex(LGLayer.modal)
        .animation(presentationAnimation, value: isPresented)
        .onChange(of: isPresented) { _, presented in
            if presented {
                selectedIndex = 0
                hoveredRowID = nil
                searchFocused = true
            } else {
                hoveredRowID = nil
            }
        }
        .onChange(of: query) { _, _ in
            selectedIndex = 0
            hoveredRowID = nil
        }
        .onKeyPress(.upArrow) {
            guard isPresented else { return .ignored }
            moveSelection(delta: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            guard isPresented else { return .ignored }
            moveSelection(delta: 1)
            return .handled
        }
        .onKeyPress(.escape) {
            guard isPresented else { return .ignored }
            dismiss()
            return .handled
        }
        .onKeyPress(.return) {
            guard isPresented else { return .ignored }
            executeSelected()
            return .handled
        }
        .accessibilityAddTraits(isPresented ? .isModal : [])
    }

    private var paletteCard: some View {
        let resolved = resolveSectionsAndRows()
        let sections = resolved.sections
        let rows = resolved.rows
        let rowIndexByID = Dictionary(uniqueKeysWithValues: rows.enumerated().map { ($0.element.id, $0.offset) })

        return VStack(spacing: 0) {
            // Top-anchored search header
            HStack(spacing: LG.Space.sm) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                TextField(placeholder, text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: config.scaledFont(15), design: config.fontDesign))
                    .focused($searchFocused)
                    .onSubmit { executeSelected() }

                if !query.isEmpty {
                    LGIconButton(
                        systemImage: "xmark.circle.fill",
                        label: LGStrings.text("lg.pattern.command.clearSearch", defaultValue: "清空搜索"),
                        tooltip: "",
                        size: 22
                    ) {
                        query = ""
                    }
                }

                Button(action: dismiss) {
                    Text("Esc")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                        )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel(LGStrings.text("lg.pattern.command.close", defaultValue: "关闭命令面板"))
            }
            .padding(.horizontal, LG.Space.lg)
            .padding(.vertical, LG.Space.md)

            Rectangle()
                .fill(theme.border.opacity(0.35))
                .frame(height: 0.5)

            // Results list or helpful empty state
            if rows.isEmpty {
                emptyStateView
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(sections, id: \.title) { section in
                                Text(section.title)
                                    .font(.system(size: config.scaledFont(11.5), weight: .semibold, design: config.fontDesign))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, LG.Space.md)
                                    .padding(.top, LG.Space.sm)
                                    .padding(.bottom, 4)

                                ForEach(section.rows) { row in
                                    let idx = rowIndexByID[row.id] ?? 0
                                    let isSelected = idx == selectedIndex
                                    let isHovered = hoveredRowID == row.id
                                    commandRow(row, isSelected: isSelected, isHovered: isHovered)
                                        .id(row.id)
                                        .onHover { hovering in
                                            if hovering {
                                                if hoveredRowID != row.id { hoveredRowID = row.id }
                                            } else if hoveredRowID == row.id {
                                                hoveredRowID = nil
                                            }
                                        }
                                        .onTapGesture {
                                            selectedIndex = idx
                                            execute(row.item)
                                        }
                                }
                            }
                        }
                        .padding(.horizontal, LG.Space.sm)
                        .padding(.vertical, LG.Space.xs)
                    }
                    .frame(maxHeight: 340)
                    .onChange(of: selectedIndex) { _, next in
                        if next >= 0 && next < rows.count {
                            withAnimation(reduceMotion ? nil : LGMotion.easeOut(0.12)) {
                                proxy.scrollTo(rows[next].id, anchor: .center)
                            }
                        }
                    }
                }
            }

            Rectangle()
                .fill(theme.border.opacity(0.35))
                .frame(height: 0.5)

            // Keyboard legend footer
            HStack(spacing: LG.Space.md) {
                keyHint("↑↓", label: LGStrings.text("lg.pattern.command.hintNavigate", defaultValue: "选择"))
                keyHint("↵", label: LGStrings.text("lg.pattern.command.hintRun", defaultValue: "执行"))
                keyHint("Esc", label: LGStrings.text("lg.pattern.command.hintClose", defaultValue: "关闭"))
                Spacer()
                Text(LGStrings.formatted("lg.pattern.command.resultCount", defaultValue: "%d 项", rows.count))
                    .font(.system(size: 11, design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, LG.Space.lg)
            .padding(.vertical, LG.Space.sm)
        }
        .frame(maxWidth: 560)
        .lgGlass(.regular, cornerRadius: 20)
        .shadow(color: .black.opacity(scheme == .dark ? 0.52 : 0.18), radius: 32, y: 14)
    }

    private func commandRow(_ row: LGPaletteRow, isSelected: Bool, isHovered: Bool) -> some View {
        let cornerRadius = LGConcentric.radius(outer: 20, padding: 8, minimum: 10)
        return HStack(spacing: LG.Space.sm) {
            if let systemImage = row.item.systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? theme.accent : (isHovered ? .primary : .secondary))
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(
                    LGFuzzy.highlightedText(
                        row.item.title,
                        indices: row.match.matchedIndices,
                        highlightColor: theme.accent
                    )
                )
                .font(.system(size: config.scaledFont(13.5), weight: isSelected ? .semibold : .regular, design: config.fontDesign))
                .foregroundStyle(.primary)
                .lineLimit(1)

                if let subtitle = row.item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: config.scaledFont(11.5), design: config.fontDesign))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if let shortcut = row.item.shortcutHint, !shortcut.isEmpty {
                Text(shortcut)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05))
                    )
            }
        }
        .padding(.horizontal, LG.Space.md)
        .padding(.vertical, LG.Space.sm)
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(theme.accent.opacity(scheme == .dark ? 0.22 : 0.13))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(theme.accent.opacity(0.32), lineWidth: 0.75)
                    }
            } else if isHovered {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(theme.selectionFill.opacity(0.58))
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var emptyStateView: some View {
        VStack(spacing: LG.Space.md) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text(LGStrings.text("lg.pattern.command.emptyTitle", defaultValue: "没有匹配的命令"))
                    .font(.system(size: config.scaledFont(14), weight: .semibold, design: config.fontDesign))
                Text(LGStrings.text("lg.pattern.command.emptyMessage", defaultValue: "尝试换一个关键词，或清空搜索查看全部命令。"))
                    .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            LGPillButton(
                LGStrings.text("lg.pattern.command.resetSearch", defaultValue: "清空搜索"),
                systemImage: "arrow.counterclockwise",
                tone: .accent
            ) {
                query = ""
                searchFocused = true
            }
        }
        .padding(.vertical, LG.Space.xl)
        .padding(.horizontal, LG.Space.lg)
        .frame(maxWidth: .infinity)
    }

    private func keyHint(_ keys: String, label: String) -> some View {
        HStack(spacing: 4) {
            Text(keys)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                )
            Text(label)
                .font(.system(size: 11, design: config.fontDesign))
                .foregroundStyle(.secondary)
        }
    }

    private func moveSelection(delta: Int) {
        let count = resolveSectionsAndRows().rows.count
        guard count > 0 else { return }
        selectedIndex = (selectedIndex + delta + count) % count
    }

    private func executeSelected() {
        let rows = resolveSectionsAndRows().rows
        guard selectedIndex >= 0, selectedIndex < rows.count else { return }
        execute(rows[selectedIndex].item)
    }

    private func execute(_ item: LGCommandItem) {
        activeRecents.record(item.id)
        item.action()
        if closeOnExecute {
            dismiss()
        }
    }

    private func dismiss() {
        hoveredRowID = nil
        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.exit) {
            isPresented = false
        }
        query = ""
    }
}

// MARK: - Command Palette Modifier (with ⌘K Shortcut)

private struct LGCommandPaletteModifier: ViewModifier {
    @Binding var isPresented: Bool
    let items: [LGCommandItem]
    let placeholder: String?
    let recents: LGCommandRecents?
    let enableShortcut: Bool
    let closeOnExecute: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .background {
                if enableShortcut {
                    Button("") {
                        withAnimation(reduceMotion ? LGMotion.reducedFade() : LGMotion.popover) {
                            isPresented.toggle()
                        }
                    }
                    .keyboardShortcut("k", modifiers: .command)
                    .frame(width: 0, height: 0)
                    .opacity(0.001)
                    .accessibilityHidden(true)
                }
            }
            .overlay {
                LGCommandPalette(
                    isPresented: $isPresented,
                    items: items,
                    placeholder: placeholder,
                    recents: recents,
                    closeOnExecute: closeOnExecute
                )
            }
    }
}

public extension View {
    /// Attaches an `LGCommandPalette` overlay with optional global `⌘K` keyboard shortcut.
    func lgCommandPalette(
        isPresented: Binding<Bool>,
        items: [LGCommandItem],
        placeholder: String? = nil,
        recents: LGCommandRecents? = nil,
        enableShortcut: Bool = true,
        closeOnExecute: Bool = true
    ) -> some View {
        modifier(
            LGCommandPaletteModifier(
                isPresented: isPresented,
                items: items,
                placeholder: placeholder,
                recents: recents,
                enableShortcut: enableShortcut,
                closeOnExecute: closeOnExecute
            )
        )
    }
}
