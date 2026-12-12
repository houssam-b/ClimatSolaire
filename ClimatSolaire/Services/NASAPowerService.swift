import Foundation
import CoreLocation

struct NASAPowerService {
    // Les tests remplacent cet appel par la lecture d'une réponse enregistrée.
    typealias Fetch = (URL) async throws -> (Data, URLResponse)
    private let fetch: Fetch

    init(fetch: @escaping Fetch = { try await URLSession.shared.data(from: $0) }) {
        self.fetch = fetch
    }

    func annualTemperatures(at coordinate: CLLocationCoordinate2D,
                            asOf date: Date = Date()) async throws -> [AnnualTemperature] {
        let lastYear = Calendar(identifier: .gregorian).component(.year, from: date) - 1
        guard lastYear >= 1981, CLLocationCoordinate2DIsValid(coordinate) else {
            throw URLError(.badURL)
        }
        let years = 1981...lastYear
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "power.larc.nasa.gov"
        endpoint.path = "/api/temporal/monthly/point"
        endpoint.queryItems = [
            URLQueryItem(name: "parameters", value: "T2M"),
            URLQueryItem(name: "community", value: "RE"),
            URLQueryItem(name: "longitude", value: String(coordinate.longitude)),
            URLQueryItem(name: "latitude", value: String(coordinate.latitude)),
            URLQueryItem(name: "start", value: String(years.lowerBound)),
            URLQueryItem(name: "end", value: String(years.upperBound)),
            URLQueryItem(name: "format", value: "JSON")
        ]
        guard let url = endpoint.url else { throw URLError(.badURL) }
        let (data, response) = try await fetch(url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let climate = try JSONDecoder().decode(ClimateData.self, from: data)
        return try climate.annualTemperatures(in: years)
    }
}
