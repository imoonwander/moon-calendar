import Foundation

/// One display contract for macOS, iOS and widget configuration. No cross-device transport.
struct CalendarDisplayOptions: Codable, Equatable {
    var theme: CalendarTheme = .fresh
    var showLunar = true
    var showTerms = true
    var showHolidays = true
    var showZodiac = true
}

enum CalendarPreferences {
    static func migrate(_ store: UserDefaults = .standard) {
        for (old, new) in [("phone.lunar", "calendar.showLunar"), ("phone.terms", "calendar.showTerms"),
                           ("phone.holidays", "calendar.showHolidays"), ("phone.zodiac", "calendar.showZodiac")] {
            if store.object(forKey: new) == nil, let value = store.object(forKey: old) { store.set(value, forKey: new) }
        }
        if store.object(forKey: "calendar.theme") == nil {
            store.set(store.string(forKey: "phone.appearance") == "dark" ? "mint" : "fresh", forKey: "calendar.theme")
        }
    }
}
