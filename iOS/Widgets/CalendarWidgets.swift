import SwiftUI
import WidgetKit
import AppIntents

struct CalendarEntry: TimelineEntry {
    let date: Date
    let calendar: MobileCalendar?
    var options: CalendarWidgetIntent = CalendarWidgetIntent()
}

struct CalendarProvider: AppIntentTimelineProvider {
    var language: CalendarLanguage = .chinese
    func placeholder(in context: Context) -> CalendarEntry { entry(Date(), CalendarWidgetIntent()) }
    func snapshot(for configuration: CalendarWidgetIntent, in context: Context) async -> CalendarEntry { entry(Date(), configuration) }
    func timeline(for configuration: CalendarWidgetIntent, in context: Context) async -> Timeline<CalendarEntry> {
        let now = Date()
        guard let calendar = try? MobileCalendar.load(language: language) else {
            return Timeline(entries: [CalendarEntry(date: now, calendar: nil, options: configuration)], policy: .after(now.addingTimeInterval(3600)))
        }
        return Timeline(entries: calendar.timelineDates(from: now).map {
            CalendarEntry(date: $0, calendar: calendar, options: configuration)
        }, policy: .atEnd)
    }
    private func entry(_ date: Date, _ options: CalendarWidgetIntent) -> CalendarEntry {
        CalendarEntry(date: date, calendar: try? MobileCalendar.load(language: language), options: options)
    }
}

struct CalendarWidgetView: View {
    let entry: CalendarEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    private var palette: MobilePalette { MobilePalette(theme: entry.options.display.theme) }
    private var accessory: Bool { [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) }
    var body: some View {
        Group {
            if let calendar = entry.calendar {
                content(calendar)
                    .widgetURL(calendar.url(for: entry.date))
            } else {
                Label(CalendarLanguage.initial.text("日期数据不可用", "Calendar unavailable"), systemImage: "calendar.badge.exclamationmark")
                    .font(.caption).widgetURL(URL(string: "moon-calendar://today"))
            }
        }
        .containerBackground(for: .widget) { accessory ? Color.clear : palette.background }
    }
    @ViewBuilder private func content(_ calendar: MobileCalendar) -> some View {
        if entry.options.card == .life {
            if accessory {
                if let timer = LifeTimer(birthKey: entry.options.birthKey ?? "", referenceAge: entry.options.referenceAge, now: entry.date) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(calendar.text("已活 ", "Lived ") + String(timer.daysLived) + calendar.text(" 天", " days")).font(.caption)
                        if entry.options.countdown, family == .accessoryRectangular {
                            Text(calendar.text("还剩 ", "Left ") + String(timer.daysRemaining) + calendar.text(" 天", " days")).font(.caption2)
                        }
                    }
                } else { Text(calendar.text("请设置出生日期", "Set birth date")) }
            } else {
                WidgetLifeContent(calendar: calendar, date: entry.date, birthKey: entry.options.birthKey ?? "",
                    referenceAge: entry.options.referenceAge, countdown: entry.options.countdown, options: entry.options.display,
                    size: family == .systemSmall ? .small : family == .systemMedium ? .medium : .large)
            }
        } else {
            switch family {
            case .accessoryInline:
                Text(entry.options.lunar ? calendar.lunar(entry.date, full: true) : calendar.format(entry.date, calendar.language.dayPattern))
            case .accessoryCircular:
                VStack(spacing: 0) {
                    Text(calendar.format(entry.date, "EEE")).font(.caption2)
                    Text(calendar.format(entry.date, "d")).font(.title.weight(.semibold))
                }.widgetAccentable()
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 3) {
                    if entry.options.terms {
                        Label(calendar.text("节气", "Solar term"), systemImage: "sun.max").font(.caption)
                        Text(calendar.termSummary(entry.date)).font(.headline).minimumScaleFactor(0.7)
                    } else if entry.options.holidays {
                        Text(calendar.workdaySummary(entry.date)).font(.headline)
                    } else if entry.options.zodiac {
                        Text(calendar.zodiac(entry.date)).font(.headline)
                    } else {
                        Text(calendar.format(entry.date, calendar.language.dayPattern)).font(.headline)
                    }
                }.widgetAccentable()
            case .systemSmall:
                CalendarWidgetContent(calendar: calendar, date: entry.date, size: .small, options: entry.options.display)
            case .systemMedium:
                CalendarWidgetContent(calendar: calendar, date: entry.date, size: .medium, options: entry.options.display)
            default:
                CalendarWidgetContent(calendar: calendar, date: entry.date, size: .large, options: entry.options.display)

            }
        }
    }
}

@main
struct CalendarWidgetBundle: WidgetBundle {
    var body: some Widget {
        DateCalendarWidget()
        DateCalendarWidget(language: .english)
    }
}

struct DateCalendarWidget: Widget {
    var language: CalendarLanguage = .chinese
    var kind: String { language == .chinese ? "DateCalendarWidget" : "DateCalendarWidgetEnglish" }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: CalendarWidgetIntent.self, provider: CalendarProvider(language: language)) { entry in CalendarWidgetView(entry: entry) }
            .configurationDisplayName(language.text("日历 · 中文", "Calendar · English"))
            .description(language.text("查看月历、农历与节气。", "Month, lunar dates and solar terms."))
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
