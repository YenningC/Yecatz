import Foundation

struct WeatherLook: Equatable {
    let backdrop: String
    let pin: String
    let neck: String?
    let coat: String?
}

struct DressingWeather: Codable {
    let cityKey: String
    let observed: Date
    let timezone: String
    let southern: Bool
    let code: Int
    let celsius: Double
    struct Daylight: Codable {
        let sunrise: Date
        let sunset: Date
    }
    let daylight: [Daylight]
    let observedDay: Bool

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timezone) ?? .current
        return calendar
    }

    func look(at now: Date) -> WeatherLook {
        let month = calendar.component(.month, from: now)
        let season = ((month % 12) / 3 + (southern ? 2 : 0)) % 4
        var pin = ["frost", "leaf", "lemon", "maple"][season]
        let backdrop: String
        switch code {
        case 95...99: backdrop = "storm"; pin = "drop"
        case 71...77, 85, 86: backdrop = "snow"; pin = "frost"
        case 51...67, 80...82: backdrop = "rain"; pin = "drop"
        case 45, 48: backdrop = "fog"
        case 2, 3: backdrop = "cloud"
        default:
            if let day = daylight.first(where: { calendar.isDate($0.sunrise, inSameDayAs: now) }) {
                backdrop = (day.sunrise..<day.sunset).contains(now) ? "sun" : "moon"
            } else {
                backdrop = observedDay ? "sun" : "moon"
            }
        }
        return WeatherLook(backdrop: backdrop, pin: pin, neck: celsius <= 8 ? "scarf-charcoal" : nil,
                           coat: celsius > 8 && celsius <= 16 ? "waistcoat" : nil)
    }
}

extension WeatherService {
    private struct ApproximatePlace: Decodable {
        let success: Bool
        let city: String?
        let latitude: Double?
        let longitude: Double?
    }
    private struct Conditions: Decodable {
        struct Current: Decodable { let time: Double; let weather_code: Int; let temperature_2m: Double; let is_day: Int }
        struct Daily: Decodable { let sunrise: [Double?]; let sunset: [Double?] }
        let current: Current
        let timezone: String
        let daily: Daily
    }

    func dressingWeather(city: String) async throws -> DressingWeather {
        let location: Place
        if city.isEmpty {
            let estimate: ApproximatePlace = try await fetch("https://ipwho.is/", [
                .init(name: "fields", value: "success,city,latitude,longitude")])
            guard estimate.success, let latitude = estimate.latitude, let longitude = estimate.longitude,
                  (-90...90).contains(latitude), (-180...180).contains(longitude) else { throw Failure.unavailable }
            location = Place(name: estimate.city ?? "", latitude: latitude, longitude: longitude)
        } else {
            location = try await place(named: city)
        }
        let value: Conditions = try await fetch("https://api.open-meteo.com/v1/forecast", [
            .init(name: "latitude", value: String(location.latitude)), .init(name: "longitude", value: String(location.longitude)),
            .init(name: "current", value: "temperature_2m,weather_code,is_day"), .init(name: "daily", value: "sunrise,sunset"),
            .init(name: "forecast_days", value: "3"), .init(name: "timeformat", value: "unixtime"), .init(name: "timezone", value: "auto")])
        let daylight = zip(value.daily.sunrise, value.daily.sunset).compactMap { rise, set -> DressingWeather.Daylight? in
            guard let rise, let set, rise < set else { return nil }
            return .init(sunrise: Date(timeIntervalSince1970: rise), sunset: Date(timeIntervalSince1970: set))
        }
        return DressingWeather(cityKey: city, observed: Date(timeIntervalSince1970: value.current.time), timezone: value.timezone,
                               southern: location.latitude < 0, code: value.current.weather_code, celsius: value.current.temperature_2m,
                               daylight: daylight,
                               observedDay: value.current.is_day == 1)
    }
}

@MainActor
final class DailyWeather {
    private let defaults = UserDefaults.standard
    private var cache: DressingWeather?
    private var task: Task<Void, Never>?
    private var requestedCity: String?
    private var lastAttempt = Date.distantPast
    var onLook: ((WeatherLook?) -> Void)?
    var enabled: Bool { !defaults.bool(forKey: "weather.look.disabled") }
    var city: String { defaults.string(forKey: "weather.city") ?? "" }

    init() {
        if let data = defaults.data(forKey: "weather.look.cache") {
            cache = try? JSONDecoder().decode(DressingWeather.self, from: data)
        }
    }

    func refresh() {
        let location = city
        if !enabled || requestedCity != location {
            task?.cancel()
            task = nil
            requestedCity = enabled ? location : nil
            lastAttempt = .distantPast
        }
        guard enabled else { onLook?(nil); return }
        let now = Date()
        let snapshot = cache.flatMap { value -> DressingWeather? in
            let age = now.timeIntervalSince(value.observed)
            return value.cityKey == location && (-3600...172800).contains(age) ? value : nil
        }
        onLook?(snapshot?.look(at: now))
        if let snapshot, snapshot.calendar.isDate(now, inSameDayAs: snapshot.observed) { return }
        guard task == nil, now.timeIntervalSince(lastAttempt) >= 3600 else { return }
        lastAttempt = now
        task = Task { [weak self] in
            let result = try? await WeatherService().dressingWeather(city: location)
            guard let self, !Task.isCancelled else { return }
            self.task = nil
            guard let result, self.enabled, self.city == location else { return }
            self.cache = result
            if let data = try? JSONEncoder().encode(result) { self.defaults.set(data, forKey: "weather.look.cache") }
            self.onLook?(result.look(at: Date()))
        }
    }
}
