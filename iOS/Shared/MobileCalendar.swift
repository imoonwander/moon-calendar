import Foundation
import SwiftUI

/// Shared by the iPhone app and its widgets. No network or invented progress data.
struct MobileCalendar {
    let data: CalendarData
    let language: CalendarLanguage

    static func load(language: CalendarLanguage = .initial) throws -> Self {
        guard let resources = Bundle.main.resourceURL else { throw CocoaError(.fileReadNoSuchFile) }
        return try Self(data: CalendarData(resources: resources), language: language)
    }
    func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.calendar = data.gregorian
        formatter.timeZone = CalendarData.zone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
    func lunar(_ date: Date, full: Bool = false) -> String { language.lunar(date, data: data, full: full) }
    func zodiac(_ date: Date, includeRange: Bool = false) -> String {
        language.zodiac(date, data: data, includeRange: includeRange)
    }
    func termSummary(_ date: Date) -> String {
        if let name = data.solarTerm(date) { return language.dateName(name) }
        guard let next = data.nextTerm(after: date) else { return text("该年节气数据未收录", "Solar-term data unavailable") }
        return "\(language.dateName(next.name)) · \(format(next.date, language.dayPattern))"
    }
    func workdaySummary(_ date: Date) -> String {
        guard data.gregorian.component(.year, from: date) == data.holidays.year else {
            return text("该年班休数据未收录", "Holiday data unavailable")
        }
        if let status = data.holidayStatus(date) { return language.dateName(status.name) }
        let weekend = data.gregorian.isDateInWeekend(date)
        return weekend ? text("周末", "Weekend") : text("正常工作日", "Regular workday")
    }
    func shiftMonth(_ month: Date, selected: Date, by amount: Int) -> (month: Date, selected: Date)? {
        guard let next = data.gregorian.date(byAdding: .month, value: amount, to: month),
              (1901...2099).contains(data.gregorian.component(.year, from: next)) else { return nil }
        let c = data.gregorian.dateComponents([.year, .month], from: next)
        let day = min(data.gregorian.component(.day, from: selected), data.gregorian.range(of: .day, in: .month, for: next)!.count)
        return (next, data.date(c.year!, c.month!, day))
    }
    func url(for date: Date) -> URL { URL(string: "moon-calendar://date/\(data.key(date))")! }
    /// Validate external links before calling the original trusted-resource date parser.
    func date(from url: URL) -> Date? {
        guard url.scheme == "moon-calendar", url.host == "date", url.query == nil, url.fragment == nil else { return nil }
        let key = String(url.path.dropFirst())
        let parts = key.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1901...2099).contains(year), (1...12).contains(month), (1...31).contains(day) else { return nil }
        let result = data.date(year, month, day)
        return data.key(result) == key ? result : nil
    }
    /// Six complete weeks keep large widgets stable across five- and six-row months.
    func widgetMonthDates(_ date: Date) -> [Date] {
        let parts = data.gregorian.dateComponents([.year, .month], from: date)
        let first = data.date(parts.year!, parts.month!, 1)
        let offset = (data.gregorian.component(.weekday, from: first) + 5) % 7
        return (0..<42).compactMap { data.gregorian.date(byAdding: .day, value: $0 - offset, to: first) }
    }
    func timelineDates(from now: Date, count: Int = 8) -> [Date] {
        let start = data.gregorian.startOfDay(for: now)
        return [now] + (1..<max(1, count)).compactMap { data.gregorian.date(byAdding: .day, value: $0, to: start) }
    }
}

struct MobilePalette {
    let theme: CalendarTheme
    init(theme: CalendarTheme) { self.theme = theme }
    init(dark: Bool) { theme = dark ? .mint : .fresh }
    var dark: Bool { theme.isDark }
    var background: Color { theme.background }
    var surface: Color { theme.background }
    var text: Color { theme.text }
    var secondary: Color { theme.secondary }
    var accent: Color { theme.accent }
    var selectedText: Color { theme.selectedText }
    var eventText: Color { theme.eventText }
    var workday: Color { theme.workday }
}

/// Shared app/widget month grid; only the app installs tap actions.
struct MobileMonthGrid: View {
    let calendar: MobileCalendar
    let month: Date
    let selected: Date
    let palette: MobilePalette
    var compact = false
    var compactDaySize: CGFloat = 16
    var showLunar = true
    var showTerms = true
    var showHolidays = true
    var dateRowHeight: CGFloat = 57
    var select: ((Date) -> Void)?
    private var rowHeight: CGFloat { compact ? compactDaySize : dateRowHeight }
    var body: some View {
        VStack(spacing: compact ? 3 : 8) {
            HStack(spacing: 0) {
                ForEach(Array(calendar.language.weekdays.enumerated()), id: \.offset) { _, name in
                    Text(name).font(.system(size: compact ? 9 : 12, weight: .medium))
                        .foregroundStyle(palette.secondary).frame(maxWidth: .infinity)
                }
            }.accessibilityHidden(true)
            let cells = calendar.data.monthCells(month)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: compact ? 1 : 3) {
                ForEach(cells.indices, id: \.self) { index in
                    if let date = cells[index] {
                        if let select {
                            Button { select(date) } label: { cell(date) }.buttonStyle(.plain)
                                .accessibilityIdentifier("day-\(calendar.data.key(date))")
                                .accessibilityLabel(accessibilityLabel(date))
                                .accessibilityAddTraits(isSelected(date) ? .isSelected : [])
                        } else { cell(date).accessibilityLabel(accessibilityLabel(date)) }
                    } else { Color.clear.frame(height: rowHeight).accessibilityHidden(true) }
                }
            }
        }
    }
    private func isSelected(_ date: Date) -> Bool { calendar.data.gregorian.isDate(date, inSameDayAs: selected) }
    private func accessibilityLabel(_ date: Date) -> String {
        [calendar.format(date, calendar.language.fullPattern), calendar.lunar(date, full: true), calendar.workdaySummary(date)].joined(separator: ", ")
    }
    private func cell(_ date: Date) -> some View {
        let selected = isSelected(date)
        let status = showHolidays ? calendar.data.holidayStatus(date) : nil
        let event = (showHolidays ? calendar.data.festival(date) : nil) ?? (showTerms ? calendar.data.solarTerm(date) : nil)
        let secondary = event.map { calendar.language.dateName($0, short: true) } ?? (showLunar ? calendar.lunar(date) : "")
        return VStack(spacing: 3) {
            Text("\(calendar.data.gregorian.component(.day, from: date))")
                .font(.system(size: compact ? (compactDaySize > 20 ? 14 : 10) : 20, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? palette.selectedText : palette.text)
                .frame(width: compact ? compactDaySize : 36, height: compact ? compactDaySize : 36)
                .background(selected ? palette.accent : .clear, in: Circle())
                .overlay(Circle().strokeBorder(!selected && calendar.data.gregorian.isDateInToday(date) ? palette.accent : .clear, lineWidth: 1))
                .overlay(alignment: .topTrailing) {
                    if !compact, let status {
                        Text(calendar.language == .english ? (status.tag == "休" ? "O" : "W") : status.tag)
                            .font(.system(size: 8, weight: .medium)).foregroundStyle(status.tag == "休" ? palette.accent : palette.workday)
                            .offset(x: 5, y: -2).accessibilityHidden(true)
                    }
                }
            if !compact {
                Text(secondary).font(.system(size: 10, weight: event == nil ? .regular : .medium))
                    .foregroundStyle(event == nil ? palette.secondary : palette.eventText)
                    .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
            }
        }.frame(maxWidth: .infinity).frame(height: rowHeight).contentShape(Rectangle())
    }
}
