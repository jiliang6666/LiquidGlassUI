import SwiftUI

@MainActor
private enum LGDateFormatters {
    /// ISO-style display formats are intentionally locale/calendar independent so they stay stable.
    static let dateOnly: DateFormatter = make("yyyy-MM-dd")
    static let dateAndTime: DateFormatter = make("yyyy-MM-dd HH:mm")

    private static func make(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter
    }
}

/// Pure calendar-grid math shared by `LGCalendar` and unit tests.
public enum LGCalendarMath {
    /// Weekday symbols rotated so the first entry matches `calendar.firstWeekday`.
    public static func orderedWeekdaySymbols(calendar: Calendar) -> [String] {
        let symbols = calendar.shortWeekdaySymbols
        guard symbols.count == 7 else { return symbols }
        let start = max(0, min(6, calendar.firstWeekday - 1))
        return Array(symbols[start...] + symbols[..<start])
    }

    /// Month grid: leading blanks (`nil`) followed by every day of the month containing `month`.
    public static func monthCells(for month: Date, calendar: Calendar) -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month),
              let first = calendar.date(from: calendar.dateComponents([.year, .month], from: month))
        else { return [] }
        let weekday = calendar.component(.weekday, from: first)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading)
        for day in range {
            cells.append(calendar.date(byAdding: .day, value: day - 1, to: first))
        }
        return cells
    }

    /// Applies the year/month/day of `day` to `existing`, preserving its time of day.
    public static func merging(day: Date, keepingTimeOf existing: Date, calendar: Calendar) -> Date {
        let dayParts = calendar.dateComponents([.year, .month, .day], from: day)
        let timeParts = calendar.dateComponents([.hour, .minute, .second], from: existing)
        var merged = DateComponents()
        merged.year = dayParts.year
        merged.month = dayParts.month
        merged.day = dayParts.day
        merged.hour = timeParts.hour
        merged.minute = timeParts.minute
        merged.second = timeParts.second
        return calendar.date(from: merged) ?? day
    }
}

/// Custom frosted glass calendar grid supporting month navigation, today marker, disabled dates,
/// locale-aware weekday order, and time-of-day preservation.
public struct LGCalendar: View {
    @Binding public var selectedDate: Date
    public var isDateDisabled: ((Date) -> Bool)?
    public var minimumDate: Date?
    public var maximumDate: Date?
    public var onSelect: ((Date) -> Void)?
    public var tint: Color?
    public var cellSize: CGFloat?
    public var width: CGFloat?

    @State private var displayedMonth: Date
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale

    public init(
        selectedDate: Binding<Date>,
        minimumDate: Date? = nil,
        maximumDate: Date? = nil,
        isDateDisabled: ((Date) -> Bool)? = nil,
        onSelect: ((Date) -> Void)? = nil,
        tint: Color? = nil,
        cellSize: CGFloat? = nil,
        width: CGFloat? = nil
    ) {
        _selectedDate = selectedDate
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        self.isDateDisabled = isDateDisabled
        self.onSelect = onSelect
        self.tint = tint
        self.cellSize = cellSize
        self.width = width
        let comps = Calendar.current.dateComponents([.year, .month], from: selectedDate.wrappedValue)
        _displayedMonth = State(initialValue: Calendar.current.date(from: comps) ?? selectedDate.wrappedValue)
    }

    private var monthTitle: String {
        displayedMonth.formatted(Date.FormatStyle(locale: locale, calendar: calendar).year().month(.wide))
    }

    private func isDisabled(_ date: Date) -> Bool {
        if let minimumDate, calendar.compare(date, to: minimumDate, toGranularity: .day) == .orderedAscending { return true }
        if let maximumDate, calendar.compare(date, to: maximumDate, toGranularity: .day) == .orderedDescending { return true }
        return isDateDisabled?(date) ?? false
    }

