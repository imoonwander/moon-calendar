import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct LifeTimerCard: View {
    let language: CalendarLanguage
    let today: Date
    let palette: MobilePalette
    let configure: () -> Void
    @AppStorage("life.birthDate") private var birthKey = ""
    @AppStorage("life.referenceAge") private var referenceAge = 80
    @AppStorage("life.show") private var show = false
    @AppStorage("life.countdown") private var countdown = false
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        if show, let timer = LifeTimer(birthKey: birthKey, referenceAge: referenceAge, now: today) {
            VStack(alignment: .leading, spacing: 16) {
                PhoneCardHeader(title: text("人生计时器", "Life timer"), icon: "slider.horizontal.3", palette: palette,
                                action: configure, actionLabel: text("设置人生计时器", "Life timer settings"), actionID: "life-settings")
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 20) {
                        metric(prefix: text("已活 ", "Lived "), value: timer.daysLived,
                               suffix: text(" 天", " days"), id: "life-lived")
                        if countdown {
                            metric(prefix: text("距\(referenceAge)岁还剩 ", "Until \(referenceAge): "), value: timer.daysRemaining,
                                   suffix: text(" 天", " days"), id: "life-remaining")
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    VStack(spacing: 5) {
                        LifeHourglass(progress: countdown ? timer.elapsedFraction : nil, palette: palette)
                            .frame(width: 56, height: 84).accessibilityHidden(true)
                        if countdown {
                            Text(text("已走过 ", "Elapsed ") + timer.elapsedFraction.formatted(.percent.precision(.fractionLength(1)).locale(language.locale)))
                                .font(.system(size: 10, weight: .medium)).monospacedDigit()
                                .foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.8)
                                .accessibilityIdentifier("life-progress")
                        }
                    }.frame(width: 82)
                }.frame(minHeight: 112)
            }
            .modifier(PhoneCardSurface(palette: palette))
        }
    }
    private func metric(prefix: String, value: Int, suffix: String, id: String) -> some View {
        (Text(prefix).font(.system(size: 12)).foregroundColor(palette.secondary)
         + Text(value.formatted(.number.locale(language.locale))).font(.system(size: 24, weight: .medium)).foregroundColor(palette.text)
         + Text(suffix).font(.system(size: 12)).foregroundColor(palette.secondary))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
            .accessibilityIdentifier(id)
    }
}

/// Fine continuous curves, with pale remaining sand above and deeper elapsed sand below.
struct LifeHourglass: View {
    let progress: Double?
    let palette: MobilePalette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    private func isVisible(_ proxy: GeometryProxy) -> Bool {
        #if canImport(UIKit)
        return proxy.frame(in: .global).intersects(UIScreen.main.bounds)
        #else
        return !proxy.frame(in: .global).isEmpty
        #endif
    }
    private var flowing: Bool {
        visible && scenePhase == .active && !reduceMotion && (progress ?? 0) > 0 && (progress ?? 1) < 1
    }
    var body: some View {
        // Solve sand areas outside the per-frame closure; only the tiny stream moves each frame.
        let sand = progress.map { LifeHourglassGeometry(elapsed: $0) }
        Group {
            if flowing {
                TimelineView(.animation(minimumInterval: 1.0 / 24)) { timeline in
                    LifeHourglassDrawing(progress: progress, palette: palette, sand: sand,
                                         time: timeline.date.timeIntervalSinceReferenceDate)
                }
            } else {
                LifeHourglassDrawing(progress: progress, palette: palette, sand: sand, time: nil)
            }
        }
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: HourglassVisibility.self,
                                       value: isVisible(proxy))
            }
        }
        .onPreferenceChange(HourglassVisibility.self) { visible = $0 }
        .onDisappear { visible = false }
    }
}

private struct HourglassVisibility: PreferenceKey {
    static var defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

struct LifeTimerSettings: View {
    let language: CalendarLanguage
    @AppStorage("life.birthDate") private var birthKey = ""
    @AppStorage("life.referenceAge") private var referenceAge = 80
    @AppStorage("life.show") private var show = false
    @AppStorage("life.countdown") private var countdown = false
    @State private var draft = Date()
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        Group {
            Section {
                Toggle(text("显示人生计时器", "Show life timer"), isOn: $show)
                    .accessibilityIdentifier("show-life-toggle")
            } footer: {
                Text(text("关闭后隐藏整张卡片，保留已保存的出生日期和倒计时设置。", "Hides the card while keeping the saved birth date and countdown preferences."))
            }
            Section(text("出生日期", "Birth date")) {
                DatePicker(text("出生日期", "Birth date"), selection: $draft,
                           in: LifeTimer.date(from: "1901-01-01")!...Date(), displayedComponents: .date)
                    .accessibilityIdentifier("life-birthday-picker")
                Button(text("保存出生日期并启用", "Save birth date & enable")) {
                    birthKey = LifeTimer.key(draft); show = true
                }.accessibilityIdentifier("save-life-birthday")
                if !birthKey.isEmpty {
                    Text(text("已保存：", "Saved: ") + birthKey).font(.footnote).foregroundStyle(.secondary)
                    Button(text("清除出生日期", "Clear birth date"), role: .destructive) { birthKey = "" }
                        .accessibilityIdentifier("clear-life-birthday")
                }
            }
            Section {
                Toggle(text("显示人生倒计时", "Show life countdown"), isOn: $countdown)
                    .accessibilityIdentifier("show-life-countdown-toggle")
                    .disabled(!show)
                if countdown {
                    Stepper(text("参考年龄：\(referenceAge)岁", "Reference age: \(referenceAge)"), value: $referenceAge, in: 1...120)
                        .accessibilityIdentifier("life-reference-age").disabled(!show)
                }
            } header: { Text(text("倒计时", "Countdown")) } footer: {
                Text(text("先启用人生计时器，再选择是否显示剩余天数与比例。关闭子开关不影响已活天数。", "Enable the life timer to choose whether to show remaining days and progress. Turning off countdown keeps days lived visible."))
            }
            Section {
                Text(text("出生日期只保存在本机。按北京时间的公历日期计算，出生当天为0天；2月29日出生时，非闰年参考日取2月28日。", "Birth date stays on this device. Counts use UTC+8 calendar dates, starting at zero on the birth date. February 29 references use February 28 in non-leap years."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .environment(\.calendar, LifeTimer.calendar)
        .environment(\.timeZone, CalendarData.zone)
        .onAppear { draft = LifeTimer.date(from: birthKey) ?? Date() }
    }
}
