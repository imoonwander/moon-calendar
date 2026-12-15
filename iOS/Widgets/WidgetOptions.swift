import AppIntents

// System-owned widget configuration works with personal/free development signing.
enum WidgetTheme: String, AppEnum {
    case fresh, mint, blue, paper, graphite, lavender, forest, midnight
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Theme")
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .fresh: "Fresh Mint", .mint: "Dark Mint", .blue: "Light Blue", .paper: "Warm Paper",
        .graphite: "Graphite", .lavender: "Lavender", .forest: "Forest", .midnight: "Midnight Blue"
    ]
}

enum WidgetCardChoice: String, AppEnum {
    case date, life
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Information card")
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [.date: "Date info", .life: "Life timer"]
}

// Preserve the original intent identifier used by existing installed widgets.
struct CalendarWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Calendar options"
    static var description = IntentDescription("Choose the same themes and information options as the app. Configure each widget separately.")
    @Parameter(title: "Theme", default: .fresh) var theme: WidgetTheme
    @Parameter(title: "Information card", default: .date) var card: WidgetCardChoice
    @Parameter(title: "Lunar dates", default: true) var lunar: Bool
    @Parameter(title: "Solar terms", default: true) var terms: Bool
    @Parameter(title: "Days off & workdays", default: true) var holidays: Bool
    @Parameter(title: "Zodiac", default: true) var zodiac: Bool
    @Parameter(title: "Birth date (YYYY-MM-DD)") var birthKey: String?
    @Parameter(title: "Reference age", default: 80) var referenceAge: Int
    @Parameter(title: "Show countdown", default: false) var countdown: Bool

    static var parameterSummary: some ParameterSummary {
        When(\.$card, .equalTo, WidgetCardChoice.life) {
            Summary {
                \.$theme
                \.$card
                \.$birthKey
                \.$countdown
                \.$referenceAge
            }
        } otherwise: {
            Summary {
                \.$theme
                \.$card
                \.$lunar
                \.$terms
                \.$holidays
                \.$zodiac
            }
        }
    }

    var display: CalendarDisplayOptions {
        CalendarDisplayOptions(theme: CalendarTheme(rawValue: theme.rawValue) ?? .fresh,
            showLunar: lunar, showTerms: terms, showHolidays: holidays, showZodiac: zodiac)
    }
}
