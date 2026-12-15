import Foundation

struct WeatherCity: Codable, Identifiable, Equatable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    var country: String? = nil
    var admin1: String? = nil
    var subtitle: String { [admin1, country].compactMap { $0 }.filter { $0 != name }.joined(separator: " · ") }
    var key: String { "\(latitude),\(longitude)" }
    var encoded: String { (try? JSONEncoder().encode(self).base64EncodedString()) ?? "" }
    static func decode(_ value: String) -> WeatherCity? {
        guard let data = Data(base64Encoded: value) ?? value.data(using: .utf8), let city = try? JSONDecoder().decode(Self.self, from: data),
              (-90...90).contains(city.latitude), (-180...180).contains(city.longitude) else { return nil }
        return city
    }
}

struct WeatherReport: Codable, Equatable {
    struct Current: Codable, Equatable {
        let time: Double
        let temperature_2m: Double?
        let weather_code: Int?
        let is_day: Int?
    }
    struct Daily: Codable, Equatable {
        let temperature_2m_max: [Double?]
        let temperature_2m_min: [Double?]
    }
    struct Hourly: Codable, Equatable {
        let time: [Double]
        let temperature_2m: [Double?]
        let weather_code: [Int?]
        let is_day: [Int?]
    }
    let current: Current
    let daily: Daily
    let hourly: Hourly
    let utc_offset_seconds: Int
    var zone: TimeZone { TimeZone(secondsFromGMT: utc_offset_seconds) ?? TimeZone(secondsFromGMT: 0)! }
    func nextHours(now: Date) -> [Int] {
        Array(hourly.time.indices.filter { hourly.time[$0] > now.timeIntervalSince1970 }.prefix(4))
    }
    static func temperature(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return "\(Int(value.rounded()))°"
    }
}

struct WeatherCache: Codable {
    let cityKey: String
    let fetchedAt: Date
    let report: WeatherReport
    func isFresh(city: WeatherCity, now: Date = Date()) -> Bool {
        cityKey == city.key && (0..<1800).contains(now.timeIntervalSince(fetchedAt))
    }
}

enum WeatherCondition {
    static func label(_ code: Int?, language: CalendarLanguage) -> String {
        let names: (String, String)
        switch code {
        case 0: names = ("晴", "Clear")
        case 1, 2: names = ("多云", "Partly cloudy")
        case 3: names = ("阴", "Overcast")
        case 45, 48: names = ("雾", "Fog")
        case 51, 53, 55, 56, 57: names = ("毛毛雨", "Drizzle")
        case 61, 63, 65, 66, 67: names = ("雨", "Rain")
        case 71, 73, 75, 77: names = ("雪", "Snow")
        case 80, 81, 82: names = ("阵雨", "Rain showers")
        case 85, 86: names = ("阵雪", "Snow showers")
        case 95, 96, 99: names = ("雷雨", "Thunderstorm")
        default: names = ("天气未知", "Unknown conditions")
        }
        return language.text(names.0, names.1)
    }
    static func symbol(_ code: Int?, day: Int?) -> String {
        switch code {
        case 0: return day == 0 ? "moon.stars" : "sun.max"
        case 1, 2: return day == 0 ? "cloud.moon" : "cloud.sun"
        case 3: return "cloud"
        case 45, 48: return "cloud.fog"
        case 51, 53, 55, 56, 57: return "cloud.drizzle"
        case 61, 63, 65, 66, 67, 80, 81, 82: return "cloud.rain"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow"
        case 95, 96, 99: return "cloud.bolt.rain"
        default: return "questionmark"
        }
    }
}

enum CalendarWeatherAPI {
    private struct CityResponse: Decodable { let results: [WeatherCity]? }
    static func searchURL(_ query: String, language: CalendarLanguage) -> URL {
        url("https://geocoding-api.open-meteo.com/v1/search", ["name": query, "count": "8", "language": language == .english ? "en" : "zh", "format": "json"])
    }
    static func forecastURL(_ city: WeatherCity) -> URL {
        url("https://api.open-meteo.com/v1/forecast", ["latitude": String(city.latitude), "longitude": String(city.longitude),
            "current": "temperature_2m,weather_code,is_day", "daily": "temperature_2m_max,temperature_2m_min",
            "hourly": "temperature_2m,weather_code,is_day", "forecast_days": "2", "timezone": "auto", "timeformat": "unixtime"])
    }
    private static func url(_ endpoint: String, _ parameters: [String: String]) -> URL {
        var components = URLComponents(string: endpoint)!
        components.queryItems = parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        return components.url!
    }
    private static func request<T: Decodable>(_ url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.timeoutInterval = 18
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }
    static func cities(_ query: String, language: CalendarLanguage) async throws -> [WeatherCity] {
        let response: CityResponse = try await request(searchURL(query, language: language))
        return (response.results ?? []).filter { (-90...90).contains($0.latitude) && (-180...180).contains($0.longitude) }
    }
    static func forecast(_ city: WeatherCity) async throws -> WeatherReport {
        try await request(forecastURL(city))
    }
}
