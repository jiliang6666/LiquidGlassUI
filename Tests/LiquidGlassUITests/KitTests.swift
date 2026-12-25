import Foundation
@testable import LiquidGlassUI
import SwiftUI
import Testing

@MainActor
struct KitTests {
    // MARK: - LGComponentOverrides

    @Test("Component overrides merge child over parent while inheriting unspecified fields")
    func componentOverridesMerging() {
        let parent = LGComponentOverrides(
            controlSize: .large,
            tint: .blue,
            cornerRadius: 14,
            contentInsets: EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12),
            glassElevation: true,
            animationScale: 1.5
        )
        let child = LGComponentOverrides(
            controlSize: .small,
            tint: .purple
        )

        let merged = child.merged(over: parent)
        #expect(merged.controlSize == .small)
        #expect(merged.tint == .purple)
        #expect(merged.cornerRadius == 14)
        #expect(merged.contentInsets == EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
        #expect(merged.glassElevation == true)
        #expect(merged.animationScale == 1.5)

        // Empty child preserves entire parent configuration.
        #expect(LGComponentOverrides.empty.merged(over: parent) == parent)

        // Grandchild overrides a single field while preserving both parent and child fields.
        let grandchild = LGComponentOverrides(cornerRadius: 6, animationScale: 0)
        let deep = grandchild.merged(over: merged)
        #expect(deep.controlSize == .small)
        #expect(deep.tint == .purple)
        #expect(deep.cornerRadius == 6)
        #expect(deep.glassElevation == true)
        #expect(deep.resolvedAnimationScale() == 0)
        #expect(deep.scaledDuration(0.3) == 0)

