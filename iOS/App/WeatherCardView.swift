import SwiftUI

@MainActor final class WeatherCardModel: ObservableObject {
    @Published private(set) var cache: WeatherCache?
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    private var cityKey = ""
    private var requestID = UUID()
    private var lastAttempt: Date = .distantPast

    func load(city: WeatherCity?, force: Bool = false) async {
        guard let city else { requestID = UUID(); cityKey = ""; cache = nil; failed = false; loading = false; return }
        if cityKey != city.key {
            cityKey = city.key
            requestID = UUID()
            loading = false
            failed = false
            lastAttempt = .distantPast
            cache = UserDefaults.standard.data(forKey: "weather.cache")
                .flatMap { try? JSONDecoder().decode(WeatherCache.self, from: $0) }
            if cache?.cityKey != city.key { cache = nil }
        }
        guard !loading else { return }
        if !force {
            if cache?.isFresh(city: city) == true { return }
            if Date().timeIntervalSince(lastAttempt) < 300 { return }
        }
        let id = UUID()
        requestID = id
        loading = true
        lastAttempt = Date()
        defer { if requestID == id { loading = false } }
        do {
            let report = try await CalendarWeatherAPI.forecast(city)
            try Task.checkCancellation()
            guard requestID == id else { return }
            let value = WeatherCache(cityKey: city.key, fetchedAt: Date(), report: report)
            cache = value
            failed = false
            if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: "weather.cache") }
        } catch {
            guard requestID == id else { return }
            if Task.isCancelled { lastAttempt = .distantPast; return }
            failed = true
        }
    }
}

struct WeatherCard: View {
    let language: CalendarLanguage
    let palette: MobilePalette
    let configure: () -> Void
    @AppStorage("weather.city") private var cityValue = ""
    @StateObject private var model = WeatherCardModel()
    @Environment(\.scenePhase) private var scenePhase
    private var city: WeatherCity? { WeatherCity.decode(cityValue) }
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PhoneCardHeader(title: text("天气 · 现在", "Weather · Now"), icon: "slider.horizontal.3", palette: palette,
                            action: configure, actionLabel: text("天气设置", "Weather settings"), actionID: "weather-settings")
            VStack(spacing: 6) {
                if city == nil {
                    Button(action: configure) {
                        VStack(spacing: 8) {
                            Image(systemName: "cloud.sun").font(.title2).foregroundStyle(palette.accent)
                            Text(text("选择天气城市", "Choose a weather city")).font(.subheadline)
                        }.frame(maxWidth: .infinity, minHeight: 90)
                    }.buttonStyle(.plain).accessibilityIdentifier("weather-choose-city")
                } else if let cache = model.cache, cache.cityKey == city?.key {
                    forecast(cache)
                } else {
                    VStack(spacing: 8) {
                        Text(city?.name ?? "").font(.subheadline)
                        if model.loading { ProgressView().controlSize(.small) }
                        Text(model.failed ? text("暂时无法获取天气", "Weather is unavailable") : text("正在获取天气…", "Loading weather…"))
                            .font(.caption).foregroundStyle(palette.secondary)
                        if model.failed { Button(text("重试", "Retry")) { refresh() }.buttonStyle(.plain) }
                    }.frame(maxWidth: .infinity, minHeight: 90)
                }
                HStack {
                    Link("Open-Meteo", destination: URL(string: "https://open-meteo.com/")!)
                        .foregroundStyle(palette.secondary)
                    Spacer(minLength: 4)
                    if let cache = model.cache, cache.cityKey == city?.key {
                        Text((model.failed || Date().timeIntervalSince(cache.fetchedAt) > 3600 ? text("缓存 · ", "Cached · ") : "") + clock(cache.fetchedAt, zone: cache.report.zone))
                    }
                    if city != nil {
                        Button(action: refresh) { Image(systemName: "arrow.clockwise").frame(width: 22, height: 16).contentShape(Rectangle()) }
                            .buttonStyle(.plain).disabled(model.loading)
                            .accessibilityLabel(text("刷新天气", "Refresh weather"))
                    }
                }.font(.system(size: 9)).foregroundStyle(palette.secondary)
            }.frame(minHeight: 112)
        }
        .modifier(PhoneCardSurface(palette: palette))
        .task(id: cityValue) {
            await model.load(city: city)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
                if scenePhase == .active { await model.load(city: city) }
            }
        }
    }
    private func refresh() { Task { await model.load(city: city, force: true) } }
    private func clock(_ date: Date, zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.timeZone = zone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    private func forecast(_ cache: WeatherCache) -> some View {
        let report = cache.report
        return VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text(WeatherReport.temperature(report.current.temperature_2m))
                    .font(.system(size: 36, weight: .medium, design: .rounded)).monospacedDigit()
                    .accessibilityIdentifier("weather-temperature")
                VStack(alignment: .leading, spacing: 3) {
                    Text(city?.name ?? "").font(.subheadline.weight(.medium)).lineLimit(1)
                    Text(WeatherCondition.label(report.current.weather_code, language: language)).font(.caption).foregroundStyle(palette.secondary)
                }
                Spacer(minLength: 2)
                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: WeatherCondition.symbol(report.current.weather_code, day: report.current.is_day))
                        .font(.system(size: 23, weight: .light)).foregroundStyle(palette.accent)
                    Text(WeatherReport.temperature(report.daily.temperature_2m_max.first ?? nil) + " / " + WeatherReport.temperature(report.daily.temperature_2m_min.first ?? nil))
                        .font(.system(size: 10)).foregroundStyle(palette.secondary)
                        .accessibilityLabel(text("最高与最低温度", "High and low temperatures"))
                }
            }
            HStack(spacing: 0) {
                ForEach(report.nextHours(now: Date()), id: \.self) { index in
                    HStack(spacing: 4) {
                        Text(clock(Date(timeIntervalSince1970: report.hourly.time[index]), zone: report.zone)).foregroundStyle(palette.secondary)
                        if report.hourly.weather_code.indices.contains(index), report.hourly.is_day.indices.contains(index) {
                            Image(systemName: WeatherCondition.symbol(report.hourly.weather_code[index], day: report.hourly.is_day[index])).foregroundStyle(palette.accent)
                        }
                        Text(WeatherReport.temperature(report.hourly.temperature_2m.indices.contains(index) ? report.hourly.temperature_2m[index] : nil))
                    }.font(.system(size: 9)).frame(maxWidth: .infinity)
                }
            }.frame(minHeight: 24)
        }
    }
}