    public var body: some View {
        let cells = LGCalendarMath.monthCells(for: displayedMonth, calendar: calendar)
        let symbols = LGCalendarMath.orderedWeekdaySymbols(calendar: calendar)
        let overrideAccent = tint ?? overrides.tint
        let resolvedTint = overrideAccent ?? theme.accent
        let cell = cellSize.flatMap { $0.isFinite ? max(18, $0) : nil } ?? config.scaledSpace(28)
        let minimumCalendarWidth = cell * 7 + 4 * 6 + LG.Space.md * 2
        let resolvedWidth = width.flatMap { $0.isFinite ? max(160, $0) : nil } ?? max(config.scaledSpace(256), minimumCalendarWidth)
        VStack(spacing: LG.Space.md) {
            HStack {
                LGIconButton(
                    systemImage: "chevron.backward",
                    label: LGStrings.text("lg.calendar.previousMonth", defaultValue: "上个月"),
                    tooltip: "",
                    tint: overrideAccent,
                    size: 24
                ) {
                    shiftMonth(-1)
                }
                Spacer()
                Text(monthTitle)
                    .font(.system(size: config.scaledFont(12), weight: .semibold, design: config.fontDesign).monospacedDigit())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                LGIconButton(
                    systemImage: "chevron.forward",
                    label: LGStrings.text("lg.calendar.nextMonth", defaultValue: "下个月"),
                    tooltip: "",
                    tint: overrideAccent,
                    size: 24
                ) {
                    shiftMonth(1)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(symbols.enumerated()), id: \.offset) { _, sym in
                    Text(sym)
                        .font(.system(size: config.scaledFont(10), weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(height: 22)
                        .accessibilityHidden(true)
                }

                ForEach(Array(cells.enumerated()), id: \.offset) { _, maybeDate in
                    if let date = maybeDate {
                        dayCell(date, size: cell, accent: resolvedTint, usesCustomTint: overrideAccent != nil)
                    } else {
                        Color.clear.frame(height: cell)
                    }
                }
            }
        }
        .padding(LG.Space.md)
        .frame(width: resolvedWidth)
        .onChange(of: selectedDate) { _, next in
            // Keep the visible month in sync with external selection changes.
            if !calendar.isDate(next, equalTo: displayedMonth, toGranularity: .month) {
                displayedMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: next)) ?? next
            }
        }
    }

    private func dayCell(_ date: Date, size: CGFloat, accent: Color, usesCustomTint: Bool) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let disabled = isDisabled(date)
        return LGFocusButton(
            cornerRadius: 8,
            isEnabled: !disabled,
            accessibilityText: date.formatted(Date.FormatStyle(date: .complete, time: .omitted, locale: locale, calendar: calendar)),
            interaction: .row,
            liftsOnHover: false,
            action: {
                let merged = LGCalendarMath.merging(day: date, keepingTimeOf: selectedDate, calendar: calendar)
                selectedDate = merged
                onSelect?(merged)
            }
        ) { hovered in
            Text("\(calendar.component(.day, from: date))")
                .font(.system(size: config.scaledFont(11.5), weight: (isSelected || isToday) ? .semibold : .regular, design: config.fontDesign).monospacedDigit())
                .foregroundStyle(isSelected ? .white : (isToday ? accent : (disabled ? Color.primary.opacity(0.35) : .primary)))
                .frame(width: size, height: size)
                .background {
                    if isSelected {
                        Circle().fill(accent)
                    } else if hovered && !disabled {
                        Circle().fill(usesCustomTint ? accent.opacity(0.14) : theme.selectionFill)
                    } else if isToday {
                        Circle().strokeBorder(accent.opacity(0.6), lineWidth: config.borderWidth(1))
                    }
                }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func shiftMonth(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
        }
    }
}

/// Glass date picker popover button wrapping `LGCalendar`.
public struct LGDatePicker: View {
    public var placeholder: String?
    @Binding public var date: Date
    public var showsTime: Bool
    public var minimumDate: Date?
    public var maximumDate: Date?
    public var tint: Color?
    public var height: CGFloat?
    public var minWidth: CGFloat?
    public var cornerRadius: CGFloat?