        // Resolution helpers respect precedence: explicit > override > fallback.
        #expect(merged.resolvedControlSize(explicit: .regular, fallback: .large) == .regular)
        #expect(merged.resolvedControlSize(fallback: .regular) == .small)
        #expect(LGComponentOverrides.empty.resolvedControlSize(fallback: .large) == .large)
        #expect(LGComponentOverrides(animationScale: .nan).resolvedAnimationScale(fallback: 1.2) == 1.2)
        #expect(LGComponentOverrides(animationScale: 99).resolvedAnimationScale() == 4.0)
    }

    // MARK: - LGDataGrid Sort & Shift-Range Selection

    @Test("Data grid cycles tri-state sorting and resets when switching columns")
    func dataGridTriStateSort() {
        var state = LGGridSortState.unsorted
        #expect(state.columnID == nil)
        #expect(state.direction == .none)

        state = LGDataGridLogic.nextSortState(current: state, tappedColumnID: "name")
        #expect(state == LGGridSortState(columnID: "name", direction: .ascending))

        state = LGDataGridLogic.nextSortState(current: state, tappedColumnID: "name")
        #expect(state == LGGridSortState(columnID: "name", direction: .descending))

        state = LGDataGridLogic.nextSortState(current: state, tappedColumnID: "name")
        #expect(state == .unsorted)

        // Switching to a different column starts at ascending.
        let ascName = LGGridSortState(columnID: "name", direction: .descending)
        let switched = LGDataGridLogic.nextSortState(current: ascName, tappedColumnID: "score")
        #expect(switched == LGGridSortState(columnID: "score", direction: .ascending))
    }

    @Test("Data grid sorts rows according to tri-state direction")
    func dataGridRowSorting() {
        struct Item: Identifiable, Sendable {
            let id: Int
            let score: Int
        }
        let rows = [Item(id: 1, score: 20), Item(id: 2, score: 5), Item(id: 3, score: 42)]
        let comp: (String) -> ((Item, Item) -> ComparisonResult)? = { col in
            guard col == "score" else { return nil }
            return { a, b in
                if a.score < b.score { return .orderedAscending }
                if a.score > b.score { return .orderedDescending }
                return .orderedSame
            }
        }

        let asc = LGDataGridLogic.sortedRows(rows, sortState: LGGridSortState(columnID: "score", direction: .ascending), comparatorForColumn: comp)
        #expect(asc.map(\.id) == [2, 1, 3])

        let desc = LGDataGridLogic.sortedRows(rows, sortState: LGGridSortState(columnID: "score", direction: .descending), comparatorForColumn: comp)
        #expect(desc.map(\.id) == [3, 1, 2])

        let unsorted = LGDataGridLogic.sortedRows(rows, sortState: .unsorted, comparatorForColumn: comp)
        #expect(unsorted.map(\.id) == [1, 2, 3])
    }

    @Test("Data grid selection supports single, multi-toggle, and Shift-click forward/backward ranges")
    func dataGridSelectionMath() {
        let ids = ["a", "b", "c", "d", "e"]

        // Single mode replaces selection and allows toggle-deselect with modifier.
        let s1 = LGDataGridLogic.updatedSelection(current: [], clickedID: "b", orderedIDs: ids, anchorID: nil, mode: .single)
        #expect(s1.selection == ["b"])
        #expect(s1.anchorID == "b")

        let s2 = LGDataGridLogic.updatedSelection(current: s1.selection, clickedID: "b", orderedIDs: ids, anchorID: s1.anchorID, mode: .single, isToggleModifierPressed: true)
        #expect(s2.selection.isEmpty)

        // Multiple mode: click 'b' -> anchor 'b', Shift-click 'd' -> selects b, c, d.
        let m1 = LGDataGridLogic.updatedSelection(current: [], clickedID: "b", orderedIDs: ids, anchorID: nil, mode: .multiple)
        #expect(m1.selection == ["b"])
        #expect(m1.anchorID == "b")

        let m2 = LGDataGridLogic.updatedSelection(current: m1.selection, clickedID: "d", orderedIDs: ids, anchorID: m1.anchorID, mode: .multiple, isShiftPressed: true)
        #expect(m2.selection == ["b", "c", "d"])
        #expect(m2.anchorID == "b")

        // Backward Shift-click from anchor 'd' to 'a' selects a, b, c, d.
        let m3 = LGDataGridLogic.updatedSelection(current: ["d"], clickedID: "a", orderedIDs: ids, anchorID: "d", mode: .multiple, isShiftPressed: true)
        #expect(m3.selection == ["a", "b", "c", "d"])

        // None mode leaves selection untouched.
        let n1 = LGDataGridLogic.updatedSelection(current: ["a"], clickedID: "c", orderedIDs: ids, anchorID: nil, mode: .none)
        #expect(n1.selection == ["a"])
    }

    // MARK: - LGDateRangePicker Math & Presets

    @Test("Date range normalizes reversed endpoints and resolves presets accurately")
    func dateRangePresetsAndNormalization() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let day10 = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 15, minute: 30)))
        let day20 = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 20, hour: 9, minute: 0)))

        // Reversed inputs are automatically normalized to start <= end.
        let normalized = LGDateRangeMath.normalized(start: day20, end: day10, calendar: calendar)
        #expect(calendar.isDate(normalized.start, inSameDayAs: day10))
        #expect(calendar.isDate(normalized.end, inSameDayAs: day20))

        let day15 = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 15)))
        let day21 = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 21)))
        #expect(LGDateRangeMath.contains(day15, in: normalized, calendar: calendar))
        #expect(!LGDateRangeMath.contains(day21, in: normalized, calendar: calendar))
        #expect(LGDateRangeMath.isBoundary(day10, in: normalized, calendar: calendar))
        #expect(LGDateRangeMath.isBoundary(day20, in: normalized, calendar: calendar))
        #expect(!LGDateRangeMath.isBoundary(day15, in: normalized, calendar: calendar))

        // Presets relative to 2026-06-20.
        let todayRange = LGDateRangePreset.today.resolve(relativeTo: day20, calendar: calendar)
        #expect(calendar.isDate(todayRange.start, inSameDayAs: day20))
        #expect(calendar.isDate(todayRange.end, inSameDayAs: day20))

        let last7 = LGDateRangePreset.last7Days.resolve(relativeTo: day20, calendar: calendar)
        #expect(calendar.component(.day, from: last7.start) == 14)
        #expect(calendar.component(.day, from: last7.end) == 20)

        let last30 = LGDateRangePreset.last30Days.resolve(relativeTo: day20, calendar: calendar)
        let diff30 = calendar.dateComponents([.day], from: last30.start, to: last30.end).day
        #expect(diff30 == 29)

        let thisMonth = LGDateRangePreset.thisMonth.resolve(relativeTo: day20, calendar: calendar)
        #expect(calendar.component(.month, from: thisMonth.start) == 6)
        #expect(calendar.component(.day, from: thisMonth.start) == 1)
        #expect(calendar.component(.day, from: thisMonth.end) == 20)
    }

    // MARK: - LGTimeInput / LGTimeValue

    @Test("Time value converts between 12h/24h and wraps around boundaries")
    func timeValueArithmetic() {
        let midnight = LGTimeValue(hour: 0, minute: 0, second: 0)
        #expect(midnight.hour12 == 12)
        #expect(!midnight.isPM)
        #expect(midnight.formatted(showsSeconds: false, uses24Hour: true) == "00:00")
        #expect(midnight.formatted(showsSeconds: false, uses24Hour: false) == "12:00 AM")

        let noon = midnight.togglingMeridiem()
        #expect(noon.hour == 12)
        #expect(noon.hour12 == 12)
        #expect(noon.isPM)
        #expect(noon.formatted(showsSeconds: true, uses24Hour: false) == "12:00:00 PM")

        let afternoon = LGTimeValue(hour: 15, minute: 45, second: 9)
        #expect(afternoon.hour12 == 3)
        #expect(afternoon.isPM)
        #expect(afternoon.formatted(showsSeconds: true, uses24Hour: true) == "15:45:09")
        #expect(afternoon.settingHour12(11, isPM: true).hour == 23)
        #expect(afternoon.settingHour12(12, isPM: false).hour == 0)

        // Wrap-around arithmetic.
        #expect(LGTimeValue(hour: 23, minute: 59, second: 59).adjusting(hour: 1, minute: 1, second: 1) == LGTimeValue(hour: 0, minute: 0, second: 0))
        #expect(LGTimeValue(hour: 0, minute: 0, second: 0).adjusting(hour: -1, minute: -1, second: -1) == LGTimeValue(hour: 23, minute: 59, second: 59))
    }

    // MARK: - Activity Rings, Gauge, AvatarGroup, Badge, SegmentedControl

    @Test("Activity ring math computes completed laps, overflow, and remainder tip fraction")
    func activityRingOverflowMath() {
        #expect(LGActivityRingMath.completedLaps(for: 0.0) == 0)
        #expect(LGActivityRingMath.remainderFraction(for: 0.0) == 0.0)
        #expect(!LGActivityRingMath.isOverflowing(0.85))

        #expect(LGActivityRingMath.completedLaps(for: 1.0) == 1)
        #expect(LGActivityRingMath.remainderFraction(for: 1.0) == 1.0)
        #expect(!LGActivityRingMath.isOverflowing(1.0))

        #expect(LGActivityRingMath.completedLaps(for: 1.45) == 1)
        #expect(abs(LGActivityRingMath.remainderFraction(for: 1.45) - 0.45) < 0.0001)
        #expect(LGActivityRingMath.isOverflowing(1.45))

        #expect(LGActivityRingMath.completedLaps(for: 2.0) == 2)
        #expect(LGActivityRingMath.remainderFraction(for: 2.0) == 1.0)
        #expect(LGActivityRingMath.isOverflowing(2.0))

        // Guards against NaN and negative progress.
        #expect(LGActivityRingMath.sanitizedProgress(-.infinity) == 0)
        #expect(LGActivityRingMath.sanitizedProgress(.nan) == 0)
        #expect(LGActivityRingMath.sanitizedProgress(-0.5) == 0)
    }

    @Test("Avatar group math calculates visible and overflow counts cleanly")
    func avatarGroupOverflowMath() {
        #expect(LGAvatarGroupMath.visibleCount(total: 0, maxVisible: 4) == 0)
        #expect(LGAvatarGroupMath.overflowCount(total: 0, maxVisible: 4) == 0)

        #expect(LGAvatarGroupMath.visibleCount(total: 3, maxVisible: 4) == 3)
        #expect(LGAvatarGroupMath.overflowCount(total: 3, maxVisible: 4) == 0)

        #expect(LGAvatarGroupMath.visibleCount(total: 4, maxVisible: 4) == 4)
        #expect(LGAvatarGroupMath.overflowCount(total: 4, maxVisible: 4) == 0)

        #expect(LGAvatarGroupMath.visibleCount(total: 9, maxVisible: 4) == 4)
        #expect(LGAvatarGroupMath.overflowCount(total: 9, maxVisible: 4) == 5)
    }

    @Test("Badge math caps numeric counts at maxCount with plus suffix")
    func badgeCountFormatting() {
        #expect(LGBadgeMath.formattedCount(0) == "0")
        #expect(LGBadgeMath.formattedCount(7) == "7")
        #expect(LGBadgeMath.formattedCount(99) == "99")
        #expect(LGBadgeMath.formattedCount(100) == "99+")
        #expect(LGBadgeMath.formattedCount(25, maxCount: 9) == "9+")
        #expect(LGBadgeMath.formattedCount(-4) == "0")
    }

    @Test("Gauge math normalizes ranges and computes arc angles safely")
    func gaugeMath() {
        #expect(LGGaugeMath.normalizedProgress(value: 50, in: 0...100) == 0.5)
        #expect(LGGaugeMath.normalizedProgress(value: -10, in: 0...100) == 0.0)
        #expect(LGGaugeMath.normalizedProgress(value: 200, in: 0...100) == 1.0)
        #expect(LGGaugeMath.normalizedProgress(value: .nan, in: 0...100) == 0.0)
        #expect(LGGaugeMath.sweepDegrees(start: .degrees(150), end: .degrees(390)) == 240)
        #expect(LGGaugeMath.angle(for: 0.5, start: .degrees(180), end: .degrees(360)) == .degrees(270))
    }

    @Test("Segmented control keyboard navigation skips disabled options and wraps around")
    func segmentedControlNavigation() {
        let options: [(value: String, isDisabled: Bool)] = [
            ("day", false),
            ("week", true),
            ("month", false),
            ("year", false),
        ]
        #expect(LGSegmentedMath.stepValue(from: "day", delta: 1, options: options) == "month")
        #expect(LGSegmentedMath.stepValue(from: "year", delta: 1, options: options) == "day")
        #expect(LGSegmentedMath.stepValue(from: "day", delta: -1, options: options) == "year")
    }

    @Test("Badge overlay overloads compile unambiguously for legacy and extended signatures")
    func badgeOverloadResolution() {
        let legacy = Text("Inbox").lgBadge(count: 5)
        let extendedCount = Text("Alerts").lgBadge(count: 128, maxCount: 99, pulse: true)
        let extendedDot = Text("Status").lgBadge(dot: true, pulse: true, tint: .green, alignment: .topTrailing, offset: CGSize(width: 4, height: -4))
        _ = (legacy, extendedCount, extendedDot)
    }

    @Test("Message and notification managers cap visible queue at 5 and cancel early-removed tasks cleanly")
    func messageAndNotificationLifecycle() {
        let messages = LGMessageManager()
        var ids: [UUID] = []
        for i in 0..<7 {
            ids.append(messages.post("Msg \(i)", duration: .seconds(10)))
        }
        #expect(messages.items.count == 5)
        #expect(!messages.items.contains { $0.id == ids[0] || $0.id == ids[1] })
        messages.remove(id: ids[2])
        #expect(messages.items.count == 4)

        let notifications = LGNotificationManager()
        var nIDs: [UUID] = []
        for i in 0..<6 {
            nIDs.append(notifications.post(title: "Title \(i)", body: "Body", duration: .seconds(10)))
        }
        #expect(notifications.items.count == 5)
        notifications.dismiss(id: nIDs[5])
        #expect(notifications.items.count == 4)
    }

    @Test("LGTaskProgressMath clamps edge inputs and LGActionCard/LGTaskProgressCard overloads compile")
    func taskProgressAndActionCardContracts() {
        #expect(LGTaskProgressMath.fraction(current: 0, total: 0) == 0)
        #expect(LGTaskProgressMath.percentage(current: 5, total: -2) == 0)
        #expect(LGTaskProgressMath.fraction(current: -3, total: 10) == 0)
        #expect(LGTaskProgressMath.fraction(current: 15, total: 10) == 1)
        #expect(LGTaskProgressMath.percentage(current: 3, total: 4) == 75)

        // Radius resolution avoids double-scaling under non-standard corner presets.
        var pillConfig = LGComponentConfig.default
        pillConfig.corners = .pill
        let defaultPill = LGTaskProgressMath.resolvedCardRadius(explicit: nil, override: nil, base: LG.Radius.md, config: pillConfig)
        #expect(defaultPill.effectiveRadius == pillConfig.scaledRadius(LG.Radius.md))
        #expect(defaultPill.explicitOverride == nil)
        let explicitZero = LGTaskProgressMath.resolvedCardRadius(explicit: 0, override: 10, base: LG.Radius.md, config: pillConfig)
        #expect(explicitZero.effectiveRadius == 0)
        #expect(explicitZero.explicitOverride == 0)
        let fromOverride = LGTaskProgressMath.resolvedCardRadius(explicit: nil, override: 14, base: LG.Radius.md, config: pillConfig)
        #expect(fromOverride.effectiveRadius == 14)
        #expect(fromOverride.explicitOverride == 14)

        let actionCard = LGActionCard(
            title: "模块扩展",
            subtitle: "v1.2.0",
            tagText: "工具",
            statusText: "已就绪",
            systemImage: "puzzlepiece.extension"
        ) {}
        let progressCard = LGTaskProgressCard(
            title: "资源同步",
            isActive: true,
            statusText: "进行中",
            current: 18,
            total: 24,
            activeItemName: "theme-tokens.json",
            detail: "正在校验对比度"
        ) {
            HStack {
                LGStatPill(count: 16, label: "完成", color: .green)
                LGStatPill(count: 2, label: "跳过", color: .orange)
            }
        }
        _ = (actionCard, progressCard)
    }

    @Test("Metric and ring components default animatesOnAppear to false and support explicit opt-in")
    func metricAndRingAppearAnimationDefaults() {
        let ringItems = [
            LGActivityRingItem(label: "活动", progress: 0.85, startColor: .blue, endColor: .cyan),
        ]

        // Defaults prevent mid-scroll count-up/sweep rasterization churn.
        let defaultDouble = LGRollingNumber(value: 128_450.50, precision: 2)
        let defaultInt = LGRollingNumber(value: 42)
        let defaultCard = LGStatisticCard(label: "MRR", value: 128_450.50, precision: 2)
        let defaultGauge = LGGauge(value: 68, in: 0...100)
        let defaultRings = LGActivityRings(rings: ringItems)
        let defaultNumericStat = LGStatistic(title: "组件总数", value: 94.0)
        let defaultStringStat = LGStatistic(title: "外部依赖", value: "0")

        #expect(defaultDouble.animatesOnAppear == false)
        #expect(defaultInt.animatesOnAppear == false)
        #expect(defaultCard.animatesOnAppear == false)
        #expect(defaultGauge.animatesOnAppear == false)
        #expect(defaultRings.animatesOnAppear == false)
        #expect(defaultNumericStat.animatesOnAppear == false)
        #expect(defaultStringStat.animatesOnAppear == false)

        // Explicit opt-in remains supported across all components.
        let optInDouble = LGRollingNumber(value: 128_450.50, precision: 2, animatesOnAppear: true)
        let optInInt = LGRollingNumber(value: 42, animatesOnAppear: true)
        let optInCard = LGStatisticCard(label: "MRR", value: 128_450.50, precision: 2, animatesOnAppear: true)
        let optInGauge = LGGauge(value: 68, in: 0...100, animatesOnAppear: true)
        let optInRings = LGActivityRings(rings: ringItems, animatesOnAppear: true)
        let optInStat = LGStatistic(title: "组件总数", value: 94.0, animatesOnAppear: true)

        #expect(optInDouble.animatesOnAppear == true)
        #expect(optInInt.animatesOnAppear == true)
        #expect(optInCard.animatesOnAppear == true)
        #expect(optInGauge.animatesOnAppear == true)
        #expect(optInRings.animatesOnAppear == true)
        #expect(optInStat.animatesOnAppear == true)
    }
}
