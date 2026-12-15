import XCTest
import SwiftUI
import UIKit
import Vision
@testable import CalendarPhone

final class MobileCalendarTests: XCTestCase {
    func testWeatherDecodingCacheBoundariesAndUnknownValues() throws {
        let json = #"{"current":{"time":1000,"temperature_2m":null,"weather_code":777,"is_day":0},"daily":{"temperature_2m_max":[null],"temperature_2m_min":[12]},"hourly":{"time":[900,1000,1100,1200,1300,1400,1500],"temperature_2m":[null,20],"weather_code":[0],"is_day":[1]},"utc_offset_seconds":28800}"#
        let report = try JSONDecoder().decode(WeatherReport.self, from: Data(json.utf8))
        XCTAssertEqual(WeatherReport.temperature(report.current.temperature_2m), "—")
        XCTAssertEqual(WeatherReport.temperature(-1.7), "-2°")
        XCTAssertEqual(report.nextHours(now: Date(timeIntervalSince1970: 1000)), [2, 3, 4, 5])
        XCTAssertEqual(WeatherCondition.label(777, language: .english), "Unknown conditions")
        XCTAssertEqual(WeatherCondition.symbol(0, day: 0), "moon.stars")
        XCTAssertEqual(WeatherCondition.symbol(95, day: 1), "cloud.bolt.rain")
        let city = WeatherCity(id: 1, name: "Test city", latitude: 31, longitude: 121)
        XCTAssertEqual(WeatherCity.decode(city.encoded), city)
        XCTAssertNil(WeatherCity.decode("invalid"))
        XCTAssertNil(WeatherCity.decode(WeatherCity(id: 2, name: "Invalid", latitude: 91, longitude: 0).encoded))
        let time = Date(timeIntervalSince1970: 2000)
        let cache = WeatherCache(cityKey: city.key, fetchedAt: time, report: report)
        XCTAssertTrue(cache.isFresh(city: city, now: time.addingTimeInterval(1799)))
        XCTAssertFalse(cache.isFresh(city: city, now: time.addingTimeInterval(1800)))
        XCTAssertFalse(cache.isFresh(city: city, now: time.addingTimeInterval(-1)))
        XCTAssertFalse(cache.isFresh(city: WeatherCity(id: 3, name: "Elsewhere", latitude: 32, longitude: 121), now: time))
        let roundTrip = try JSONDecoder().decode(WeatherCache.self, from: JSONEncoder().encode(cache))
        XCTAssertEqual(roundTrip.report, report)
        let parameters = URLComponents(url: CalendarWeatherAPI.searchURL("上海 & Tokyo", language: .chinese), resolvingAgainstBaseURL: false)!.queryItems!
        XCTAssertEqual(parameters.first { $0.name == "name" }?.value, "上海 & Tokyo")
        XCTAssertFalse(parameters.contains { $0.name == "apikey" })
    }
    private func calendar() throws -> MobileCalendar { try MobileCalendar.load(language: .chinese) }
    func testLinksRejectInvalidCivilDates() throws {
        let model = try calendar()
        let valid = model.data.date(2028, 2, 29)
        XCTAssertEqual(model.date(from: model.url(for: valid)), valid)
        for link in ["moon-calendar://date/2026-02-29", "moon-calendar://date/2026-13-20", "moon-calendar://date/2026-10-00", "moon-calendar://date/3000-01-01", "moon-calendar://date/a-b-c", "moon-calendar://date/2026-10-20/extra", "https://date/2026-10-20", "moon-calendar://date/2026-10-20?x=1"] {
            XCTAssertNil(model.date(from: URL(string: link)!), link)
        }
    }
    func testMonthClampsAndBounds() throws {
        let model = try calendar()
        let jan = model.data.date(2026, 1, 31)
        XCTAssertEqual(model.shiftMonth(jan, selected: jan, by: 1).map { model.data.key($0.selected) }, "2026-02-28")
        let last = model.data.date(2099, 12, 31)
        XCTAssertNil(model.shiftMonth(last, selected: last, by: 1))
    }
    func testTimelineUsesChinaMidnight() throws {
        let model = try calendar()
        let now = ISO8601DateFormatter().date(from: "2026-10-19T15:59:00Z")!
        let dates = model.timelineDates(from: now)
        XCTAssertEqual(dates.count, 8)
        XCTAssertEqual(dates[0], now)
        XCTAssertEqual(model.data.key(dates[1]), "2026-10-20")
        XCTAssertEqual(model.data.gregorian.component(.hour, from: dates[1]), 0)
        XCTAssertTrue(zip(dates, dates.dropFirst()).allSatisfy { $0 < $1 })
    }
    func testUnknownYearDoesNotBecomeRegularWorkday() throws {
        let model = try calendar()
        XCTAssertEqual(model.workdaySummary(model.data.date(2027, 10, 20)), "该年班休数据未收录")
        XCTAssertEqual(model.termSummary(model.data.date(2027, 10, 20)), "该年节气数据未收录")
        XCTAssertEqual(model.workdaySummary(model.data.date(2026, 10, 10)), "调休补班")
        XCTAssertEqual(model.workdaySummary(model.data.date(2026, 10, 20)), "正常工作日")
    }
    func testLifeTimerCalendarDaysAndBoundaries() throws {
        let data = try calendar().data
        let born = try XCTUnwrap(LifeTimer(birthKey: "2026-10-20", referenceAge: 80, now: data.date(2026, 10, 20)))
        XCTAssertEqual(born.daysLived, 0)
        XCTAssertEqual(born.elapsedFraction, 0)
        XCTAssertEqual(LifeTimer.key(born.referenceDate), "2106-10-20")
        let tomorrow = try XCTUnwrap(LifeTimer(birthKey: "2026-10-20", referenceAge: 80, now: data.date(2026, 10, 21)))
        XCTAssertEqual(tomorrow.daysLived, 1)
        XCTAssertEqual(tomorrow.daysRemaining, born.daysRemaining - 1)
        let leap = try XCTUnwrap(LifeTimer(birthKey: "2000-02-29", referenceAge: 81, now: data.date(2026, 10, 20)))
        XCTAssertEqual(LifeTimer.key(leap.referenceDate), "2081-02-28")
        let leapTarget = try XCTUnwrap(LifeTimer(birthKey: "2000-02-29", referenceAge: 80, now: data.date(2026, 10, 20)))
        XCTAssertEqual(LifeTimer.key(leapTarget.referenceDate), "2080-02-29")
        XCTAssertEqual(leapTarget.elapsedFraction, 9730.0 / 29220.0, accuracy: 0.000001)
        for day in [20, 21] {
            let reached = try XCTUnwrap(LifeTimer(birthKey: "1946-10-20", referenceAge: 80, now: data.date(2026, 10, day)))
            XCTAssertEqual(reached.daysRemaining, 0)
            XCTAssertTrue(reached.reachedReference)
            XCTAssertEqual(reached.elapsedFraction, 1)
        }
        for key in ["", "2000-2-29", "2026-02-29", "2026-13-01", "1900-02-29", "2026-10-21"] {
            XCTAssertNil(LifeTimer(birthKey: key, referenceAge: 80, now: data.date(2026, 10, 20)), key)
        }
        for age in [0, -1, 121] { XCTAssertNil(LifeTimer(birthKey: "2000-01-01", referenceAge: age, now: Date())) }
        let midnight = ISO8601DateFormatter().date(from: "2026-10-20T16:00:00Z")!
        XCTAssertEqual(LifeTimer(birthKey: "2026-10-20", referenceAge: 80, now: midnight.addingTimeInterval(-1))?.daysLived, 0)
        XCTAssertEqual(LifeTimer(birthKey: "2026-10-20", referenceAge: 80, now: midnight)?.daysLived, 1)
    }
    func testCurvedHourglassSandArea() {
        // Measure rendered polygons independently by triangulation, rather than fill height.
        func measuredArea(_ points: [CGPoint]) -> Double {
            guard let origin = points.first, points.count > 2 else { return 0 }
            return abs((1..<(points.count - 1)).reduce(0.0) { sum, i in
                let a = points[i], b = points[i + 1]
                return sum + ((a.x - origin.x) * (b.y - origin.y) - (b.x - origin.x) * (a.y - origin.y)) / 2
            })
        }
        let upperArea = measuredArea(LifeHourglassGeometry.upperChamber)
        let lowerArea = measuredArea(LifeHourglassGeometry.lowerChamber)
        XCTAssertGreaterThan(upperArea, 0)
        XCTAssertEqual(upperArea, lowerArea, accuracy: 0.000001)
        for fraction in [0.0, 0.01, 0.1, 1.0 / 3, 0.5, 0.9, 0.99, 1.0] {
            let sand = LifeHourglassGeometry(elapsed: fraction)
            XCTAssertEqual(measuredArea(sand.upperSand) / upperArea, 1 - fraction, accuracy: 0.000001)
            XCTAssertEqual(measuredArea(sand.lowerSand) / lowerArea, fraction, accuracy: 0.000001)
            XCTAssertTrue((49...82).contains(sand.lowerSurfaceY))
        }
        XCTAssertEqual(measuredArea(LifeHourglassGeometry(elapsed: -1).upperSand), upperArea, accuracy: 0.000001)
        XCTAssertEqual(measuredArea(LifeHourglassGeometry(elapsed: 2).lowerSand), lowerArea, accuracy: 0.000001)
    }
    @MainActor
    func testSandFlowChangesStreamOnly() throws {
        let progress = 1.0 / 3
        let sand = LifeHourglassGeometry(elapsed: progress)
        func render(_ time: Double?) throws -> CGImage {
            let renderer = ImageRenderer(content: LifeHourglassDrawing(progress: progress, palette: MobilePalette(dark: false), sand: sand, time: time)
                .frame(width: 64, height: 92).background(Color.white))
            renderer.scale = 1
            return try XCTUnwrap(renderer.cgImage)
        }
        let first = try render(0)
        let second = try render(0.2)
        // Both sand chambers and the outline remain identical; only the falling stream changes.
        func bytes(_ image: CGImage, rect: CGRect) throws -> Data {
            let crop = try XCTUnwrap(image.cropping(to: rect))
            return try XCTUnwrap(crop.dataProvider?.data) as Data
        }
        XCTAssertEqual(try bytes(first, rect: CGRect(x: 0, y: 0, width: 64, height: 43)),
                       try bytes(second, rect: CGRect(x: 0, y: 0, width: 64, height: 43)))
        XCTAssertNotEqual(try bytes(first, rect: CGRect(x: 30, y: 44, width: 4, height: 12)),
                          try bytes(second, rect: CGRect(x: 30, y: 44, width: 4, height: 12)))
        let moundY = ceil(sand.lowerSurfaceY + 1)
        XCTAssertEqual(try bytes(first, rect: CGRect(x: 0, y: moundY, width: 64, height: 92 - moundY)),
                       try bytes(second, rect: CGRect(x: 0, y: moundY, width: 64, height: 92 - moundY)))
        let staticFirst = try render(nil)
        let staticAgain = try render(nil)
        XCTAssertEqual(try bytes(staticFirst, rect: CGRect(x: 0, y: 0, width: 64, height: 92)),
                       try bytes(staticAgain, rect: CGRect(x: 0, y: 0, width: 64, height: 92)))
    }
    @MainActor
    func testLifeTimerNativeCards() throws {
        // Isolated synthetic fixture, never the user's stored birth date.
        let suite = "calendar.test.life." + UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        store.set("2000-02-29", forKey: "life.birthDate")
        store.set(80, forKey: "life.referenceAge")
        store.set(true, forKey: "life.show")
        store.set(true, forKey: "life.countdown")
        let data = try calendar().data
        for language in CalendarLanguage.allCases {
            let root = LifeTimerCard(language: language, today: data.date(2026, 10, 20), palette: MobilePalette(dark: false), configure: {})
                .padding(20).frame(width: 375).background(MobilePalette(dark: false).background)
                .foregroundStyle(MobilePalette(dark: false).text).defaultAppStorage(store)
            let renderer = ImageRenderer(content: root)
            renderer.scale = 3
            let image = try XCTUnwrap(renderer.uiImage)
            let attachment = XCTAttachment(image: image)
            attachment.name = "life-timer-fixture-" + language.rawValue
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }
    func testUnifiedPreferencesMigration() throws {
        let name = "calendar-migration-test-" + UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        store.set(false, forKey: "phone.zodiac")
        store.set("dark", forKey: "phone.appearance")
        CalendarPreferences.migrate(store)
        XCTAssertFalse(store.bool(forKey: "calendar.showZodiac"))
        XCTAssertEqual(store.string(forKey: "calendar.theme"), "mint")
        store.set(true, forKey: "calendar.showZodiac")
        store.set("paper", forKey: "calendar.theme")
        CalendarPreferences.migrate(store)
        XCTAssertTrue(store.bool(forKey: "calendar.showZodiac"))
        XCTAssertEqual(store.string(forKey: "calendar.theme"), "paper")
        for theme in CalendarTheme.allCases {
            let options = CalendarDisplayOptions(theme: theme, showLunar: false, showTerms: false, showHolidays: false, showZodiac: false)
            XCTAssertEqual(try JSONDecoder().decode(CalendarDisplayOptions.self, from: JSONEncoder().encode(options)), options)
        }
    }
    @MainActor
    func testUnifiedWidgetThemesAndHiddenFields() throws {
        let data = try calendar().data
        let model = MobileCalendar(data: data, language: .english)
        func render(_ options: CalendarDisplayOptions) throws -> UIImage {
            let view = CalendarWidgetContent(calendar: model, date: data.date(2026, 10, 20), size: .medium, options: options)
                .frame(width: 306, height: 126).padding(16).background(options.theme.background)
            let renderer = ImageRenderer(content: view); renderer.scale = 3
            return try XCTUnwrap(renderer.uiImage)
        }
        func text(_ image: UIImage) throws -> String {
            let request = VNRecognizeTextRequest(); request.recognitionLanguages = ["en-US"]
            try VNImageRequestHandler(cgImage: try XCTUnwrap(image.cgImage)).perform([request])
            return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ").lowercased()
        }
        let on = try text(render(CalendarDisplayOptions()))
        XCTAssertTrue(on.contains("libra"), on)
        XCTAssertTrue(on.contains("lunar"), on)
        let off = try text(render(CalendarDisplayOptions(showLunar: false, showTerms: false, showHolidays: false, showZodiac: false)))
        XCTAssertFalse(off.contains("libra"), off)
        XCTAssertFalse(off.contains("lunar"), off)
        XCTAssertFalse(off.contains("frost"), off)
        for theme in CalendarTheme.allCases {
            let shot = XCTAttachment(image: try render(CalendarDisplayOptions(theme: theme)))
            shot.name = "unified-widget-theme-" + theme.rawValue; shot.lifetime = .keepAlways; add(shot)
        }
        let life = WidgetLifeContent(calendar: model, date: data.date(2026, 10, 20), birthKey: "2000-02-29",
            referenceAge: 80, countdown: true, options: CalendarDisplayOptions(), size: .medium)
            .frame(width: 306, height: 126).padding(16).background(CalendarTheme.fresh.background)
        let renderer = ImageRenderer(content: life); renderer.scale = 3
        let shot = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
        shot.name = "unified-life-widget-fixture"; shot.lifetime = .keepAlways; add(shot)
    }
    func testWidgetDatesAndWidths() throws {
        let model = try calendar()
        let dates = model.widgetMonthDates(model.data.date(2026, 10, 20))
        XCTAssertEqual(dates.count, 42)
        XCTAssertEqual(model.data.key(dates.first!), "2026-09-28")
        XCTAssertEqual(model.data.key(dates.last!), "2026-11-08")
        for month in 1...12 {
            let values = model.widgetMonthDates(model.data.date(2028, month, 1))
            XCTAssertEqual(Set(values).count, 42)
            XCTAssertEqual(model.data.gregorian.component(.weekday, from: values[0]), 2)
        }
        for width in [CGFloat(260), 280, 306, 338, 380] {
            let layout = WidgetCalendarLayout(width: width, height: 126)
            XCTAssertGreaterThanOrEqual(layout.mediumDateWidth, 64)
            XCTAssertGreaterThanOrEqual(layout.mediumGridWidth, 7 * 16)
            XCTAssertLessThanOrEqual(layout.mediumDateWidth / width, 0.25)
            XCTAssertLessThanOrEqual(layout.mediumDateWidth + layout.mediumGridWidth + 17, width + 0.01)
        }
    }
    @MainActor
    func testRenderIPhoneWidgetSizes() throws {
        let data = try calendar().data
        let cases: [(WidgetCardSize, CGFloat, CGFloat, String)] = [(.small, 126, 126, "small"), (.medium, 306, 126, "medium"), (.large, 306, 322, "large")]
        for (language, month) in [(CalendarLanguage.chinese, 10), (.english, 8)] {
            for (size, width, height, name) in cases {
                let model = MobileCalendar(data: data, language: language)
                let root = CalendarWidgetContent(calendar: model, date: data.date(2026, month, 20), size: size)
                    .frame(width: width, height: height)
                    .padding(16).background(MobilePalette(dark: false).background)
                    .environment(\.colorScheme, .light)
                let controller = UIHostingController(rootView: root)
                controller.safeAreaRegions = []
                let rect = CGRect(x: 0, y: 0, width: width + 32, height: height + 32)
                let window = UIWindow(frame: rect)
                window.rootViewController = controller
                window.makeKeyAndVisible()
                controller.view.frame = rect
                controller.view.layoutIfNeeded()
                let image = UIGraphicsImageRenderer(bounds: rect).image { _ in
                    XCTAssertTrue(controller.view.drawHierarchy(in: rect, afterScreenUpdates: true))
                }
                let attachment = XCTAttachment(image: image)
                attachment.name = "widget-\(name)-\(language.rawValue)-month\(month)"
                attachment.lifetime = .keepAlways
                add(attachment)
                window.isHidden = true
            }
        }
    }

}
