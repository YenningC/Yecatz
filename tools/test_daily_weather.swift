import Foundation

@main struct DailyWeatherTests {
    static func main() {
        let format = ISO8601DateFormatter()
        let sunrise = format.date(from:"2026-06-01T00:30:00Z")!
        let sunset = format.date(from:"2026-06-01T13:20:00Z")!
        let now = format.date(from:"2026-06-01T03:00:00Z")!
        func sample(_ code: Int = 0, _ temperature: Double = 12, south: Bool = false) -> DressingWeather {
            DressingWeather(cityKey:"test", observed: now, timezone:"Asia/Shanghai", southern:south,
                            code:code, celsius:temperature, daylight:[.init(sunrise:sunrise, sunset:sunset)], observedDay:true)
        }
        assert(sample().look(at:sunrise).backdrop == "sun")
        assert(sample().look(at:sunset).backdrop == "moon")
        assert(sample().look(at:now).pin == "lemon")
        assert(sample(south:true).look(at:now).pin == "frost")
        assert(sample(63).look(at:now).pin == "drop")
        assert(sample(95).look(at:now).backdrop == "storm")
        assert(sample(86).look(at:now).pin == "frost")
        assert(sample(45).look(at:now).backdrop == "fog")
        assert(sample(3).look(at:now).backdrop == "cloud")
        assert(sample(0,8).look(at:now).neck == "scarf-charcoal")
        assert(sample(0,16).look(at:now).coat == "waistcoat")
        assert(sample(0,23).look(at:now).coat == nil)
        print("Weather outfits, seasons, WMO priorities, local sunrise/sunset and temperatures passed.")
    }
}
