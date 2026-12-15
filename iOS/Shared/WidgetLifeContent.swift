import SwiftUI

/// Explicit widget inputs: no access to the host app's private preferences container.
struct WidgetLifeContent: View {
    let calendar: MobileCalendar
    let date: Date
    let birthKey: String
    let referenceAge: Int
    let countdown: Bool
    let options: CalendarDisplayOptions
    let size: WidgetCardSize
    var body: some View {
        let palette = MobilePalette(theme: options.theme)
        if let timer = LifeTimer(birthKey: birthKey, referenceAge: referenceAge, now: date) {
            VStack(alignment: .leading, spacing: size == .small ? 5 : 10) {
                Text(calendar.text("人生计时器", "Life timer")).font(.caption.weight(.medium))
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: size == .small ? 5 : 10) {
                        Text(calendar.text("已活", "Lived")).font(.caption2).foregroundStyle(palette.secondary)
                        Text(timer.daysLived.formatted(.number.locale(calendar.language.locale)) + calendar.text(" 天", " days"))
                            .font(.system(size: size == .small ? 18 : 24, weight: .medium)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.65)
                        if countdown {
                            Text(calendar.text("距\(referenceAge)岁还剩", "Until \(referenceAge)"))
                                .font(.caption2).foregroundStyle(palette.secondary)
                            Text(timer.daysRemaining.formatted(.number.locale(calendar.language.locale)) + calendar.text(" 天", " days"))
                                .font(.system(size: size == .small ? 16 : 22, weight: .medium)).monospacedDigit()
                                .lineLimit(1).minimumScaleFactor(0.65)
                        }
                    }
                    if size != .small {
                        Spacer(minLength: 0)
                        VStack(spacing: 6) {
                            LifeHourglassDrawing(progress: countdown ? timer.elapsedFraction : nil, palette: palette,
                                sand: countdown ? LifeHourglassGeometry(elapsed: timer.elapsedFraction) : nil, time: nil)
                                .frame(width: 48, height: 70)
                            if countdown {
                                Text(timer.elapsedFraction.formatted(.percent.precision(.fractionLength(1)).locale(calendar.language.locale)))
                                    .font(.caption2).foregroundStyle(palette.secondary)
                            }
                        }
                    }
                }
                if size == .small, countdown {
                    Text(timer.elapsedFraction.formatted(.percent.precision(.fractionLength(1)).locale(calendar.language.locale)))
                        .font(.system(size: 9)).foregroundStyle(palette.secondary)
                }
            }.foregroundStyle(palette.text)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(calendar.text("人生计时器", "Life timer")).font(.headline)
                Text(calendar.text("长按小组件，设置有效出生日期与参考年龄。", "Edit the widget to set a valid birth date and reference age."))
                    .font(.caption).foregroundStyle(palette.secondary)
            }.foregroundStyle(palette.text)
        }
    }
}
