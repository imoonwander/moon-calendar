import SwiftUI

/// A widget grid owns its available rectangle; text cannot claim a sibling's width.
struct WidgetCalendarLayout {
    let width: CGFloat
    let height: CGFloat
    var mediumDateWidth: CGFloat { min(80, max(64, width * 0.22)) }
    var mediumGridWidth: CGFloat { max(0, width - mediumDateWidth - 17) }
    func rowHeight(weeks: Int, lunar: Bool) -> CGFloat {
        max(1, (height - (lunar ? 20 : 16) - CGFloat(max(0, weeks - 1)) * (lunar ? 2 : 1)) / CGFloat(max(1, weeks)))
    }
}

struct WidgetMonthGrid: View {
    let calendar: MobileCalendar
    let date: Date
    let palette: MobilePalette
    let lunar: Bool
    var options = CalendarDisplayOptions()
    var body: some View {
        GeometryReader { proxy in
            let dates = lunar ? calendar.widgetMonthDates(date).map(Optional.some) : calendar.data.monthCells(date)
            let weeks = dates.count / 7
            let row = WidgetCalendarLayout(width: proxy.size.width, height: proxy.size.height).rowHeight(weeks: weeks, lunar: lunar)
            VStack(spacing: lunar ? 6 : 4) {
                HStack(spacing: 0) {
                    ForEach(Array(calendar.language.weekdays.enumerated()), id: \.offset) { _, name in
                        Text(name).font(.system(size: lunar ? 10 : 9, weight: .medium))
                            .foregroundStyle(palette.secondary).frame(maxWidth: .infinity)
                    }
                }.frame(height: lunar ? 14 : 12)
                Grid(horizontalSpacing: 0, verticalSpacing: lunar ? 2 : 1) {
                    ForEach(0..<weeks, id: \.self) { week in
                        GridRow {
                            ForEach(0..<7, id: \.self) { day in
                                if let value = dates[week * 7 + day] { cell(value, row: row, column: proxy.size.width / 7) }
                                else { Color.clear.frame(maxWidth: .infinity).frame(height: row) }
                            }
                        }
                    }
                }
            }
        }
    }
    private func cell(_ value: Date, row: CGFloat, column: CGFloat) -> some View {
        let today = calendar.data.gregorian.isDate(value, inSameDayAs: date)
        let current = calendar.data.gregorian.isDate(value, equalTo: date, toGranularity: .month)
        let event = (options.showHolidays ? calendar.data.festival(value) : nil) ?? (options.showTerms ? calendar.data.solarTerm(value) : nil)
        let status = calendar.data.holidayStatus(value)
        let daySize = min(column - 2, min(lunar ? 27 : 20, max(12, row - (lunar ? 13 : 0))))
        return VStack(spacing: 1) {
            Text(calendar.format(value, "d"))
                .font(.system(size: lunar ? 17 : min(11, daySize * 0.62), weight: today ? .semibold : .regular))
                .monospacedDigit()
                .minimumScaleFactor(0.75)
                .foregroundStyle(today ? palette.selectedText : palette.text)
                .frame(width: daySize, height: daySize)
                .background(today ? palette.accent : .clear, in: Circle())
                .overlay(alignment: .topTrailing) {
                    if lunar, options.showHolidays, current, let status {
                        Text(calendar.language == .english ? (status.tag == "休" ? "O" : "W") : status.tag)
                            .font(.system(size: 6, weight: .medium)).foregroundStyle(status.tag == "休" ? palette.accent : palette.workday)
                            .offset(x: 5, y: -1)
                    }
                }
            if lunar {
                Text(event.map { calendar.language.dateName($0, short: true) } ?? (options.showLunar ? calendar.lunar(value) : ""))
                    .font(.system(size: 9, weight: event == nil ? .regular : .medium))
                    .foregroundStyle(event == nil ? palette.secondary : palette.eventText)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
        }
        .frame(maxWidth: .infinity).frame(height: row)
        .opacity(current ? 1 : 0.30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(calendar.format(value, calendar.language.fullPattern) + ", " + calendar.lunar(value, full: true))
    }
}
