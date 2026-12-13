import Foundation
import CoreLocation

struct PowerResult<Value> {
    let value: Value
    let fromCache: Bool
}

struct NASAPowerService {
    typealias Fetch = (URL) async throws -> (Data, URLResponse)
    private let fetch: Fetch
    private let cache = NSCache<NSURL, NSData>()
    static let shared = NASAPowerService()

    init(fetch: @escaping Fetch = { url in
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        return try await URLSession.shared.data(for: request)
    }) {
        self.fetch = fetch
        cache.countLimit = 50
    }

    func annualTemperatures(at coordinate: CLLocationCoordinate2D,
                            asOf date: Date = Date()) async throws -> [AnnualTemperature] {
        try await climate(at: coordinate, asOf: date).value
    }

    func climate(at coordinate: CLLocationCoordinate2D,
                 asOf date: Date = Date()) async throws -> PowerResult<[AnnualTemperature]> {
        let last = Calendar(identifier: .gregorian).component(.year, from: date) - 1
        guard last >= 1981 else { throw URLError(.badURL) }
        let years = 1981...last
        return try await monthly("T2M", at: coordinate, years: years) { data in
            let climate = try JSONDecoder().decode(ClimateData.self, from: data)
            return try climate.annualTemperatures(in: years)
        }
    }

    // L'URL distingue le lieu, le paramètre et les années demandées.
    func monthly<Value>(_ parameter: String, at coordinate: CLLocationCoordinate2D,
                        years: ClosedRange<Int>, decode: (Data) throws -> Value) async throws -> PowerResult<Value> {
        guard CLLocationCoordinate2DIsValid(coordinate) else { throw URLError(.badURL) }
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "power.larc.nasa.gov"
        endpoint.path = "/api/temporal/monthly/point"
        endpoint.queryItems = [
            URLQueryItem(name: "parameters", value: parameter),
            URLQueryItem(name: "community", value: "RE"),
            URLQueryItem(name: "longitude", value: String(coordinate.longitude)),
            URLQueryItem(name: "latitude", value: String(coordinate.latitude)),
            URLQueryItem(name: "start", value: String(years.lowerBound)),
            URLQueryItem(name: "end", value: String(years.upperBound)),
            URLQueryItem(name: "format", value: "JSON")
        ]
        guard let url = endpoint.url else { throw URLError(.badURL) }
        if let saved = cache.object(forKey: url as NSURL) {
            return PowerResult(value: try decode(saved as Data), fromCache: true)
        }
        let (data, response) = try await fetch(url)
        try Task.checkCancellation()
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let value = try decode(data)
        cache.setObject(data as NSData, forKey: url as NSURL)
        return PowerResult(value: value, fromCache: false)
    }
}

extension NASAPowerService {
    func solar(at coordinate: CLLocationCoordinate2D,
               asOf date: Date = Date()) async throws -> PowerResult<SolarResource> {
        let last = Calendar(identifier: .gregorian).component(.year, from: date) - 1
        let years = (last - 9)...last
        return try await monthly("ALLSKY_SFC_SW_DWN", at: coordinate, years: years) { data in
            let solar = try JSONDecoder().decode(SolarData.self, from: data)
            return SolarResource(years: years, monthlyIrradiation: try solar.irradiation(in: years))
        }
    }
}
