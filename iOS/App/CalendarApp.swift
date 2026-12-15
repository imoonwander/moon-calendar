import SwiftUI
import Combine
import WidgetKit

@main
struct CalendarPhoneApp: App {
    init() {
        CalendarPreferences.migrate()
        WidgetCenter.shared.reloadTimelines(ofKind: "DateCalendarWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "DateCalendarWidgetEnglish")
    }
    var body: some Scene {
        WindowGroup {
            CalendarHome()
        }
    }
}

struct CalendarHome: View {
    @AppStorage("calendar.language") private var language: CalendarLanguage = .initial
    @AppStorage("calendar.theme") private var theme: CalendarTheme = .fresh
    @AppStorage("calendar.showLunar") private var showLunar = true
    @AppStorage("calendar.showTerms") private var showTerms = true
    @AppStorage("calendar.showHolidays") private var showHolidays = true
    @AppStorage("calendar.showZodiac") private var showZodiac = true
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    @State private var selected = Date()
    @State private var month = Date()
    @State private var detail = false
    @State private var settingsPage: PhoneSettingsPage?
    @State private var about = false
    @State private var today = Date()
    private let data = Result { try MobileCalendar.load().data }
    private let clock = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
    private var colorScheme: ColorScheme { theme.colorScheme }

    var body: some View {
        Group {
            switch data {
            case .success(let data):
                let calendar = MobileCalendar(data: data, language: language)
                let palette = MobilePalette(theme: theme)
                GeometryReader { viewport in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            header(calendar, palette).padding(.bottom, 16)
                            MobileMonthGrid(calendar: calendar, month: month, selected: selected, palette: palette,
                                            showLunar: showLunar, showTerms: showTerms, showHolidays: showHolidays,
                                            dateRowHeight: homeRowHeight(viewport.size.height, calendar)) { date in
                                selected = date; detail = true
                            }
                            .contentShape(Rectangle())
                            .accessibilityIdentifier("month-grid")
                            .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { value in
                                let dx = value.translation.width
                                let dy = value.translation.height
                                // Keep vertical scrolling and date taps; only deliberate horizontal swipes change month.
                                guard abs(dx) >= 50, abs(dx) > abs(dy) * 1.5 else { return }
                                withAnimation(.easeInOut(duration: 0.18)) { shift(dx < 0 ? 1 : -1, calendar) }
                            })
                            VStack(spacing: 0) {
                                Spacer(minLength: 8)
                                Divider().overlay(palette.secondary.opacity(0.10))
                                Spacer(minLength: 16)
                            }
                            PhoneCardDeck(calendar: calendar, selectedDate: selected, today: today, palette: palette,
                                          showTerms: showTerms, showHolidays: showHolidays, showZodiac: showZodiac,
                                          openDetails: { detail = true },
                                          configure: { settingsPage = .life },
                                          configureDate: { settingsPage = .date },
                                          configureWeather: { settingsPage = .weather })
                            Button { about = true } label: {
                                Text("Moon Calendar" + " · " + PhoneProductInfo.version)
                                    .font(.system(size: 10)).foregroundStyle(palette.secondary.opacity(0.8))
                                    .frame(maxWidth: .infinity, minHeight: 28)
                            }.buttonStyle(.plain).padding(.top, 4).accessibilityIdentifier("about-product")
                                .accessibilityLabel(calendar.text("关于日历，版本 ", "About Calendar, version ") + PhoneProductInfo.version)
                        }
                        .frame(minHeight: max(0, viewport.size.height - 24), alignment: .top)
                        .padding(.horizontal, 20).padding(.vertical, 12)
                    }
                }
                .background(palette.background.ignoresSafeArea())
                .foregroundStyle(palette.text)
                .sheet(isPresented: $about) { PhoneAbout(language: language) }
                .sheet(isPresented: $detail) { DateDetail(calendar: calendar, date: selected, palette: palette) }
                .sheet(item: $settingsPage) { page in PhoneSettings(language: $language, theme: $theme, showLunar: $showLunar, showTerms: $showTerms, showHolidays: $showHolidays, showZodiac: $showZodiac, initialCard: page.card) }
                .onOpenURL { url in
                    if let date = calendar.date(from: url) { selected = date; month = date; detail = true }
                }
                .onReceive(clock) { _ in refreshToday(calendar) }
                .onChange(of: phase) { _, value in if value == .active { refreshToday(calendar) } }
            case .failure:
                ContentUnavailableView(language.text("无法加载日期数据", "Unable to load calendar"), systemImage: "calendar.badge.exclamationmark", description: Text(language.text("请重新打开应用或重新安装。", "Reopen or reinstall the app.")))
            }
        }
        .preferredColorScheme(colorScheme)
        .tint(theme.accent)
        .environment(\.locale, language.locale)
    }
    private func homeRowHeight(_ height: CGFloat, _ calendar: MobileCalendar) -> CGFloat {
        let weeks = max(1, calendar.data.monthCells(month).count / 7)
        // Header, section spacing, full card pager, compact footer and outer padding.
        let reserved: CGFloat = 44 + 16 + 24 + 224 + 28 + 4 + 24
        let weekdays: CGFloat = 22
        return max(57, min(72, (height - reserved - weekdays - CGFloat(weeks - 1) * 3) / CGFloat(weeks)))
    }

    private func refreshToday(_ calendar: MobileCalendar) {
        let now = Date()
        if !calendar.data.gregorian.isDate(now, inSameDayAs: today) {
            if calendar.data.gregorian.isDate(selected, inSameDayAs: today) { selected = now; month = now }
            today = now
        }
    }
    private func shift(_ amount: Int, _ calendar: MobileCalendar) {
        if let next = calendar.shiftMonth(month, selected: selected, by: amount) { month = next.month; selected = next.selected }
    }
    private func header(_ calendar: MobileCalendar, _ palette: MobilePalette) -> some View {
        HStack(spacing: 6) {
            Text(calendar.format(month, language.monthPattern)).font(.system(size: 24, weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.65).accessibilityIdentifier("month-title")
            Spacer(minLength: 0)
            Button { shift(-1, calendar) } label: { Image(systemName: "chevron.left").frame(width: 36, height: 44) }
                .accessibilityLabel(calendar.text("上个月", "Previous month")).accessibilityIdentifier("previous-month")
            Button { shift(1, calendar) } label: { Image(systemName: "chevron.right").frame(width: 36, height: 44) }
                .accessibilityLabel(calendar.text("下个月", "Next month")).accessibilityIdentifier("next-month")
            Button(calendar.text("今天", "Today")) { selected = Date(); month = selected }.font(.subheadline.weight(.medium))
                .frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("today")
            Button { settingsPage = .root } label: { Image(systemName: "gearshape").frame(width: 36, height: 44) }
                .accessibilityLabel(calendar.text("设置", "Settings")).accessibilityIdentifier("settings")
        }.buttonStyle(.plain).foregroundStyle(palette.text)
    }
}

