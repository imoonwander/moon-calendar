import AppKit
import SwiftUI
import Combine

private enum CalendarLayout {
    static let width: CGFloat = 340
    static let dayHeight: CGFloat = 42
}

struct CalendarPanel: View {
    let data: CalendarData
    let setPinned: (Bool) -> Void
    let themeOverride: CalendarTheme?
    let setTheme: (CalendarTheme) -> Void
    @AppStorage("calendar.theme") private var storedTheme: CalendarTheme = .fresh
    private var theme: CalendarTheme { themeOverride ?? storedTheme }
    private var accent: Color { theme.accent }
    @AppStorage("calendar.language") private var storedLanguage: CalendarLanguage = .initial
    private var language: CalendarLanguage { CommandLine.arguments.contains("--language") ? .current : storedLanguage }
    private func l(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    @State private var selected: Date
    @State private var month: Date
    @AppStorage("calendar.pinned") private var pinned = false
    @AppStorage("calendar.showLunar") private var showLunar = true
    @AppStorage("calendar.showTerms") private var showTerms = true
    @AppStorage("calendar.showHolidays") private var showHolidays = true
    @AppStorage("calendar.showZodiac") private var showZodiac = true
    @State private var today = Date()
    @State private var showSources = false
    @State private var showSettings = false
    @State private var settingsSection = "date"
    @State private var showDateDetail = false
    @StateObject private var loginItems = LoginItemSettings()

    init(data: CalendarData, initial: Date = Date(), initiallyShowSources: Bool = false, themeOverride: CalendarTheme? = nil, setTheme: @escaping (CalendarTheme) -> Void = { _ in }, setPinned: @escaping (Bool) -> Void) {
        self.data = data
        self.setPinned = setPinned
        self.themeOverride = themeOverride
        self.setTheme = setTheme
        _selected = State(initialValue: initial)
        _month = State(initialValue: initial)
        _showSources = State(initialValue: initiallyShowSources)
    }
    private func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.timeZone = CalendarData.zone
        formatter.calendar = data.gregorian
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
    private func shift(_ amount: Int) {
        guard let next = data.gregorian.date(byAdding: .month, value: amount, to: month),
              (1901...2099).contains(data.gregorian.component(.year, from: next)) else { return }
        month = next
        // Keep the selected day visible when browsing another month.
        let c = data.gregorian.dateComponents([.year, .month], from: next)
        let day = min(data.gregorian.component(.day, from: selected), data.gregorian.range(of: .day, in: .month, for: next)!.count)
        selected = data.date(c.year!, c.month!, day)
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 5) {
                Text(format(month, language.monthPattern)).font(.system(size: 19, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                iconButton("chevron.left", label: l("上个月", "Previous month")) { shift(-1) }
                iconButton("chevron.right", label: l("下个月", "Next month")) { shift(1) }
                Button(l("今天", "Today")) { selected = Date(); month = selected }
                    .font(.system(size: 11, weight: .medium))
                    .buttonStyle(.plain).padding(.horizontal, 8).padding(.vertical, 6)
                    .background(theme.control, in: RoundedRectangle(cornerRadius: 7))
            }.padding(.bottom, 14)

            HStack(spacing: 0) {
                ForEach(Array(language.weekdays.enumerated()), id: \.offset) { index, text in
                    Text(text).font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.text.opacity(index > 4 ? 0.55 : 0.65))
                        .frame(maxWidth: .infinity)
                }
            }.padding(.bottom, 8)
            Divider()
            let cells = data.monthCells(month)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2) {
                ForEach(cells.indices, id: \.self) { index in
                    if let date = cells[index] { dayCell(date) }
                    else { Color.clear.frame(height: CalendarLayout.dayHeight).accessibilityHidden(true) }
                }
            }.padding(.vertical, 8)
            Divider()

            PhoneCardDeck(calendar: MobileCalendar(data: data, language: language), selectedDate: selected, today: today,
                          palette: MobilePalette(theme: theme), showTerms: showTerms, showHolidays: showHolidays, showZodiac: showZodiac,
                          openDetails: { showDateDetail = true },
                          configure: { settingsSection = "life"; showSettings = true },
                          configureDate: { settingsSection = "date"; showSettings = true },
                          configureWeather: { settingsSection = "weather"; showSettings = true })
                .padding(.top, 12)

            HStack(spacing: 6) {
                Text("Moon Calendar" + " · " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                    .font(.system(size: 9)).foregroundStyle(.tertiary)
                Spacer()
                Button {
                    pinned.toggle(); setPinned(pinned)
                } label: {
                    Image(systemName: pinned ? "pin.fill" : "pin")
                        .foregroundStyle(pinned ? accent : Color.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).help(pinned ? l("取消固定", "Unpin calendar") : l("固定弹窗", "Pin calendar"))
                    .accessibilityLabel(pinned ? l("取消固定", "Unpin calendar") : l("固定弹窗", "Pin calendar"))
                Menu {
                    Picker(l("语言", "Language"), selection: $storedLanguage) {
                        ForEach(CalendarLanguage.allCases) { item in Text(item.name).tag(item) }
                    }
                    Divider()
                    Picker(l("外观主题", "Appearance"), selection: $storedTheme) {
                        ForEach(CalendarTheme.allCases) { item in
                            Text(item.localizedName(language)).tag(item)
                        }
                    }
                    Divider()
                    Menu(l("信息卡", "Information cards")) {
                        Button(l("日期信息…", "Date info…")) { settingsSection = "date"; showSettings = true }
                        Button(l("天气…", "Weather…")) { settingsSection = "weather"; showSettings = true }
                        Button(l("人生计时器…", "Life timer…")) { settingsSection = "life"; showSettings = true }
                    }
                    Menu(l("月历", "Month calendar")) {
                        Toggle(l("显示农历", "Show lunar dates"), isOn: $showLunar)
                    }
                    Divider()
                    Toggle(loginItems.localizedTitle(language), isOn: Binding(
                        get: { loginItems.isRequested },
                        set: { loginItems.setEnabled($0) }
                    ))
                    if loginItems.needsApproval {
                        Button(l("前往系统设置允许启动…", "Allow in System Settings…")) { loginItems.openSystemSettings() }
                    }
                    Divider()
                    Button(l("关于 Moon Calendar…", "About Moon Calendar…")) { settingsSection = "about"; showSettings = true }
                    Button(l("日期数据来源", "Date data sources")) { showSources.toggle() }
                    Divider()
                    Button(l("退出 Moon Calendar", "Quit Moon Calendar")) { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
                } label: {
                    Image(systemName: "gearshape").foregroundStyle(.secondary)
                        .frame(height: 28)
                }.menuStyle(.borderlessButton).fixedSize().help(l("设置", "Settings"))
            }
            .frame(minHeight: 28)
            .padding(.top, 10)
            if showSources {
                VStack(alignment: .leading, spacing: 5) {
                    Text(l("农历：系统 Chinese Calendar；按北京时间转换。", "Lunar dates: system Chinese Calendar, UTC+8. Numeric dates use month/day; L marks a leap month."))
                    Link(l("2026 节气：香港天文台年表", "2026 solar terms: Hong Kong Observatory"), destination: URL(string: "https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt")!)
                    Link(l("2026 大陆班休：国办发明电〔2025〕7号", "2026 mainland holidays: State Council notice"), destination: URL(string: "https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html")!)
                    Text(l("传统节日与放假安排分别显示；其他年份未收录班休、节气。", "Festivals and official days off are separate. O = day off; W = make-up workday. Holiday and solar-term data cover 2026 only."))
                }.font(.system(size: 10)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 12)
            }
        }
        .padding(14).frame(width: CalendarLayout.width).fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(theme.text)
        .tint(accent)
        .background(VisualEffect(scheme: theme.colorScheme).overlay(theme.surface))
        .preferredColorScheme(theme.colorScheme)
        .environment(\.locale, language.locale)
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { now in
            if !data.gregorian.isDate(now, inSameDayAs: today) {
                if data.gregorian.isDate(selected, inSameDayAs: today) { selected = now; month = now }
                today = now
            }
        }
        .onAppear { setTheme(theme) }
        .onChange(of: theme) { _, value in setTheme(value) }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItems.refresh()
        }
        .sheet(isPresented: $showSettings) {
            VStack(spacing: 12) {
                HStack { Text(l("设置", "Settings")).font(.headline); Spacer(); Button(l("完成", "Done")) { showSettings = false } }
                TabView(selection: $settingsSection) {
                    Form {
                        Picker(l("主题", "Theme"), selection: $storedTheme) {
                            ForEach(CalendarTheme.allCases) { value in Text(value.localizedName(language)).tag(value) }
                        }
                        Picker(l("语言", "Language"), selection: $storedLanguage) {
                            ForEach(CalendarLanguage.allCases) { value in Text(value.name).tag(value) }
                        }
                        Toggle(l("显示农历", "Show lunar dates"), isOn: $showLunar)
                        Toggle(loginItems.localizedTitle(language), isOn: Binding(get: { loginItems.isRequested }, set: { loginItems.setEnabled($0) }))
                    }.tabItem { Text(l("通用", "General")) }.tag("general")
                    Form {
                        Section(l("显示内容", "Visible information")) {
                            Toggle(l("节气", "Solar terms"), isOn: $showTerms)
                            Toggle(l("班休", "Days off & workdays"), isOn: $showHolidays)
                            Toggle(l("星座", "Zodiac"), isOn: $showZodiac)
                        }
                        Text(l("日期信息卡始终保留。", "The date info card stays available.")).font(.footnote).foregroundStyle(.secondary)
                    }.tabItem { Text(l("日期信息", "Date info")) }.tag("date")
                    Form { WeatherSettings(language: language) }.formStyle(.grouped).tabItem { Text(l("天气", "Weather")) }.tag("weather")
                    Form { LifeTimerSettings(language: language) }.tabItem { Text(l("人生计时器", "Life timer")) }.tag("life")
                    Form {
                        LabeledContent(l("产品", "Product"), value: "Moon Calendar")
                        LabeledContent(l("版本", "Version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                        Text(l("中国大陆 · 北京时间", "Mainland China · UTC+8"))
                        Text(l("设置与出生日期保存在本机，尚未启用跨设备自动同步。", "Settings and birth date stay on this device; cross-device sync is not enabled."))
                            .font(.footnote).foregroundStyle(.secondary)
                    }.tabItem { Text(l("关于", "About")) }.tag("about")
                }
            }.padding(20).frame(width: 450, height: 460)
                .tint(accent).preferredColorScheme(theme.colorScheme)
        }
        .sheet(isPresented: $showDateDetail) {
            VStack(alignment: .leading, spacing: 16) {
                HStack { Text(format(selected, language.fullPattern)).font(.headline); Spacer(); Button(l("完成", "Done")) { showDateDetail = false } }
                if showLunar { Text(language.lunar(selected, data: data, full: true)) }
                let calendar = MobileCalendar(data: data, language: language)
                if showTerms { Text(calendar.termSummary(selected)) }
                if showHolidays { Text(calendar.workdaySummary(selected)) }
                if showZodiac { Text(calendar.zodiac(selected, includeRange: true)) }
            }.padding(24).frame(width: 360).tint(accent).preferredColorScheme(theme.colorScheme)
        }
        .alert(l("无法更新登录启动设置", "Unable to update login setting"), isPresented: Binding(
            get: { loginItems.errorMessage != nil },
            set: { if !$0 { loginItems.errorMessage = nil } }
        )) {
            Button(l("好", "OK"), role: .cancel) { loginItems.errorMessage = nil }
        } message: {
            Text(loginItems.errorMessage ?? "")
        }
    }
    private func iconButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.system(size: 10, weight: .semibold)).frame(width: 24, height: 26) }
            .buttonStyle(.plain).background(theme.control, in: RoundedRectangle(cornerRadius: 7))
            .help(label).accessibilityLabel(label)
    }
    private func dayCell(_ date: Date) -> some View {
        let isSelected = data.gregorian.isDate(date, inSameDayAs: selected)
        let isToday = data.gregorian.isDateInToday(date)
        let status = showHolidays ? data.holidayStatus(date) : nil
        let term = showTerms ? data.solarTerm(date) : nil
        let festival = showHolidays ? data.festival(date) : nil
        let event = festival ?? term
        let secondary = event.map { language.dateName($0, short: true) } ?? (showLunar ? language.lunar(date, data: data) : "")
        return Button { selected = date } label: {
            VStack(spacing: 2) {
                Text("\(data.gregorian.component(.day, from: date))")
                    .font(.system(size: 16, weight: isSelected || isToday ? .semibold : .regular))
                    .foregroundStyle(isSelected ? theme.selectedText : theme.text)
                    .frame(width: 28, height: 28)
                    .background(isSelected ? accent : Color.clear, in: Circle())
                    .overlay(Circle().strokeBorder(isToday && !isSelected ? accent.opacity(0.8) : .clear, lineWidth: 1))
                    .overlay(alignment: .topTrailing) {
                        if let status {
                            Text(language == .english ? (status.tag == "休" ? "O" : "W") : status.tag).font(.system(size: 7, weight: .medium))
                                .foregroundStyle(status.tag == "休" ? accent : theme.workday)
                                .padding(2).background(theme.badge, in: RoundedRectangle(cornerRadius: 3))
                                .offset(x: 7, y: -1)
                        }
                    }
                Text(secondary).font(.system(size: 9, weight: festival != nil || term != nil ? .medium : .regular))
                    .foregroundStyle(festival != nil || term != nil ? theme.eventText : theme.secondary)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }.frame(maxWidth: .infinity).frame(height: CalendarLayout.dayHeight).contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel("\(format(date, language.fullPattern))，\(language.lunar(date, data: data, full: true))，\(event.map { language.dateName($0) } ?? secondary)，\(status.map { language.dateName($0.name) } ?? "")")
            .help("\(format(date, language.fullPattern)) · \(language.lunar(date, data: data, full: true))\(event.map { " · " + language.dateName($0) } ?? "")\(status.map { " · " + language.dateName($0.name) } ?? "")")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private struct PanelHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Keep the full calendar's intrinsic height while limiting its viewport to the screen.
private struct CalendarViewport: View {
    let panel: CalendarPanel
    let maximumHeight: CGFloat
    let resize: (NSSize) -> Void
    @State private var contentHeight: CGFloat

    init(panel: CalendarPanel, naturalHeight: CGFloat, maximumHeight: CGFloat, resize: @escaping (NSSize) -> Void) {
        self.panel = panel
        self.maximumHeight = maximumHeight
        self.resize = resize
        _contentHeight = State(initialValue: naturalHeight)
    }
    var body: some View {
        ScrollView(.vertical) {
            panel.background(GeometryReader { proxy in
                Color.clear.preference(key: PanelHeightKey.self, value: proxy.size.height)
            })
        }
        .frame(width: CalendarLayout.width, height: min(contentHeight, maximumHeight))
        .onPreferenceChange(PanelHeightKey.self) { height in
            guard height > 0, abs(height - contentHeight) > 0.5 else { return }
            contentHeight = ceil(height)
            resize(NSSize(width: CalendarLayout.width, height: min(ceil(height), maximumHeight)))
        }
    }
}

struct VisualEffect: NSViewRepresentable {
    var scheme: ColorScheme = .dark
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!
    private let popover = CalendarWindow()
    private var timer: Timer?
    private var data: CalendarData!

    func applicationDidFinishLaunching(_ notification: Notification) {
        CalendarPreferences.migrate()
        // Preserve the original local prototype's display preferences on first launch.
        let previous = UserDefaults.standard.persistentDomain(forName: "dev.calendar.menubar") ?? [:]
        for key in ["calendar.pinned", "calendar.showLunar", "calendar.showTerms", "calendar.showHolidays"] {
            if UserDefaults.standard.object(forKey: key) == nil, let value = previous[key] {
                UserDefaults.standard.set(value, forKey: key)
            }
        }
        do { data = try CalendarData(resources: Bundle.main.resourceURL!) }
        catch {
            let alert = NSAlert(); alert.messageText = CalendarLanguage.current.text("无法加载日期数据", "Unable to load date data"); alert.informativeText = error.localizedDescription
            alert.runModal(); NSApp.terminate(nil); return
        }
        NSApp.setActivationPolicy(.accessory)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(toggle)
        updateIcon()
        NotificationCenter.default.addObserver(self, selector: #selector(preferencesChanged), name: UserDefaults.didChangeNotification, object: nil)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateIcon() }
        }
        if CommandLine.arguments.contains("--login-item-status") {
            let settings = LoginItemSettings()
            print("LOGIN_ITEM status=\(settings.status.rawValue) requested=\(settings.isRequested) needsApproval=\(settings.needsApproval)")
            exit(0)
        }
        if CommandLine.arguments.contains("--check-icons") {
            let image = item.button?.image
            let hasRetina = image?.representations.contains { $0.pixelsWide == 40 } == true
            let hasAppIcon = Bundle.main.url(forResource: "Calendar", withExtension: "icns") != nil
            let valid = image?.isTemplate == true && hasRetina && hasAppIcon
            print("ICONS \(valid ? "PASS" : "FAIL") template=\(image?.isTemplate == true) retina=\(hasRetina) app=\(hasAppIcon)")
            exit(valid ? 0 : 1)
        }
        if CommandLine.arguments.contains("--snapshot") { snapshot(); return }
        if CommandLine.arguments.contains("--check-languages") {
            let previous = UserDefaults.standard.object(forKey: "calendar.language")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
                toggle()
                popover.behavior = .applicationDefined
                checkLanguage(0, restoring: previous)
            }
            return
        }
        if CommandLine.arguments.contains("--check-themes") {
            let previousTheme = UserDefaults.standard.object(forKey: "calendar.theme")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
                toggle()
                popover.behavior = .applicationDefined
                checkTheme(0, restoring: previousTheme)
            }
            return
        }
        if CommandLine.arguments.contains("--check-layout") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
                toggle()
                popover.behavior = .applicationDefined
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [self] in
                guard let view = popover.contentViewController?.view, let window = view.window else {
                    print("LAYOUT FAIL: missing window"); exit(1)
                }
                let screen = window.screen!.visibleFrame
                let contentRect = window.convertToScreen(view.convert(view.bounds, to: nil))
                // The arrowless panel and all content must remain on screen.
                let fits = screen.insetBy(dx: -1, dy: -1).contains(contentRect)
                    && window.screen!.frame.contains(window.frame)
                let matches = abs(popover.contentSize.width - view.bounds.width) < 1 && abs(popover.contentSize.height - view.bounds.height) < 1
                print("LAYOUT \(fits && matches ? "PASS" : "FAIL") popover=\(popover.contentSize) host=\(view.bounds.size) content=\(contentRect) screen=\(screen)")
                if let path = self.argument(after: "--layout-image"),
                   let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
                }
                exit(fits && matches ? 0 : 1)
            }
            return
        }
        if CommandLine.arguments.contains("--show") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in toggle() }
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !popover.isShown { toggle() }
        return false
    }
    @objc private func preferencesChanged() { updateIcon() }
    private func updateIcon() {
        let image = NSImage(named: NSImage.Name("MenuBarIconTemplate"))
            ?? NSImage(systemSymbolName: "calendar", accessibilityDescription: "Moon Calendar")
        image?.isTemplate = true
        image?.size = NSSize(width: 20, height: 20)
        image?.accessibilityDescription = "Moon Calendar"
        item.button?.image = image
        item.button?.title = " \(data.gregorian.component(.day, from: Date()))"
        item.button?.toolTip = CalendarLanguage.current.text("Moon Calendar · 点击查看月份与农历", "Moon Calendar · Click for month and lunar dates")
    }
    private func argument(after name: String) -> String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    @objc private func toggle() {
        if popover.isShown { popover.performClose(nil); return }
        guard let button = item.button else { return }
        popover.behavior = UserDefaults.standard.bool(forKey: "calendar.pinned") ? .applicationDefined : .transient
        let overrideTheme = argument(after: "--theme").flatMap(CalendarTheme.init(rawValue:))
        let theme = overrideTheme ?? CalendarTheme(rawValue: UserDefaults.standard.string(forKey: "calendar.theme") ?? "") ?? .fresh
        popover.apply(theme: theme)
        let initial = argument(after: "--layout-date").map { data.parse($0) } ?? Date()
        let panel = CalendarPanel(data: data, initial: initial, initiallyShowSources: CommandLine.arguments.contains("--layout-sources"), themeOverride: overrideTheme, setTheme: { [weak self] theme in
            self?.popover.apply(theme: theme)
        }) { [weak self] pinned in
            self?.popover.behavior = pinned ? .applicationDefined : .transient
        }
        let naturalSize = NSHostingView(rootView: panel).fittingSize
        // Resolve the full content size before positioning the panel on screen.
        let visibleFrame = button.window?.screen?.visibleFrame ?? NSScreen.main!.visibleFrame
        let screenLimit = max(1, visibleFrame.height - 40)
        let requestedLimit = argument(after: "--layout-height").flatMap { Double($0) }.map { CGFloat($0) } ?? screenLimit
        let maximumHeight = min(screenLimit, max(1, requestedLimit))
        let viewport = CalendarViewport(panel: panel, naturalHeight: naturalSize.height, maximumHeight: maximumHeight) { [weak self] size in
            self?.popover.contentSize = size
        }
        let controller = NSHostingController(rootView: viewport)
        controller.sizingOptions = [.preferredContentSize]
        let size = NSSize(width: CalendarLayout.width, height: min(naturalSize.height, maximumHeight))
        controller.preferredContentSize = size
        popover.contentViewController = controller
        popover.contentSize = size
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }
    private func snapshot() {
        let theme = argument(after: "--theme").flatMap(CalendarTheme.init(rawValue:))
        let view = NSHostingView(rootView: CalendarPanel(data: data, initial: data.date(2026, 10, 19), themeOverride: theme, setPinned: { _ in }))
        view.appearance = theme?.appearance ?? popover.appearance
        let size = view.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = view
        window.orderFront(nil)
        view.layoutSubtreeIfNeeded()
        let delay = min(30, max(0, Double(argument(after: "--snapshot-delay") ?? "0") ?? 0))
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { NSApp.terminate(nil); return }
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let args = CommandLine.arguments
            let path = args.firstIndex(of: "--snapshot").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } ?? "/tmp/calendar-preview.png"
            do {
                try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
                print("Rendered native view: \(Int(size.width))×\(Int(size.height)) pt")
            } catch { fputs("Snapshot failed: \(error)\n", stderr) }
            NSApp.terminate(nil)
        }
    }

    private func checkLanguage(_ index: Int, restoring previous: Any?) {
        guard index < CalendarLanguage.allCases.count else {
            UserDefaults.standard.set(previous, forKey: "calendar.language")
            print("LANGUAGES PASS: live switching and reopen; original preference restored")
            exit(0)
        }
        let language = CalendarLanguage.allCases[index]
        UserDefaults.standard.set(language.rawValue, forKey: "calendar.language")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [self] in
            guard CalendarLanguage.current == language,
                  item.button?.toolTip == language.text("Moon Calendar · 点击查看月份与农历", "Moon Calendar · Click for month and lunar dates"),
                  let view = popover.contentViewController?.view,
                  abs(view.bounds.height - popover.contentSize.height) < 1 else {
                UserDefaults.standard.set(previous, forKey: "calendar.language")
                print("LANGUAGES FAIL: \(language.rawValue)"); exit(1)
            }
            if let folder = argument(after: "--language-previews") {
                do {
                    let destination = URL(fileURLWithPath: folder)
                    try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
                    guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw CocoaError(.fileWriteUnknown) }
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent("\(language.rawValue).png"))
                } catch {
                    UserDefaults.standard.set(previous, forKey: "calendar.language")
                    print("LANGUAGES FAIL: \(error)"); exit(1)
                }
            }
            popover.performClose(nil)
            toggle()
            popover.behavior = .applicationDefined
            guard CalendarLanguage.current == language else {
                UserDefaults.standard.set(previous, forKey: "calendar.language")
                print("LANGUAGES FAIL: reopen"); exit(1)
            }
            print("LANGUAGE PASS: \(language.rawValue)")
            checkLanguage(index + 1, restoring: previous)
        }
    }
    private func checkTheme(_ index: Int, restoring previous: Any?) {
        guard index < CalendarTheme.allCases.count else {
            UserDefaults.standard.set(previous, forKey: "calendar.theme")
            print("THEMES PASS: live switching, persisted selection and reopen")
            exit(0)
        }
        let theme = CalendarTheme.allCases[index]
        UserDefaults.standard.set(theme.rawValue, forKey: "calendar.theme")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in
            guard popover.appearance?.name == theme.appearance.name,
                  let view = popover.contentViewController?.view,
                  abs(view.bounds.height - popover.contentSize.height) < 1 else {
                UserDefaults.standard.set(previous, forKey: "calendar.theme")
                print("THEMES FAIL: live switch \(theme.rawValue)"); exit(1)
            }
            if let folder = argument(after: "--theme-previews") {
                do {
                    let destination = URL(fileURLWithPath: folder)
                    try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
                    guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw CocoaError(.fileWriteUnknown) }
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent("\(theme.rawValue).png"))
                } catch {
                    UserDefaults.standard.set(previous, forKey: "calendar.theme")
                    print("THEMES FAIL: \(error)"); exit(1)
                }
            }
            popover.performClose(nil)
            toggle()
            popover.behavior = .applicationDefined
            guard popover.appearance?.name == theme.appearance.name,
                  UserDefaults.standard.string(forKey: "calendar.theme") == theme.rawValue else {
                UserDefaults.standard.set(previous, forKey: "calendar.theme")
                print("THEMES FAIL: reopen \(theme.rawValue)"); exit(1)
            }
            print("THEME PASS: \(theme.rawValue)")
            checkTheme(index + 1, restoring: previous)
        }
    }
}

@main
struct CalendarMain {
    @MainActor static func main() {
        let delegate = AppDelegate()
        NSApplication.shared.delegate = delegate
        NSApplication.shared.run()
        withExtendedLifetime(delegate) {}
    }
}
