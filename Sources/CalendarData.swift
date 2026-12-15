import Foundation

struct ReferenceDay: Decodable {
    let lunar: String
    let solarTerm: String?
}
struct Almanac: Decodable {
    let year: Int
    let days: [String: ReferenceDay]
}
struct HolidayTable: Decodable {
    struct Break: Decodable { let name: String; let start: String; let end: String }
    let year: Int
    let breaks: [Break]
    let workdays: [String]
}

/// All displayed civil dates use China standard time, independently of device timezone.
struct CalendarData {
    static let zone = TimeZone(identifier: "Asia/Shanghai")!
    var gregorian: Calendar
    var chinese: Calendar
    let almanac: Almanac
    let holidays: HolidayTable

    init(resources: URL) throws {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = Self.zone
        gregorian.firstWeekday = 2
        self.gregorian = gregorian
        var chinese = Calendar(identifier: .chinese)
        chinese.timeZone = Self.zone
        self.chinese = chinese
        let decoder = JSONDecoder()
        almanac = try decoder.decode(Almanac.self, from: Data(contentsOf: resources.appendingPathComponent("hko-2026.json")))
        holidays = try decoder.decode(HolidayTable.self, from: Data(contentsOf: resources.appendingPathComponent("holidays-cn-2026.json")))
    }

    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
    func key(_ date: Date) -> String {
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    func parse(_ key: String) -> Date {
        let c = key.split(separator: "-").map { Int($0)! }
        return date(c[0], c[1], c[2])
    }
    func lunar(_ date: Date, full: Bool = false) -> String {
        let c = chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        let months = ["正月","二月","三月","四月","五月","六月","七月","八月","九月","十月","十一月","十二月"]
        let days = ["初一","初二","初三","初四","初五","初六","初七","初八","初九","初十","十一","十二","十三","十四","十五","十六","十七","十八","十九","二十","廿一","廿二","廿三","廿四","廿五","廿六","廿七","廿八","廿九","三十"]
        let month = (c.isLeapMonth == true ? "闰" : "") + months[c.month! - 1]
        return full ? "农历" + month + days[c.day! - 1] : (c.day == 1 ? month : days[c.day! - 1])
    }
    /// Conventional fixed tropical-zodiac date ranges, using the same UTC+8 civil date as the calendar.
    /// This is a date label, not a birth-time ephemeris calculation.
    func zodiac(_ date: Date) -> (chinese: String, english: String, range: String) {
        let parts = gregorian.dateComponents([.month, .day], from: date)
        let key = parts.month! * 100 + parts.day!
        switch key {
        case 120...218: return ("水瓶座", "Aquarius", "01/20–02/18")
        case 219...320: return ("双鱼座", "Pisces", "02/19–03/20")
        case 321...419: return ("白羊座", "Aries", "03/21–04/19")
        case 420...520: return ("金牛座", "Taurus", "04/20–05/20")
        case 521...620: return ("双子座", "Gemini", "05/21–06/20")
        case 621...722: return ("巨蟹座", "Cancer", "06/21–07/22")
        case 723...822: return ("狮子座", "Leo", "07/23–08/22")
        case 823...922: return ("处女座", "Virgo", "08/23–09/22")
        case 923...1022: return ("天秤座", "Libra", "09/23–10/22")
        case 1023...1121: return ("天蝎座", "Scorpio", "10/23–11/21")
        case 1122...1221: return ("射手座", "Sagittarius", "11/22–12/21")
        default: return ("摩羯座", "Capricorn", "12/22–01/19")
        }
    }
    func solarTerm(_ date: Date) -> String? { almanac.days[key(date)]?.solarTerm }
    func holidayStatus(_ date: Date) -> (tag: String, name: String)? {
        let k = key(date)
        if holidays.workdays.contains(k) { return ("班", "调休补班") }
        if let holiday = holidays.breaks.first(where: { $0.start <= k && k <= $0.end }) {
            return ("休", holiday.name + "假期")
        }
        return nil
    }
    func festival(_ date: Date) -> String? {
        let g = gregorian.dateComponents([.month, .day], from: date)
        if g.month == 1 && g.day == 1 { return "元旦" }
        if g.month == 5 && g.day == 1 { return "劳动节" }
        if g.month == 10 && g.day == 1 { return "国庆节" }
        let c = chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        guard c.isLeapMonth != true else { return nil }
        switch (c.month!, c.day!) {
        case (1, 1): return "春节"
        case (1, 15): return "元宵节"
        case (5, 5): return "端午节"
        case (7, 7): return "七夕"
        case (8, 15): return "中秋节"
        case (9, 9): return "重阳节"
        default: return nil
        }
    }
    func nextTerm(after date: Date) -> (name: String, date: Date)? {
        guard gregorian.component(.year, from: date) == almanac.year else { return nil }
        let k = key(date)
        guard let next = almanac.days.keys.sorted().first(where: { $0 > k && almanac.days[$0]?.solarTerm != nil }),
              let name = almanac.days[next]?.solarTerm else { return nil }
        return (name, parse(next))
    }
    func monthCells(_ date: Date) -> [Date?] {
        let c = gregorian.dateComponents([.year, .month], from: date)
        let first = self.date(c.year!, c.month!, 1)
        let offset = (gregorian.component(.weekday, from: first) + 5) % 7
        let count = gregorian.range(of: .day, in: .month, for: first)!.count
        let slots = ((offset + count + 6) / 7) * 7
        return (0..<slots).map { index in
            let day = index - offset + 1
            return (1...count).contains(day) ? self.date(c.year!, c.month!, day) : nil
        }
    }
}