private func infoRow(_ title: String, value: String, icon: String, palette: MobilePalette) -> some View {
    HStack(spacing: 10) {
        Image(systemName: icon).frame(width: 22).foregroundStyle(palette.accent)
        Text(title).font(.subheadline)
        Spacer(minLength: 8)
        Text(value).font(.subheadline).foregroundStyle(palette.secondary).multilineTextAlignment(.trailing)
    }.padding(16).frame(maxWidth: .infinity, minHeight: 54)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 16))
}

struct DateDetail: View {
    let calendar: MobileCalendar
    let date: Date
    let palette: MobilePalette
    @AppStorage("calendar.showZodiac") private var showZodiac = true
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text(calendar.format(date, calendar.language.dayPattern)).font(.largeTitle.weight(.semibold)).accessibilityIdentifier("detail-date")
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title2).foregroundStyle(palette.secondary) }
                        .accessibilityLabel(calendar.text("关闭", "Close")).accessibilityIdentifier("close-detail")
                }
                Text(calendar.format(date, "EEEE") + " · " + calendar.lunar(date, full: true)).foregroundStyle(palette.secondary)
                if showZodiac {
                    infoRow(calendar.text("星座", "Zodiac sign"), value: calendar.zodiac(date, includeRange: true), icon: "star", palette: palette)
                }
                infoRow(calendar.text("节气", "Solar term"), value: calendar.termSummary(date), icon: "sun.max", palette: palette)
                infoRow(calendar.text("班休", "Days off & workdays"), value: calendar.workdaySummary(date), icon: "calendar", palette: palette)
                if let festival = calendar.data.festival(date) {
                    infoRow(calendar.text("节日", "Festival"), value: calendar.language.dateName(festival), icon: "sparkle", palette: palette)
                }
                Text(calendar.text("中国大陆 · 北京时间", "Mainland China · UTC+8")).font(.footnote).foregroundStyle(palette.secondary)
            }.padding(24).padding(.top, 16)
        }
        .background(palette.background.ignoresSafeArea()).foregroundStyle(palette.text)
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }
}

enum PhoneSettingsPage: String, Identifiable {
    case root, date, life, weather
    var id: String { rawValue }
    var card: PhoneCardKind? {
        switch self { case .root: return nil; case .date: return .date; case .life: return .life; case .weather: return .weather }
    }
}