    @State private var isOpen = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        placeholder: String? = nil,
        date: Binding<Date>,
        showsTime: Bool = false,
        minimumDate: Date? = nil,
        maximumDate: Date? = nil,
        tint: Color? = nil,
        height: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        cornerRadius: CGFloat? = nil
    ) {
        self.placeholder = placeholder
        _date = date
        self.showsTime = showsTime
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        self.tint = tint
        self.height = height
        self.minWidth = minWidth
        self.cornerRadius = cornerRadius
    }

    private var formatted: String {
        (showsTime ? LGDateFormatters.dateAndTime : LGDateFormatters.dateOnly).string(from: date)
    }

    public var body: some View {
        let label = placeholder ?? LGStrings.text("lg.date.select", defaultValue: "选择日期")
        let resolvedTint = tint ?? overrides.tint
        let resolvedHeight = overrides.resolvedControlHeight(explicit: height, fallback: config.scaledSpace(LG.Layout.controlHeight))
        let resolvedMinWidth = minWidth.flatMap { $0.isFinite ? max(80, $0) : nil } ?? 148
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)

        LGFocusButton(
            cornerRadius: effectiveRadius,
            accessibilityText: label,
            interaction: .row,
            liftsOnHover: false,
            scalesCornerRadius: false
        ) {
            isOpen.toggle()
        } label: { _ in
            HStack(spacing: LG.Space.sm) {
                Image(systemName: showsTime ? "calendar.badge.clock" : "calendar")
                    .font(.system(size: 12))
                    .foregroundStyle(resolvedTint ?? theme.icon)
                Text(formatted)
                    .font(.system(size: config.scaledFont(12), design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
            }
            .padding(.horizontal, config.scaledSpace(11))
            .frame(minWidth: resolvedMinWidth, minHeight: resolvedHeight)
            .lgControlSurface(active: isOpen, cornerRadius: LG.Radius.sm, cornerRadiusOverride: cornerRadius, tint: resolvedTint)
        }
        .accessibilityValue(formatted)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            VStack(spacing: 0) {
                LGCalendar(
                    selectedDate: $date,
                    minimumDate: minimumDate,
                    maximumDate: maximumDate,
                    onSelect: { _ in
                        if !showsTime { isOpen = false }
                    },
                    tint: resolvedTint
                )
                if showsTime {
                    LGSoftDivider()
                    LGTimePicker(date: $date, tint: resolvedTint)
                        .padding(LG.Space.md)
                }
            }
            .lgPopoverBody()
            #if os(iOS)
            .presentationCompactAdaptation(.popover)
            #endif
        }
    }
}

/// Compact hour/minute glass stepper picker usable standalone or inside `LGDatePicker`.
public struct LGTimePicker: View {
    @Binding public var date: Date
    public var tint: Color?
    public var height: CGFloat?

    @Environment(\.calendar) private var calendar
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(date: Binding<Date>, tint: Color? = nil, height: CGFloat? = nil) {
        _date = date
        self.tint = tint
        self.height = height
    }

    private func setting(hour: Int? = nil, minute: Int? = nil) {
        let h = hour ?? calendar.component(.hour, from: date)
        let m = minute ?? calendar.component(.minute, from: date)
        if let updated = calendar.date(bySettingHour: h, minute: m, second: 0, of: date) {
            date = updated
        }
    }

    private var hourBinding: Binding<Int> {
        Binding(get: { calendar.component(.hour, from: date) }, set: { setting(hour: $0) })
    }

    private var minuteBinding: Binding<Int> {
        Binding(get: { calendar.component(.minute, from: date) }, set: { setting(minute: $0) })
    }

    public var body: some View {
        let resolvedTint = tint ?? overrides.tint
        HStack(spacing: config.scaledSpace(LG.Space.sm)) {
            LGStepper(value: hourBinding, in: 0...23, unitSuffix: "h", tint: resolvedTint, height: height)
            Text(":").font(LG.Font.callout.weight(.semibold)).foregroundStyle(.secondary)
            LGStepper(value: minuteBinding, in: 0...59, step: 1, unitSuffix: "m", tint: resolvedTint, height: height)
        }
    }
}
