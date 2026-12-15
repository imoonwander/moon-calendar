import Foundation

enum CalendarLanguage: String, CaseIterable, Identifiable {
    case chinese = "zh-Hans", english = "en"
    var id: String { rawValue }
    var name: String { self == .english ? "English" : "简体中文" }
    var locale: Locale { Locale(identifier: self == .english ? "en_US" : "zh_CN") }
    static var initial: Self {
        Locale.preferredLanguages.first?.hasPrefix("zh") == true ? .chinese : .english
    }
    static var current: Self {
        if let index = CommandLine.arguments.firstIndex(of: "--language"), index + 1 < CommandLine.arguments.count,
           let language = Self(rawValue: CommandLine.arguments[index + 1]) { return language }
        return UserDefaults.standard.string(forKey: "calendar.language").flatMap(Self.init(rawValue:)) ?? initial
    }
    func text(_ chinese: String, _ english: String) -> String { self == .english ? english : chinese }
    func zodiac(_ date: Date, data: CalendarData, includeRange: Bool = false) -> String {
        let sign = data.zodiac(date)
        let name = text(sign.chinese, sign.english)
        return includeRange ? name + " · " + sign.range : name
    }
    var weekdays: [String] { self == .english ? ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] : ["一", "二", "三", "四", "五", "六", "日"] }
    var monthPattern: String { text("yyyy年M月", "MMMM yyyy") }
    var selectedPattern: String { text("M月d日 · EEE", "MMM d · EEE") }
    var dayPattern: String { text("M月d日", "MMM d") }
    var fullPattern: String { text("yyyy年M月d日", "EEEE, MMMM d, yyyy") }

    // Full names are used in details and accessibility. Short names fit the 42pt date cells.
    static let dateNames: [String: (full: String, short: String)] = [
        "小寒": ("Minor Cold", "Min. Cold"), "大寒": ("Major Cold", "Maj. Cold"),
        "立春": ("Start of Spring", "Spring"), "雨水": ("Rain Water", "Rain"),
        "惊蛰": ("Awakening of Insects", "Insects"), "春分": ("Spring Equinox", "Equinox"),
        "清明": ("Pure Brightness", "Qingming"), "谷雨": ("Grain Rain", "Grain Rain"),
        "立夏": ("Start of Summer", "Summer"), "小满": ("Grain Buds", "Grain Buds"),
        "芒种": ("Grain in Ear", "Grain Ear"), "夏至": ("Summer Solstice", "Solstice"),
        "小暑": ("Minor Heat", "Min. Heat"), "大暑": ("Major Heat", "Maj. Heat"),
        "立秋": ("Start of Autumn", "Autumn"), "处暑": ("End of Heat", "End Heat"),
        "白露": ("White Dew", "White Dew"), "秋分": ("Autumn Equinox", "Equinox"),
        "寒露": ("Cold Dew", "Cold Dew"), "霜降": ("Frost Descent", "Frost"),
        "立冬": ("Start of Winter", "Winter"), "小雪": ("Minor Snow", "Min. Snow"),
        "大雪": ("Major Snow", "Maj. Snow"), "冬至": ("Winter Solstice", "Solstice"),
        "元旦": ("New Year's Day", "New Year"), "春节": ("Spring Festival", "Lunar NY"),
        "清明节": ("Qingming Festival", "Qingming"), "劳动节": ("Labour Day", "Labour"),
        "国庆节": ("National Day", "National"), "元宵节": ("Lantern Festival", "Lantern"),
        "端午节": ("Dragon Boat Festival", "Dragon Bt"), "七夕": ("Qixi Festival", "Qixi"),
        "中秋节": ("Mid-Autumn Festival", "Mid-Aut."), "重阳节": ("Double Ninth Festival", "Double 9")
    ]
    func dateName(_ name: String, short: Bool = false) -> String {
        guard self == .english else { return name }
        if name == "调休补班" { return "Make-up workday" }
        if name.hasSuffix("假期") { return dateName(String(name.dropLast(2))) + " break" }
        guard let entry = Self.dateNames[name] else { return name }
        return short ? entry.short : entry.full
    }
    func lunar(_ date: Date, data: CalendarData, full: Bool = false) -> String {
        guard self == .english else { return data.lunar(date, full: full) }
        let c = data.chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        let leap = c.isLeapMonth == true ? "Leap " : ""
        return full ? "Lunar \(leap)\(c.month!)/\(c.day!)" : "\(c.isLeapMonth == true ? "L" : "")\(c.month!)/\(c.day!)"
    }
}
