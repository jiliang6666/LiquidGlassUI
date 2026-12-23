import Foundation
@testable import LiquidGlassUI
import SwiftUI
import Testing

@MainActor
struct ControlLogicTests {
    // MARK: Slider math

    @Test("Glass slider snapping starts from the lower bound and clamps")
    func sliderSnapping() {
        // Bounds 3...100 with step 5 must land on 3, 8, 13 … not on multiples of 5.
        let v = LGGlassSlider.snappedValue(x: 8 + 1, knobSize: 16, usableWidth: 200, range: 3...100, step: 5)
        #expect((v - 3).truncatingRemainder(dividingBy: 5) == 0)
        #expect(LGGlassSlider.snappedValue(x: -50, knobSize: 16, usableWidth: 200, range: 0...10, step: 1) == 0)
        #expect(LGGlassSlider.snappedValue(x: 9_999, knobSize: 16, usableWidth: 200, range: 0...10, step: 1) == 10)
        // Zero width and non-finite inputs must never return NaN or trap.
        #expect(LGGlassSlider.snappedValue(x: 5, knobSize: 16, usableWidth: 0, range: 0...10, step: 1).isFinite)
        #expect(LGGlassSlider.snappedValue(x: .nan, knobSize: 16, usableWidth: 200, range: 0...10, step: 1) == 0)
        #expect(LGRangeSlider.clamped(.nan, thumb: .lower, lower: 20, upper: 60, bounds: 0...100, minSpan: 10) == 20)
        #expect(LGRangeSlider.clamped(.nan, thumb: .upper, lower: 20, upper: 60, bounds: 0...100, minSpan: 10) == 60)
    }

    @Test("Range slider keeps thumbs inside bounds and minSpan apart")
    func rangeSliderClamping() {
        let bounds = 0.0...100.0
        #expect(LGRangeSlider.clamped(90, thumb: .lower, lower: 20, upper: 60, bounds: bounds, minSpan: 10) == 50)
        #expect(LGRangeSlider.clamped(-5, thumb: .lower, lower: 20, upper: 60, bounds: bounds, minSpan: 10) == 0)
        #expect(LGRangeSlider.clamped(25, thumb: .upper, lower: 20, upper: 60, bounds: bounds, minSpan: 10) == 30)
        #expect(LGRangeSlider.clamped(500, thumb: .upper, lower: 20, upper: 60, bounds: bounds, minSpan: 10) == 100)
        // Degenerate span larger than the range never escapes bounds.
        let tight = LGRangeSlider.clamped(5, thumb: .lower, lower: 0, upper: 3, bounds: 0.0...3.0, minSpan: 10)
        #expect(tight >= 0 && tight <= 3)
        #expect(LGRangeSlider.nearestThumb(to: 10, lower: 20, upper: 80) == .lower)
        #expect(LGRangeSlider.nearestThumb(to: 70, lower: 20, upper: 80) == .upper)
    }

    // MARK: Calendar

    @Test("Calendar math honors firstWeekday and preserves the time of day")
    func calendarMath() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2 // Monday
        let symbols = LGCalendarMath.orderedWeekdaySymbols(calendar: calendar)
        #expect(symbols.count == 7)
        #expect(symbols.first == calendar.shortWeekdaySymbols[1])
        #expect(symbols.last == calendar.shortWeekdaySymbols[0])