struct WeatherSettings: View {
    let language: CalendarLanguage
    @AppStorage("weather.show") private var enabled = true
    @AppStorage("weather.city") private var cityValue = ""
    @State private var query = ""
    @State private var results: [WeatherCity] = []
    @State private var searching = false
    @State private var searched = false
    @State private var failed = false
    @State private var retry = 0
    private var city: WeatherCity? { WeatherCity.decode(cityValue) }
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        Section {
            Toggle(text("显示天气卡", "Show weather card"), isOn: $enabled).accessibilityIdentifier("weather-show-toggle")
        }
        Section(text("城市", "City")) {
            if let city {
                LabeledContent(text("当前城市", "Selected city"), value: city.name)
                Text(city.subtitle).font(.caption).foregroundStyle(.secondary)
            }
            TextField(text("搜索城市，如上海或 Shanghai", "Search a city, e.g. Shanghai"), text: $query)
                .textFieldStyle(.roundedBorder).accessibilityIdentifier("weather-city-search")
                .task(id: query + "|\(retry)|" + language.rawValue) { await search() }
            if searching { ProgressView().controlSize(.small) }
            ForEach(results) { result in
                Button {
                    cityValue = result.encoded
                    enabled = true
                    query = ""
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(result.name)
                        Text(result.subtitle).font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("weather-city-\(result.id)")
            }
            if failed {
                Text(text("搜索失败，请检查网络后重试。", "Search failed. Check your connection and retry.")).font(.caption).foregroundStyle(.secondary)
                Button(text("重试", "Retry")) { retry += 1 }
            } else if searched && !searching && results.isEmpty {
                Text(text("未找到城市，可尝试拼音或英文名。", "No cities found. Try an English name.")).font(.caption).foregroundStyle(.secondary)
            }
        }
        Section {
            Text(text("手动选定城市，不读取设备定位。仅向服务商发送搜索词或所选城市坐标；设置保存在本机。", "Choose a city manually. Device location is not accessed. Only search text or selected city coordinates are sent to the provider. Settings stay on this device."))
            Text(text("天气显示当前状况，不随日历选中日期变化。每30分钟更新；离线时显示缓存与更新时间。", "Weather shows current conditions independently of the selected calendar date. Updates every 30 minutes; offline data is marked as cached."))
            Link(text("天气：Open-Meteo · 城市：GeoNames", "Weather: Open-Meteo · Cities: GeoNames"), destination: URL(string: "https://open-meteo.com/en/docs/geocoding-api")!)
        }.font(.footnote).foregroundStyle(.secondary)
    }
    private func search() async {
        results = []; failed = false; searched = false; searching = false
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.count >= 2 else { return }
        do {
            try await Task.sleep(for: .milliseconds(400))
            searching = true
            let values = try await CalendarWeatherAPI.cities(term, language: language)
            try Task.checkCancellation()
            results = values; searched = true; searching = false
        } catch {
            guard !Task.isCancelled else { return }
            failed = true; searching = false
        }
    }
}