struct PhoneSettings: View {
    @Binding var language: CalendarLanguage
    @Binding var theme: CalendarTheme
    @Binding var showLunar: Bool
    @Binding var showTerms: Bool
    @Binding var showHolidays: Bool
    @Binding var showZodiac: Bool
    var initialCard: PhoneCardKind? = nil
    @State private var path: [PhoneCardKind] = []
    @State private var initialized = false
    @Environment(\.dismiss) private var dismiss
    @State private var about = false
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section(text("通用", "General")) {
                    Picker(text("语言", "Language"), selection: $language) {
                        ForEach(CalendarLanguage.allCases) { item in Text(item.name).tag(item) }
                    }.accessibilityIdentifier("language-picker")
                    Picker(text("主题", "Theme"), selection: $theme) {
                        ForEach(CalendarTheme.allCases) { item in Text(item.localizedName(language)).tag(item) }
                    }.accessibilityIdentifier("appearance-picker")
                }
                Section(text("月历", "Month calendar")) {
                    Toggle(text("显示农历", "Show lunar dates"), isOn: $showLunar)
                }
                Section(text("信息卡", "Information cards")) {
                    NavigationLink(value: PhoneCardKind.date) {
                        Label(text("日期信息", "Date info"), systemImage: "calendar")
                    }.accessibilityIdentifier("settings-date-card")
                    NavigationLink(value: PhoneCardKind.weather) {
                        Label(text("天气", "Weather"), systemImage: "cloud.sun")
                    }.accessibilityIdentifier("settings-weather-card")
                    NavigationLink(value: PhoneCardKind.life) {
                        Label(text("人生计时器", "Life timer"), systemImage: "hourglass")
                    }.accessibilityIdentifier("settings-life-card")
                }
                PhoneIconSettings(language: language)
                Section(text("小组件", "Widgets")) {
                    Label(text("长按主屏幕添加「日历」小组件。", "Touch and hold the Home Screen to add Calendar widgets."), systemImage: "square.grid.2x2")
                    Text(text("添加组件时可选择「日历 · 中文」或「Calendar · English」，各提供小、中、大号与锁屏组件；长按组件选择主题与显示内容。免费签名下设置需分别配置。", "Choose Calendar · English or 日历 · 中文 when adding a widget. Both offer Home and Lock Screen sizes Edit each widget to choose its theme and content. Settings are configured separately with free signing."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section(text("日期数据来源", "Date data sources")) {
                    Text(text("农历使用系统 Chinese Calendar，按北京时间转换。", "Lunar dates use the system Chinese Calendar in UTC+8."))
                    Link(text("2026 节气：香港天文台", "2026 solar terms: Hong Kong Observatory"), destination: URL(string: "https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt")!)
                    Link(text("2026 中国大陆班休：国务院通知", "2026 mainland holidays: State Council notice"), destination: URL(string: "https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html")!)
                    Text(text("传统节日不等于法定放假。未收录年份的节气与班休不会推算；英文农历为月/日，L表示闰月。", "Festivals are separate from official days off. Missing annual tables are not inferred. English lunar dates use month/day; L marks a leap month."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Button(text("关于日历", "About Calendar")) { about = true }
                        .accessibilityIdentifier("settings-about-product")
                }
            }
            .navigationTitle(text("设置", "Settings"))
            .toolbar { doneButton }
            .navigationDestination(for: PhoneCardKind.self) { card in
                Form {
                    switch card {
                    case .date:
                        Section {
                            Toggle(text("节气", "Solar terms"), isOn: $showTerms).accessibilityIdentifier("show-terms-toggle")
                            Toggle(text("班休", "Days off & workdays"), isOn: $showHolidays).accessibilityIdentifier("show-holidays-toggle")
                            Toggle(text("星座", "Zodiac"), isOn: $showZodiac).accessibilityIdentifier("show-zodiac-toggle")
                        } header: { Text(text("显示内容", "Visible information")) } footer: {
                            Text(text("日期信息卡始终保留，可分别选择要显示的内容。小组件使用同样的显示选项，需长按小组件单独配置。", "The date info card stays available. Choose which information to show inside the app; configure the same options separately by editing each widget."))
                        }
                    case .weather:
                        WeatherSettings(language: language)
                    case .life:
                        LifeTimerSettings(language: language)
                    }
                }
                .navigationTitle(card.title(language)).navigationBarTitleDisplayMode(.inline)
                .toolbar { doneButton }
            }
            .onAppear {
                guard !initialized else { return }
                initialized = true
                if let initialCard { path = [initialCard] }
            }
        }.environment(\.locale, language.locale)
            .sheet(isPresented: $about) { PhoneAbout(language: language) }
    }
    private var doneButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button(text("完成", "Done")) { dismiss() }.accessibilityIdentifier("done-settings")
        }
    }
}


enum PhoneProductInfo {
    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—" }
}

struct PhoneAbout: View {
    let language: CalendarLanguage
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Moon Calendar").font(.title2.weight(.semibold))
                    Text(language.text("简洁的日历与个人时间卡片。", "A simple calendar with personal time cards."))
                        .foregroundStyle(.secondary)
                    LabeledContent(language.text("版本", "Version"), value: PhoneProductInfo.version)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(language.text("版本", "Version"))
                        .accessibilityValue(PhoneProductInfo.version)
                        .accessibilityIdentifier("product-version")
                }
                Section(language.text("日期与时区", "Dates & time zone")) {
                    Text(language.text("中国大陆 · 北京时间", "Mainland China · UTC+8"))
                    Text(language.text("日期数据来源可在设置中查看。", "Calendar data sources are listed in Settings."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(language.text("关于日历", "About Calendar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button(language.text("完成", "Done")) { dismiss() }.accessibilityIdentifier("close-about")
            } }
        }.presentationDetents([.medium, .large])
    }
}