        // 1 Dec 2026 is a Tuesday: with Monday first there is exactly one leading blank.
        let december = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1)))
        let cells = LGCalendarMath.monthCells(for: december, calendar: calendar)
        #expect(cells.prefix(while: { $0 == nil }).count == 1)
        #expect(cells.compactMap { $0 }.count == 31)

        calendar.firstWeekday = 1 // Sunday
        let sundayCells = LGCalendarMath.monthCells(for: december, calendar: calendar)
        #expect(sundayCells.prefix(while: { $0 == nil }).count == 2)

        let existing = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 10, minute: 41, second: 7)))
        let picked = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 5)))
        let merged = LGCalendarMath.merging(day: picked, keepingTimeOf: existing, calendar: calendar)
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: merged)
        #expect(parts.year == 2027 && parts.month == 1 && parts.day == 5)
        #expect(parts.hour == 10 && parts.minute == 41 && parts.second == 7)
    }

    // MARK: Text inputs

    @Test("OTP sanitizing keeps ASCII alphanumerics and truncates")
    func otpSanitizing() {
        #expect(LGInputOTP.sanitized("12-34 56789", length: 6) == "123456")
        #expect(LGInputOTP.sanitized("²½٣٤", length: 6) == "")
        #expect(LGInputOTP.sanitized("ab12", length: 3) == "ab1")
        #expect(LGInputOTP.sanitized("", length: 6) == "")
    }

    @Test("Tag input splits pasted text on separators and drops empties")
    func tagCandidates() {
        #expect(LGInputTag.candidates(from: "a, b，c;d\n e ") == ["a", "b", "c", "d", "e"])
        #expect(LGInputTag.candidates(from: " , ,, ").isEmpty)
        #expect(LGInputTag.candidates(from: "solo") == ["solo"])
    }

    @Test("Autocomplete filters case-insensitively and excludes the exact query")
    func autocompleteFilter() {
        let all = ["Apple", "apple pie", "Banana"]
        #expect(LGAutocomplete.filtered(all, query: "apple", limit: 6) == ["Apple", "apple pie"].filter { $0 != "apple" })
        #expect(LGAutocomplete.filtered(all, query: "", limit: 2) == ["Apple", "apple pie"])
        #expect(LGAutocomplete.filtered(all, query: "zzz", limit: 6).isEmpty)
    }

    @Test("Mention trigger must start a word")
    func mentionQuery() {
        #expect(LGMentionInput.activeQuery(in: "hi @yu", trigger: "@") == "yu")
        #expect(LGMentionInput.activeQuery(in: "@", trigger: "@") == "")
        #expect(LGMentionInput.activeQuery(in: "mail a@b", trigger: "@") == nil)
        #expect(LGMentionInput.activeQuery(in: "hi @yu done", trigger: "@") == nil)
        #expect(LGMentionInput.activeQuery(in: "no trigger", trigger: "@") == nil)
    }

    @Test("Pagination jumper parses full-width digits and ignores junk")
    func pageParsing() {
        #expect(LGPaginationBar.parsePage("３") == 3)
        #expect(LGPaginationBar.parsePage(" 12 ") == 12)
        #expect(LGPaginationBar.parsePage("abc") == nil)
        #expect(LGPaginationBar.parsePage("") == nil)
    }

    // MARK: Countdown & charts

    @Test("Countdown rounds up and never goes negative")
    func countdownMath() {
        let now = Date(timeIntervalSince1970: 1_000)
        #expect(LGCountdown.remainingSeconds(until: now.addingTimeInterval(0.2), now: now) == 1)
        #expect(LGCountdown.remainingSeconds(until: now.addingTimeInterval(61), now: now) == 61)
        #expect(LGCountdown.remainingSeconds(until: now.addingTimeInterval(-30), now: now) == 0)
        #expect(LGCountdown.formatted(3725) == "01:02:05")
    }

    @Test("Chart math tolerates NaN, infinity, and slot counts larger than the series")
    func chartRobustness() {
        let points = LGChartMath.plotPoints(
            values: [0, .nan, 100],
            minValue: 0,
            maxValue: 100,
            size: CGSize(width: 200, height: 100)
        )
        #expect(points.allSatisfy { $0.x.isFinite && $0.y.isFinite })
        // A shorter series on a 5-slot axis keeps its first points aligned with the shared X grid.
        let short = LGChartMath.plotPoints(
            values: [0, 100],
            minValue: 0,
            maxValue: 100,
            size: CGSize(width: 400, height: 100),
            slotCount: 5
        )
        #expect(short[1].x == 100)
        let scale = LGChartMath.niceScale(for: [.nan, .infinity, 3, 9])
        #expect(scale.ticks.allSatisfy { $0.isFinite })
        let big = LGChartMath.niceScale(for: [1e17, 1e17 + 16], includeZero: false)
        #expect(big.ticks.count <= 65)
    }

    @Test("Dropdown items keep a stable identity across rebuilds")
    func dropdownIdentity() {
        let a = LGDropdownItem(title: "Copy") {}
        let b = LGDropdownItem(title: "Copy") {}
        #expect(a.id == b.id)
    }
}
