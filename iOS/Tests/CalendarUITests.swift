import XCTest
import Vision

final class CalendarUITests: XCTestCase {
    func testWeatherCardSettingsAndVisibility() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-calendar.language", "zh-Hans", "-calendar.theme", "fresh", "-weather.city", "", "-phone.activeCard", "weather"]
        app.launch()
        app.buttons["settings"].tap()
        let route = app.buttons["settings-weather-card"]
        for _ in 0..<3 { if route.isHittable { break }; app.swipeUp() }
        route.tap()
        let initialToggle = app.switches["weather-show-toggle"]
        XCTAssertTrue(initialToggle.waitForExistence(timeout: 5))
        if initialToggle.value as? String == "0" { initialToggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        app.buttons["done-settings"].tap()
        let tab = app.buttons["card-tab-weather"]
        for _ in 0..<5 { if tab.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
        XCTAssertTrue(app.buttons["weather-choose-city"].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Weather card awaiting a city"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["weather-settings"].tap()
        XCTAssertTrue(app.textFields["weather-city-search"].waitForExistence(timeout: 5))
        let toggle = app.switches["weather-show-toggle"]
        XCTAssertTrue(toggle.exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "0")
        app.buttons["done-settings"].tap()
        XCTAssertTrue(app.buttons["open-details"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["card-tab-weather"].exists)
    }
    // Explicit network smoke test: run separately from deterministic model/UI checks.
    func testWeatherCitySearchAndLiveForecast() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-calendar.language", "zh-Hans", "-calendar.theme", "fresh", "-weather.show", "YES", "-phone.activeCard", "weather"]
        app.launch()
        for _ in 0..<5 { if app.buttons["card-tab-weather"].isHittable { break }; app.swipeUp() }
        app.buttons["card-tab-weather"].tap()
        app.buttons["weather-settings"].tap()
        let field = app.textFields["weather-city-search"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText("Shanghai")
        let result = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weather-city-'")).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 30))
        result.tap()
        XCTAssertTrue(app.staticTexts["当前城市"].waitForExistence(timeout: 5))
        app.buttons["done-settings"].tap()
        let temperature = app.staticTexts["weather-temperature"]
        XCTAssertTrue(temperature.waitForExistence(timeout: 30))
        XCTAssertTrue(temperature.label.contains("°"))
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "Weather live Shanghai"; image.lifetime = .keepAlways; add(image)
    }
    func testCalendarNavigationDetailsAndSettings() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans", "-calendar.theme", "fresh"]
        app.launch()
        XCTAssertTrue(app.staticTexts["month-title"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["单词复习"].exists)
        XCTAssertFalse(app.staticTexts["12 / 20"].exists)
        let month = app.staticTexts["month-title"].label
        app.buttons["next-month"].tap()
        XCTAssertNotEqual(app.staticTexts["month-title"].label, month)
        app.buttons["previous-month"].tap()
        XCTAssertEqual(app.staticTexts["month-title"].label, month)
        app.buttons["today"].tap()
        let day = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'day-'")).firstMatch
        XCTAssertTrue(day.exists)
        day.tap()
        XCTAssertTrue(app.buttons["close-detail"].waitForExistence(timeout: 3))
        app.buttons["close-detail"].tap()
        app.buttons["settings"].tap()
        XCTAssertTrue(app.buttons["done-settings"].waitForExistence(timeout: 3))
        for _ in 0..<4 { if app.staticTexts["日期数据来源"].exists { break }; app.swipeUp() }
        XCTAssertTrue(app.staticTexts["日期数据来源"].exists)
        XCTAssertFalse(app.staticTexts["复习进度"].exists)
        app.buttons["done-settings"].tap()
        XCTAssertTrue(app.staticTexts["month-title"].exists)
    }
    func testEnglishDarkAppearance() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "en", "-calendar.theme", "mint"]
        app.launch()
        XCTAssertTrue(app.buttons["today"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["today"].label, "Today")
        XCTAssertFalse(app.staticTexts["单词复习"].exists)
        app.buttons["open-details"].tap()
        XCTAssertTrue(app.buttons["close-detail"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Mainland China · UTC+8"].exists)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "English dark date details"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.buttons["close-detail"].tap()
    }
    func testMonthSwipesPreserveTapsAndVerticalScroll() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans"]
        app.launch()
        let title = app.staticTexts["month-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        let original = title.label
        // Start in the weekday row, then on a date cell, to exercise both hit areas.
        let grid = app.otherElements["month-grid"]
        XCTAssertTrue(grid.exists)
        let start = grid.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.05))
        let end = grid.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.05))
        start.press(forDuration: 0.05, thenDragTo: end)
        XCTAssertNotEqual(title.label, original)
        let next = title.label
        app.buttons["previous-month"].tap()
        XCTAssertEqual(title.label, original)
        let cellStart = grid.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5))
        let cellEnd = grid.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        cellStart.press(forDuration: 0.05, thenDragTo: cellEnd)
        XCTAssertNotEqual(title.label, original)
        app.buttons["next-month"].tap()
        XCTAssertEqual(title.label, original)
        XCTAssertNotEqual(next, original)
        // A vertical gesture must scroll without switching month.
        grid.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            .press(forDuration: 0.05, thenDragTo: grid.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        app.swipeDown()
        XCTAssertEqual(title.label, original)
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'day-'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["close-detail"].waitForExistence(timeout: 3))
        app.buttons["close-detail"].tap()
    }
    func testZodiacVisibilityPersists() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans"]
        app.launch()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 5))
        app.buttons["settings"].tap()
        app.buttons["settings-date-card"].tap()
        let toggle = app.switches["show-zodiac-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        if toggle.value as? String != "1" { toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        app.buttons["done-settings"].tap()
        app.buttons["open-details"].tap()
        XCTAssertTrue(app.staticTexts["星座"].waitForExistence(timeout: 3))
        app.buttons["close-detail"].tap()
        app.buttons["settings"].tap()
        app.buttons["settings-date-card"].tap()
        app.switches["show-zodiac-toggle"].coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(app.switches["show-zodiac-toggle"].value as? String, "0")
        app.buttons["done-settings"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["open-details"].waitForExistence(timeout: 5))
        app.buttons["open-details"].tap()
        XCTAssertTrue(app.buttons["close-detail"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["星座"].exists)
        app.buttons["close-detail"].tap()
        app.buttons["settings"].tap()
        app.buttons["settings-date-card"].tap()
        XCTAssertEqual(app.switches["show-zodiac-toggle"].value as? String, "0")
        // Restore the default after testing persistence.
        app.switches["show-zodiac-toggle"].coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        app.buttons["done-settings"].tap()
    }
    func testSandFlowMovesOnScreen() throws {
        let app = XCUIApplication()
        // Isolated simulator fixture, without writing a birth date to the user's device.
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans", "-calendar.theme", "fresh",
                               "-life.birthDate", "2000-02-29", "-life.show", "YES", "-life.countdown", "YES", "-phone.activeCard", "life"]
        app.launch()
        let percentage = app.staticTexts["life-progress"]
        for _ in 0..<4 { if percentage.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(percentage.isHittable)
        let label = percentage.label
        let lived = app.staticTexts["life-lived"].label
        let remaining = app.staticTexts["life-remaining"].label
        let frame = percentage.frame
        let icon = CGRect(x: frame.midX - 28, y: frame.minY - 89, width: 56, height: 84)
        func shot() throws -> Data {
            let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
            let scale = CGFloat(image.width) / app.frame.width
            let crop = try XCTUnwrap(image.cropping(to: CGRect(x: icon.minX * scale, y: icon.minY * scale, width: icon.width * scale, height: icon.height * scale)))
            let context = try XCTUnwrap(CGContext(data: nil, width: crop.width, height: crop.height, bitsPerComponent: 8, bytesPerRow: crop.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
            return Data(bytes: try XCTUnwrap(context.data), count: crop.width * crop.height * 4)
        }
        let first = try shot()
        let nextFrame = expectation(description: "Falling sand advances")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { nextFrame.fulfill() }
        wait(for: [nextFrame], timeout: 1)
        XCTAssertNotEqual(first, try shot(), "The visible hourglass should animate")
        XCTAssertEqual(percentage.label, label)
        XCTAssertEqual(app.staticTexts["life-lived"].label, lived)
        XCTAssertEqual(app.staticTexts["life-remaining"].label, remaining)
        app.terminate()
    }
    func testLifeTimerSetupAndClear() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans"]
        app.launch()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["selected-date"].exists)
        let homeShot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        homeShot.name = "Compact calendar home"
        homeShot.lifetime = .keepAlways
        add(homeShot)
        app.buttons["settings"].tap()
        app.buttons["settings-life-card"].tap()
        let save = app.buttons["save-life-birthday"]
        for _ in 0..<4 { if save.isHittable { break }; app.swipeUp() }
        save.tap()
        let countdown = app.switches["show-life-countdown-toggle"]
        for _ in 0..<3 { if countdown.isHittable { break }; app.swipeUp() }
        if countdown.value as? String == "1" { countdown.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        app.buttons["done-settings"].tap()
        let lifeTab = app.buttons["card-tab-life"]
        for _ in 0..<4 { if lifeTab.isHittable { break }; app.swipeUp() }
        lifeTab.tap()
        let lived = app.staticTexts["life-lived"]
        for _ in 0..<4 { if lived.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(lived.exists)
        XCTAssertTrue(lived.label.contains("已活") && lived.label.contains("0"))
        XCTAssertFalse(app.staticTexts["life-remaining"].exists)
        XCTAssertFalse(app.staticTexts["life-progress"].exists)
        app.buttons["life-settings"].tap()
        for _ in 0..<4 { if countdown.isHittable { break }; app.swipeUp() }
        countdown.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(countdown.value as? String, "1")
        app.buttons["done-settings"].tap()
        XCTAssertTrue(app.staticTexts["life-remaining"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["life-remaining"].label.contains("距80岁还剩"))
        XCTAssertTrue(app.staticTexts["life-progress"].exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '参考日 '")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["按设定年龄计算，仅作时间参考。"].exists)
        app.buttons["life-settings"].tap()
        let show = app.switches["show-life-toggle"]
        for _ in 0..<4 { if show.isHittable { break }; app.swipeUp() }
        show.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        app.buttons["done-settings"].tap()
        XCTAssertFalse(lived.exists)
        XCTAssertFalse(app.staticTexts["life-remaining"].exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 5))
        XCTAssertFalse(lived.exists)
        app.buttons["settings"].tap()
        app.buttons["settings-life-card"].tap()
        let clear = app.buttons["clear-life-birthday"]
        for _ in 0..<4 { if clear.isHittable { break }; app.swipeUp() }
        clear.tap()
        app.buttons["done-settings"].tap()
    }
    func testCardTabsAndHiddenLifeFallback() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans", "-calendar.theme", "fresh",
                               "-life.birthDate", "2000-02-29", "-life.countdown", "YES",
                               "-calendar.showTerms", "YES", "-calendar.showHolidays", "YES", "-calendar.showZodiac", "YES"]
        app.launch()
        XCTAssertTrue(app.staticTexts["month-title"].waitForExistence(timeout: 5))
        let month = app.staticTexts["month-title"].label
        // Drive mutable preferences through the UI; launch arguments override defaults writes.
        app.buttons["settings"].tap()
        app.buttons["settings-life-card"].tap()
        let showLife = app.switches["show-life-toggle"]
        for _ in 0..<5 { if showLife.isHittable { break }; app.swipeUp() }
        if showLife.value as? String != "1" { showLife.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        app.buttons["done-settings"].tap()
        let lifeTab = app.buttons["card-tab-life"]
        for _ in 0..<4 { if lifeTab.isHittable { break }; app.swipeUp() }
        app.buttons["card-tab-date"].tap()
        XCTAssertTrue(app.buttons["open-details"].exists)
        XCTAssertFalse(app.staticTexts["life-lived"].exists)
        func attach(_ name: String) {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name; shot.lifetime = .keepAlways; add(shot)
        }
        attach("Card tabs date info fixture")
        let content = app.otherElements["card-content"]
        XCTAssertTrue(content.exists)
        let dateCardSize = content.frame.size
        func swipeCard(left: Bool) {
            content.coordinate(withNormalizedOffset: CGVector(dx: left ? 0.85 : 0.15, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: content.coordinate(withNormalizedOffset: CGVector(dx: left ? 0.15 : 0.85, dy: 0.6)))
        }
        swipeCard(left: true)
        XCTAssertFalse(app.buttons["close-detail"].exists)
        XCTAssertTrue(app.staticTexts["life-lived"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["life-remaining"].exists)
        XCTAssertEqual(content.frame.width, dateCardSize.width, accuracy: 0.5)
        XCTAssertEqual(content.frame.height, dateCardSize.height, accuracy: 0.5)
        XCTAssertFalse(app.buttons["open-details"].exists)
        XCTAssertEqual(lifeTab.value as? String, "已选择")
        XCTAssertEqual(app.staticTexts["month-title"].label, month)
        attach("Card tabs life timer fixture")
        app.terminate(); app.launch()
        for _ in 0..<4 { if lifeTab.isHittable { break }; app.swipeUp() }
        XCTAssertEqual(lifeTab.value as? String, "已选择")
        XCTAssertTrue(app.staticTexts["life-lived"].exists)
        swipeCard(left: true) // At the end: do not wrap around or change month.
        XCTAssertEqual(lifeTab.value as? String, "已选择")
        swipeCard(left: false)
        XCTAssertTrue(app.buttons["open-details"].exists)
        XCTAssertFalse(app.staticTexts["life-lived"].exists)
        XCTAssertEqual(app.staticTexts["month-title"].label, month)
        lifeTab.tap() // Indicators remain tappable as an accessible alternative.
        app.buttons["life-settings"].tap()
        let toggle = app.switches["show-life-toggle"]
        for _ in 0..<5 { if toggle.isHittable { break }; app.swipeUp() }
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        app.buttons["done-settings"].tap()
        XCTAssertFalse(lifeTab.exists)
        XCTAssertFalse(app.staticTexts["life-lived"].exists)
        XCTAssertTrue(app.buttons["open-details"].exists)
        XCTAssertFalse(app.buttons["card-tab-date"].exists, "Hide paging chrome for a single card")
        app.terminate()
    }
    func testDateCardChildSettingsStayAvailable() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans", "-calendar.theme", "fresh"]
        app.launch()
        app.buttons["settings"].tap()
        XCTAssertTrue(app.buttons["settings-date-card"].exists)
        XCTAssertTrue(app.buttons["settings-life-card"].exists)
        XCTAssertFalse(app.switches["show-zodiac-toggle"].exists)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Settings card categories"; shot.lifetime = .keepAlways; add(shot)
        app.buttons["settings-date-card"].tap()
        let ids = ["show-terms-toggle", "show-holidays-toggle", "show-zodiac-toggle"]
        XCTAssertFalse(app.switches["show-life-toggle"].exists)
        XCTAssertFalse(app.switches["show-date-toggle"].exists, "Date info has child switches only")
        for id in ids {
            let toggle = app.switches[id]
            if toggle.value as? String == "1" { toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        }
        app.buttons["done-settings"].tap()
        let dateTab = app.buttons["card-tab-date"]
        for _ in 0..<3 { if app.buttons["open-details"].isHittable || dateTab.isHittable { break }; app.swipeUp() }
        if dateTab.exists { dateTab.tap() }
        let dateCard = app.buttons["open-details"]
        XCTAssertTrue(dateCard.exists, "Date card stays available when all children are hidden")
        dateCard.tap()
        XCTAssertTrue(app.switches["show-terms-toggle"].waitForExistence(timeout: 3))
        for id in ids {
            let toggle = app.switches[id]
            XCTAssertEqual(toggle.value as? String, "0")
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        }
        app.buttons["done-settings"].tap()
    }
    func testHomeFooterAndAbout() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans", "-calendar.theme", "fresh", "-calendar.showTerms", "YES"]
        app.launch()
        let footer = app.buttons["about-product"]
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
        XCTAssertTrue(footer.isHittable)
        XCTAssertLessThan(app.frame.maxY - footer.frame.maxY, 90, "Footer must sit close to the bottom safe area")
        XCTAssertFalse(app.staticTexts["中国大陆 · 北京时间"].exists)
        let version = String(try XCTUnwrap(footer.label.split(separator: " ").last))
        footer.tap()
        XCTAssertTrue(app.buttons["close-about"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["中国大陆 · 北京时间"].exists)
        let versionRow = app.descendants(matching: .any).matching(identifier: "product-version").firstMatch
        XCTAssertTrue(versionRow.exists)
        XCTAssertEqual(versionRow.value as? String, version)
        app.buttons["close-about"].tap()
        XCTAssertTrue(footer.isHittable)
        // A six-row month must remain usable; check several adjacent months, scrolling if needed.
        for _ in 0..<3 {
            app.buttons["previous-month"].tap()
            for _ in 0..<2 { if footer.isHittable { break }; app.swipeUp() }
            XCTAssertTrue(footer.isHittable)
            app.swipeDown()
        }
    }
    func testAlternateLightIcon() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-weather.show", "NO", "-calendar.language", "zh-Hans"]
        app.launch()
        app.buttons["settings"].tap()
        let light = app.buttons["icon-light"]
        for _ in 0..<3 { if light.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(light.isHittable)
        light.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if springboard.alerts.firstMatch.waitForExistence(timeout: 3) { springboard.alerts.firstMatch.buttons.firstMatch.tap() }
        let selected = NSPredicate(format: "value == %@", "已选择")
        expectation(for: selected, evaluatedWith: light)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(app.staticTexts["icon-change-error"].exists)
        app.terminate(); app.launch()
        app.buttons["settings"].tap()
        for _ in 0..<3 { if light.isHittable { break }; app.swipeUp() }
        XCTAssertEqual(light.value as? String, "已选择")
        app.buttons["icon-dark"].tap()
        if springboard.alerts.firstMatch.waitForExistence(timeout: 3) { springboard.alerts.firstMatch.buttons.firstMatch.tap() }
        expectation(for: selected, evaluatedWith: app.buttons["icon-dark"])
        waitForExpectations(timeout: 10)
        app.terminate(); app.launch()
        app.buttons["settings"].tap()
        for _ in 0..<3 { if light.isHittable { break }; app.swipeUp() }
        XCTAssertEqual(app.buttons["icon-dark"].value as? String, "已选择")
        light.tap()
        if springboard.alerts.firstMatch.waitForExistence(timeout: 3) { springboard.alerts.firstMatch.buttons.firstMatch.tap() }
        expectation(for: selected, evaluatedWith: light)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(app.staticTexts["icon-change-error"].exists)
        app.buttons["done-settings"].tap()
    }
    private func calendarHomeIcon(_ springboard: XCUIApplication) throws -> XCUIElement {
        let matches = springboard.icons.matching(NSPredicate(format: "identifier == 'Moon Calendar' OR label == 'Moon Calendar'")).allElementsBoundByIndex
        if let widget = matches.first(where: { $0.frame.height > 250 }) { return widget }
        return try XCTUnwrap(matches.first(where: { ($0.value as? String ?? "").isEmpty }) ?? matches.first)
    }
    func testWidgetEditableOptions() throws {
        try testWidgetGallery()
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let widget = try calendarHomeIcon(springboard)
        widget.press(forDuration: 1.5)
        let edit = springboard.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Edit Widget' OR label CONTAINS '编辑小组件'")).firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        let theme = springboard.descendants(matching: .any).matching(NSPredicate(format: "label == 'Theme' OR label == '主题'")).firstMatch
        XCTAssertTrue(theme.waitForExistence(timeout: 5))
        let card = springboard.descendants(matching: .any).matching(NSPredicate(format: "label == 'Information card' OR label == '信息卡'")).firstMatch
        XCTAssertTrue(card.exists)
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "System widget configuration options"; screenshot.lifetime = .keepAlways; add(screenshot)
        // Keep the system configuration available for native visual review.
        if springboard.buttons["Close"].exists { springboard.buttons["Close"].tap() }
        else { springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.95)).tap() }
    }
    func testWidgetGallery() throws {
        let app = XCUIApplication()
        app.launch()
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if springboard.buttons["Done"].exists { springboard.buttons["Done"].tap() }
        var icon = try calendarHomeIcon(springboard)
        XCTAssertTrue(icon.waitForExistence(timeout: 5))
        // Reuse an existing large widget so reruns do not leave its size menu open.
        if icon.frame.height < 250 {
            icon.press(forDuration: 1.5)
            let large = springboard.buttons["Large widget"]
            XCTAssertTrue(large.waitForExistence(timeout: 5))
            large.tap()
            if springboard.buttons["Done"].exists { springboard.buttons["Done"].tap() }
        }
        icon = try calendarHomeIcon(springboard)
        XCTAssertGreaterThan(icon.frame.height, 250)
        // Allow WidgetKit's first asynchronous timeline to replace its placeholder.
        let timelineReady = expectation(description: "WidgetKit initial timeline rendering")
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { timelineReady.fulfill() }
        wait(for: [timelineReady], timeout: 7)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Home Screen large calendar widget"
        attachment.lifetime = .keepAlways
        add(attachment)
        // Tappable placeholders are not a successful calendar render.
        let image = try XCTUnwrap(icon.screenshot().image.cgImage)
        let recognition = VNRecognizeTextRequest()
        recognition.recognitionLevel = .accurate
        recognition.recognitionLanguages = ["zh-Hans", "en-US"]
        try VNImageRequestHandler(cgImage: image).perform([recognition])
        let renderedText = (recognition.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        XCTAssertTrue(renderedText.contains(String(Calendar(identifier: .gregorian).component(.year, from: Date()))) && renderedText.contains("农历"), renderedText)
        icon.tap()
        XCTAssertTrue(app.buttons["close-detail"].waitForExistence(timeout: 5))
        let date = DateFormatter()
        date.timeZone = TimeZone(identifier: "Asia/Shanghai")
        date.dateFormat = "d"
        XCTAssertTrue(app.staticTexts["detail-date"].label.contains(date.string(from: Date())))
        app.buttons["close-detail"].tap()
    }

}
