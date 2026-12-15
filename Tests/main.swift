import Foundation
import ServiceManagement

let data = try CalendarData(resources: URL(fileURLWithPath: CommandLine.arguments[1]))
var checks = 0
func check(_ condition: Bool, _ message: String) {
    checks += 1
    if !condition { fatalError(message) }
}
for (key, reference) in data.almanac.days {
    check(data.lunar(data.parse(key)) == reference.lunar, "HKO lunar mismatch: \(key)")
}
check(data.lunar(data.date(2026, 10, 19), full: true) == "农历九月初十", "Selected date")
check(data.solarTerm(data.date(2026, 10, 23)) == "霜降", "Frost descent")
check(data.almanac.days.values.filter { $0.solarTerm != nil }.count == 24, "24 solar terms")
check(data.holidayStatus(data.date(2026, 9, 20))?.tag == "班", "September makeup day")
check(data.holidayStatus(data.date(2026, 10, 10))?.tag == "班", "October makeup day")
check(data.holidayStatus(data.date(2026, 10, 7))?.tag == "休", "National holiday end")
check(data.holidayStatus(data.date(2026, 10, 8)) == nil, "No holiday beyond break")
check(data.holidayStatus(data.date(2027, 10, 1)) == nil, "Unknown year must not inherit holidays")
check(data.solarTerm(data.date(2027, 10, 23)) == nil, "Unknown year must not inherit solar terms")
check(data.nextTerm(after: data.date(2025, 10, 19)) == nil, "Unknown year must not jump to a different annual table")
check(data.nextTerm(after: data.date(2026, 12, 31)) == nil, "Do not invent next year's solar terms")
check(data.festival(data.date(2026, 10, 18)) == "重阳节", "Traditional festival is not a day-off")
check(data.holidayStatus(data.date(2026, 10, 18)) == nil, "Festival is not a statutory holiday")
for year in [2026, 2028] {
    for month in 1...12 {
        let dates = data.monthCells(data.date(year, month, 1)).compactMap { $0 }
        let expected = data.gregorian.range(of: .day, in: .month, for: data.date(year, month, 1))!.count
        check(Set(dates).count == expected, "Complete unique month \(year)-\(month)")
    }
}
check(data.monthCells(data.date(2026, 8, 1)).count == 42, "Six week month")
check(data.monthCells(data.date(2028, 2, 1)).compactMap { $0 }.count == 29, "Leap year")
let instant = ISO8601DateFormatter().date(from: "2026-10-18T16:05:00Z")!
check(data.key(instant) == "2026-10-19", "China midnight boundary")
@MainActor
final class FakeLoginService: LoginItemService {
    var status: SMAppService.Status = .notRegistered
    var rejectChange = false
    var requiresApproval = false
    var calls = 0
    func register() throws {
        calls += 1
        if rejectChange { throw NSError(domain: "LoginItemTest", code: 1) }
        status = requiresApproval ? .requiresApproval : .enabled
    }
    func unregister() throws {
        calls += 1
        if rejectChange { throw NSError(domain: "LoginItemTest", code: 2) }
        status = .notRegistered
    }
}
MainActor.assumeIsolated {
    let service = FakeLoginService()
    let settings = LoginItemSettings(service: service)
    check(!settings.isRequested && service.calls == 0, "Reading settings must not change login items")
    settings.setEnabled(true)
    check(settings.status == .enabled, "Enable login item")
    service.rejectChange = true
    settings.setEnabled(false)
    check(settings.isRequested && settings.errorMessage != nil, "Failed removal must not show disabled")
    service.rejectChange = false
    settings.setEnabled(false)
    check(!settings.isRequested && settings.errorMessage == nil, "Disable login item")
    service.requiresApproval = true
    settings.setEnabled(true)
    check(settings.needsApproval && settings.title.contains("待系统允许"), "Pending approval must be explicit")
    settings.setEnabled(false)
    check(!settings.isRequested, "Cancel pending registration")
    service.rejectChange = true
    settings.setEnabled(true)
    check(!settings.isRequested && settings.errorMessage != nil, "Failed registration must not show enabled")
    service.status = .enabled
    settings.refresh()
    check(settings.isRequested, "Reflect an external system setting change")
}
// Localization must cover every bundled term/holiday, without altering calendar data.
let english = CalendarLanguage.english
for day in data.almanac.days.values {
    if let term = day.solarTerm {
        check(CalendarLanguage.dateNames[term] != nil, "Missing English solar term: \(term)")
        check(english.dateName(term) != term, "Untranslated term: \(term)")
    }
}
for holiday in data.holidays.breaks {
    check(CalendarLanguage.dateNames[holiday.name] != nil, "Missing English holiday: \(holiday.name)")
    check(english.dateName(holiday.name + "假期").hasSuffix(" break"), "English holiday break")
}
for month in 1...12 {
    for day in 1...28 {
        if let festival = data.festival(data.date(2026, month, day)) {
            check(CalendarLanguage.dateNames[festival] != nil, "Missing English festival: \(festival)")
        }
    }
}
check(english.lunar(data.date(2026, 10, 19), data: data, full: true) == "Lunar 9/10", "English lunar date")
check(english.lunar(data.date(2025, 7, 25), data: data) == "L6/1", "Leap month must remain explicit")
check(CalendarLanguage.chinese.lunar(data.date(2026, 10, 19), data: data, full: true) == "农历九月初十", "Chinese date preserved")
check(english.dateName("调休补班") == "Make-up workday", "Workday must not become a holiday")
check(english.dateName("霜降", short: true) == "Frost", "Compact cell name")
MainActor.assumeIsolated {
    let service = FakeLoginService()
    service.status = .requiresApproval
    check(LoginItemSettings(service: service).localizedTitle(.english).contains("approval needed"), "English pending approval")
}

// Every sign transition, leap day, year wrap and UTC+8 midnight.
let zodiacStarts: [(Int, Int, String)] = [(1,20,"Aquarius"),(2,19,"Pisces"),(3,21,"Aries"),(4,20,"Taurus"),(5,21,"Gemini"),(6,21,"Cancer"),(7,23,"Leo"),(8,23,"Virgo"),(9,23,"Libra"),(10,23,"Scorpio"),(11,22,"Sagittarius"),(12,22,"Capricorn")]
for (index, start) in zodiacStarts.enumerated() {
    let day = data.date(2026, start.0, start.1)
    check(data.zodiac(day).english == start.2, "Zodiac starts: \(start.2)")
    let before = data.gregorian.date(byAdding: .day, value: -1, to: day)!
    check(data.zodiac(before).english == zodiacStarts[(index + 11) % 12].2, "Zodiac previous boundary: \(start.2)")
}
check(data.zodiac(data.date(2028, 2, 29)).english == "Pisces", "Zodiac leap day")
check(data.zodiac(data.date(2026, 1, 1)).english == "Capricorn", "Zodiac year wrap")
let zodiacBoundary = ISO8601DateFormatter().date(from: "2026-10-22T16:00:00Z")!
check(data.zodiac(zodiacBoundary).english == "Scorpio", "Zodiac UTC+8 midnight")
check(CalendarLanguage.chinese.zodiac(data.date(2026, 10, 20), data: data) == "天秤座", "Chinese zodiac name")
check(CalendarLanguage.english.zodiac(data.date(2026, 10, 20), data: data, includeRange: true) == "Libra · 09/23–10/22", "English zodiac range")

print("Passed \(checks) checks, including 365 HKO dates and login item state/error handling")
