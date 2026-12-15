#if canImport(AppKit)
import AppKit
#endif
import SwiftUI

enum CalendarTheme: String, CaseIterable, Identifiable, Codable {
    case fresh, mint, blue, paper, graphite, lavender, forest, midnight

    var id: String { rawValue }
    var name: String {
        switch self {
        case .fresh: return "清新青绿"
        case .mint: return "深色青绿"
        case .blue: return "浅色蓝"
        case .paper: return "暖白橙"
        case .graphite: return "石墨灰"
        case .lavender: return "雾紫"
        case .forest: return "森林绿"
        case .midnight: return "午夜蓝"
        }
    }
    func localizedName(_ language: CalendarLanguage) -> String {
        let english: [Self: String] = [.fresh: "Fresh Mint", .mint: "Dark Mint", .blue: "Light Blue", .paper: "Warm Paper", .graphite: "Graphite", .lavender: "Lavender", .forest: "Forest", .midnight: "Midnight Blue"]
        return language.text(name, english[self]!)
    }
    var isDark: Bool { self == .mint || self == .graphite || self == .midnight }
    var colorScheme: ColorScheme { isDark ? .dark : .light }
    #if canImport(AppKit)
    var appearance: NSAppearance { NSAppearance(named: isDark ? .darkAqua : .aqua)! }
    #endif
    var text: Color {
        switch self {
        case .fresh: return Color(red: 0.14, green: 0.22, blue: 0.17)
        case .lavender: return Color(red: 0.17, green: 0.13, blue: 0.24)
        case .forest: return Color(red: 0.12, green: 0.20, blue: 0.15)
        case .midnight: return Color(red: 0.89, green: 0.94, blue: 1)
        default: return isDark ? .white.opacity(0.94) : .black.opacity(0.86)
        }
    }
    var secondary: Color {
        switch self {
        case .fresh: return text.opacity(0.60)
        case .lavender: return Color(red: 0.44, green: 0.39, blue: 0.51)
        case .forest: return Color(red: 0.35, green: 0.43, blue: 0.37)
        case .midnight: return Color(red: 0.55, green: 0.65, blue: 0.80)
        default: return isDark ? .white.opacity(0.52) : .black.opacity(0.56)
        }
    }
    var control: Color {
        switch self {
        case .lavender, .forest, .midnight: return accent.opacity(isDark ? 0.12 : 0.07)
        default: return isDark ? .white.opacity(0.07) : .black.opacity(0.045)
        }
    }
    var badge: Color {
        switch self {
        case .lavender, .forest, .midnight: return control
        default: return isDark ? .black.opacity(0.2) : .black.opacity(0.045)
        }
    }
    var selectedText: Color { isDark ? .black.opacity(0.9) : .white }
    var eventText: Color {
        switch self {
        case .paper: return Color(red: 0.58, green: 0.29, blue: 0.18)
        case .forest: return Color(red: 0.12, green: 0.34, blue: 0.23)
        case .lavender: return Color(red: 0.39, green: 0.29, blue: 0.54)
        case .blue: return Color(red: 0.14, green: 0.34, blue: 0.62)
        default: return accent
        }
    }
    var workday: Color { isDark ? Color(red: 1, green: 0.69, blue: 0.32) : Color(red: 0.65, green: 0.30, blue: 0.08) }
    var accent: Color {
        switch self {
        case .fresh: return Color(red: 0.18, green: 0.39, blue: 0.29)
        case .mint: return Color(red: 0.43, green: 0.86, blue: 0.75)
        case .blue: return Color(red: 0.09, green: 0.40, blue: 0.85)
        case .paper: return Color(red: 0.68, green: 0.29, blue: 0.13)
        case .graphite: return Color(red: 0.79, green: 0.82, blue: 0.86)
        case .lavender: return Color(red: 0.43, green: 0.28, blue: 0.66)
        case .forest: return Color(red: 0.14, green: 0.39, blue: 0.26)
        case .midnight: return Color(red: 0.56, green: 0.73, blue: 0.98)
        }
    }
    var background: Color {
        switch self {
        case .fresh: return Color(red: 0.96, green: 0.97, blue: 0.94)
        case .mint: return Color(red: 0.07, green: 0.10, blue: 0.14)
        case .blue: return Color(red: 0.96, green: 0.98, blue: 1)
        case .paper: return Color(red: 1, green: 0.97, blue: 0.91)
        case .graphite: return Color(red: 0.13, green: 0.14, blue: 0.16)
        case .lavender: return Color(red: 0.96, green: 0.94, blue: 0.99)
        case .forest: return Color(red: 0.93, green: 0.97, blue: 0.93)
        case .midnight: return Color(red: 0.045, green: 0.085, blue: 0.17)
        }
    }
    var surface: Color {
        switch self {
        case .fresh: return background
        case .mint: return Color(red: 0.07, green: 0.10, blue: 0.14).opacity(0.47)
        case .blue: return Color(red: 0.96, green: 0.98, blue: 1).opacity(0.92)
        case .paper: return Color(red: 1, green: 0.97, blue: 0.91).opacity(0.95)
        case .graphite: return Color(red: 0.13, green: 0.14, blue: 0.16).opacity(0.92)
        case .lavender: return Color(red: 0.96, green: 0.94, blue: 0.99).opacity(0.96)
        case .forest: return Color(red: 0.93, green: 0.97, blue: 0.93).opacity(0.96)
        case .midnight: return Color(red: 0.045, green: 0.085, blue: 0.17).opacity(0.96)
        }
    }
}
