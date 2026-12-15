import SwiftUI

/// Add real content types here as they become available; tabs only expose enabled cards.
enum PhoneCardKind: String, Identifiable, Hashable {
    case date, life, weather
    var id: String { rawValue }
    func title(_ language: CalendarLanguage) -> String {
        switch self {
        case .date: return language.text("日期信息", "Date info")
        case .life: return language.text("人生计时器", "Life timer")
        case .weather: return language.text("天气", "Weather")
        }
    }
}

/// Shared card chrome keeps every page aligned in the same quiet, tinted surface.
struct PhoneCardSurface: ViewModifier {
    let palette: MobilePalette
    func body(content: Content) -> some View {
        content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.accent.opacity(palette.dark ? 0.055 : 0.025), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(palette.accent.opacity(0.10), lineWidth: 0.5))
    }
}

struct PhoneCardHeader: View {
    let title: String
    let icon: String
    let palette: MobilePalette
    var action: (() -> Void)? = nil
    var actionLabel = ""
    var actionID = ""
    var body: some View {
        HStack {
            Text(title).font(.subheadline.weight(.medium))
            Spacer(minLength: 8)
            if let action {
                Button(action: action) { Image(systemName: icon).font(.caption).frame(width: 28, height: 28) }
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.secondary)
                    .accessibilityLabel(actionLabel).accessibilityIdentifier(actionID)
            } else {
                Image(systemName: icon).font(.caption).foregroundStyle(palette.secondary).frame(width: 28, height: 28)
            }
        }.frame(minHeight: 28)
    }
}

struct PhoneCardDeck: View {
    let calendar: MobileCalendar
    let selectedDate: Date
    let today: Date
    let palette: MobilePalette
    let showTerms: Bool
    let showHolidays: Bool
    let showZodiac: Bool
    let openDetails: () -> Void
    let configure: () -> Void
    let configureDate: () -> Void
    var configureWeather: () -> Void = {}
    @AppStorage("weather.show") private var showWeather = true
    @AppStorage("phone.activeCard") private var selection = PhoneCardKind.date.rawValue
    @AppStorage("life.show") private var showLife = false
    @AppStorage("life.birthDate") private var birthKey = ""
    @AppStorage("life.referenceAge") private var referenceAge = 80

    private var cards: [PhoneCardKind] {
        var result: [PhoneCardKind] = [.date]
        if showLife, LifeTimer(birthKey: birthKey, referenceAge: referenceAge, now: today) != nil { result.append(.life) }
        if showWeather { result.append(.weather) }
        return result
    }
    private var active: PhoneCardKind? {
        cards.first { $0.rawValue == selection } ?? cards.first
    }

    var body: some View {
        if let active {
            VStack(spacing: 4) {
                VStack(spacing: 0) {
                    switch active {
                    case .date:
                        dateCard
                    case .weather:
                        WeatherCard(language: calendar.language, palette: palette, configure: configureWeather)
                    case .life:
                        LifeTimerCard(language: calendar.language, today: today, palette: palette, configure: configure)
                    }
                }
                .contentShape(Rectangle())
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("card-content")
                .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    // Card paging must not intercept the parent vertical scroll or month grid.
                    guard abs(dx) >= 44, abs(dx) > abs(dy) * 1.5,
                          let index = cards.firstIndex(of: active) else { return }
                    let next = index + (dx < 0 ? 1 : -1)
                    guard cards.indices.contains(next) else { return }
                    select(cards[next])
                })
                if cards.count > 1 {
                    HStack(spacing: 0) {
                        ForEach(cards) { card in
                            Button { select(card) } label: {
                                Circle()
                                    .fill(card == active ? palette.accent.opacity(0.65) : palette.secondary.opacity(0.22))
                                    .frame(width: 4, height: 4)
                                    .frame(width: 24, height: 32).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("card-tab-" + card.rawValue)
                            .accessibilityLabel(card.title(calendar.language))
                            .accessibilityValue(card == active ? calendar.text("已选择", "Selected") : calendar.text("未选择", "Not selected"))
                            .accessibilityAddTraits(card == active ? .isSelected : [])
                        }
                    }
                }
            }
            .onChange(of: cards, initial: true) { _, available in
                if !available.contains(where: { $0.rawValue == selection }), let first = available.first {
                    selection = first.rawValue
                }
            }
        }
    }

    private func select(_ card: PhoneCardKind) {
        withAnimation(.easeInOut(duration: 0.18)) { selection = card.rawValue }
    }

    private var hasDateInfo: Bool { showTerms || showHolidays || showZodiac }

    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            PhoneCardHeader(title: PhoneCardKind.date.title(calendar.language), icon: hasDateInfo ? "chevron.right" : "slider.horizontal.3", palette: palette)
            VStack(spacing: 12) {
                if !hasDateInfo {
                    Text(calendar.text("选择想看的日期信息", "Choose the date information to display"))
                        .foregroundStyle(palette.secondary).font(.subheadline)
                    Text(calendar.text("节气 · 班休 · 星座", "Solar terms · Workdays · Zodiac"))
                        .foregroundStyle(palette.secondary).font(.caption)
                }
                if showTerms {
                    row(icon: "sun.max", title: calendar.data.solarTerm(selectedDate) == nil
                        ? calendar.text("下一节气", "Next solar term") : calendar.text("当日节气", "Today’s solar term"),
                        value: calendar.termSummary(selectedDate))
                }
                if showHolidays {
                    row(icon: "calendar.badge.clock", title: calendar.text("班休", "Work & holidays"), value: calendar.workdaySummary(selectedDate))
                }
                if showZodiac {
                    row(icon: "star", title: calendar.text("星座", "Zodiac"), value: calendar.zodiac(selectedDate))
                }
            }.frame(minHeight: 112)
        }
        .modifier(PhoneCardSurface(palette: palette))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture { hasDateInfo ? openDetails() : configureDate() }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default) { hasDateInfo ? openDetails() : configureDate() }
        .accessibilityIdentifier("open-details")
        .accessibilityLabel(hasDateInfo
            ? calendar.format(selectedDate, calendar.language.fullPattern) + calendar.text("，查看日期详情", ", View date details")
            : calendar.text("日期信息设置", "Date info settings"))
    }

    private func row(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.subheadline).foregroundStyle(palette.accent).frame(width: 20)
            Text(title).foregroundStyle(palette.secondary)
            Spacer(minLength: 8)
            Text(value).multilineTextAlignment(.trailing)
        }.font(.subheadline)
    }
}
