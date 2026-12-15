import SwiftUI

enum WidgetCardSize: Equatable { case small, medium, large }

/// Pure SwiftUI content shared with the app test host for native size snapshots.
struct CalendarWidgetContent: View {
    let calendar: MobileCalendar
    let date: Date
    let size: WidgetCardSize
    var options = CalendarDisplayOptions()
    @Environment(\.colorScheme) private var scheme
    private var palette: MobilePalette { MobilePalette(theme: options.theme) }
    var body: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(calendar.format(date, calendar.text("M月 · EEEE", "MMM · EEE"))).font(.caption.weight(.medium))
                    Spacer(minLength: 0)
                    Image(systemName: "calendar").font(.caption)
                }
                Text(calendar.format(date, "d")).font(.system(size: 46, weight: .medium))
                    .foregroundStyle(palette.text).minimumScaleFactor(0.7)
                Text([options.showLunar ? calendar.lunar(date, full: true) : nil,
                      options.showZodiac ? calendar.zodiac(date) : nil].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 10)).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if options.showHolidays { Text(calendar.workdaySummary(date)).font(.system(size: 9)).foregroundStyle(palette.secondary).lineLimit(1) }
                if options.showTerms { Text(calendar.termSummary(date)).font(.caption2).foregroundStyle(palette.secondary).lineLimit(2) }
            }.foregroundStyle(palette.text)
        case .medium:
            GeometryReader { proxy in
                let layout = WidgetCalendarLayout(width: proxy.size.width, height: proxy.size.height)
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(calendar.format(date, "d")).font(.system(size: 34, weight: .medium)).monospacedDigit()
                        Text(calendar.format(date, "EEEE")).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
                        if options.showLunar { Text(calendar.lunar(date, full: true)).font(.system(size: 9)).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.75) }
                        if options.showZodiac { Text(calendar.zodiac(date)).font(.system(size: 9)).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.75) }
                        if options.showHolidays { Text(calendar.workdaySummary(date)).font(.system(size: 8)).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.75) }
                        if options.showTerms { Text(calendar.termSummary(date)).font(.system(size: 8)).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.75) }
                    }.frame(width: layout.mediumDateWidth, height: proxy.size.height, alignment: .leading)
                        .clipped()
                    Rectangle().fill(palette.secondary.opacity(0.2)).frame(width: 1)
                    VStack(spacing: 5) {
                        Text(calendar.format(date, calendar.language.monthPattern)).font(.system(size: 12, weight: .semibold))
                            .lineLimit(1).minimumScaleFactor(0.8)
                        WidgetMonthGrid(calendar: calendar, date: date, palette: palette, lunar: false, options: options)
                    }.frame(width: layout.mediumGridWidth, height: proxy.size.height)
                }.foregroundStyle(palette.text)
            }
        case .large:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(calendar.format(date, calendar.language.monthPattern)).font(.system(size: 19, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 8)
                    Text(calendar.format(date, "EEEE")).font(.system(size: 11)).foregroundStyle(palette.secondary)
                        .lineLimit(1)
                }
                WidgetMonthGrid(calendar: calendar, date: date, palette: palette, lunar: true, options: options)
                    .frame(maxHeight: .infinity)
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(calendar.format(date, calendar.language.dayPattern))
                        if options.showLunar { Text(calendar.lunar(date, full: true)) }
                        Spacer(minLength: 4)
                        if options.showZodiac { Text(calendar.zodiac(date)).foregroundStyle(palette.secondary) }
                    }
                    HStack {
                        if options.showTerms { Text(calendar.termSummary(date)) }
                        Spacer(minLength: 4)
                        if options.showHolidays { Text(calendar.workdaySummary(date)) }
                    }.foregroundStyle(palette.secondary)
                }.font(.system(size: 10)).lineLimit(1).minimumScaleFactor(0.8)
            }.foregroundStyle(palette.text)

        }
    }
}
