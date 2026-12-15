import Foundation

/// Civil-day counts, independent of the month/date being browsed in the calendar.
struct LifeTimer {
    let birthDate: Date
    let referenceDate: Date
    let daysLived: Int
    let daysRemaining: Int
    let reachedReference: Bool
    /// Progress uses the exact birth-to-reference civil-day interval, capped at 100%.
    var elapsedFraction: Double {
        let total = Self.calendar.dateComponents([.day], from: birthDate, to: referenceDate).day ?? 0
        guard total > 0 else { return 1 }
        return min(1, max(0, Double(daysLived) / Double(total)))
    }

    static var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = CalendarData.zone
        return value
    }
    static func date(from key: String) -> Date? {
        let parts = key.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), (1901...2099).contains(year),
              let month = Int(parts[1]), let day = Int(parts[2]),
              let date = calendar.date(from: DateComponents(year: year, month: month, day: day)),
              self.key(date) == key else { return nil }
        return date
    }
    static func key(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }
    init?(birthKey: String, referenceAge: Int, now: Date) {
        let calendar = Self.calendar
        let today = calendar.startOfDay(for: now)
        guard (1...120).contains(referenceAge), let birth = Self.date(from: birthKey), birth <= today else { return nil }
        let parts = calendar.dateComponents([.year, .month, .day], from: birth)
        let first = calendar.date(from: DateComponents(year: parts.year! + referenceAge, month: parts.month!, day: 1))!
        // Feb 29 anniversaries use Feb 28 in a non-leap reference year.
        let day = min(parts.day!, calendar.range(of: .day, in: .month, for: first)!.count)
        let reference = calendar.date(byAdding: .day, value: day - 1, to: first)!
        self.birthDate = birth
        self.referenceDate = reference
        self.daysLived = calendar.dateComponents([.day], from: birth, to: today).day!
        self.daysRemaining = max(0, calendar.dateComponents([.day], from: today, to: reference).day!)
        self.reachedReference = today >= reference
    }
}
