import Foundation
import CoreLocation

actor NominatimService {
    private let session: URLSession
    private var nextRequest = ContinuousClock.now

    init(session: URLSession = .shared) {
        self.session = session
    }

    private struct ResultItem: Codable {
        let display_name: String
        let name: String?
        let lat: String
        let lon: String
    }

    func search(_ query: String) async throws -> [Place] {
        var url = URLComponents(string: "https://nominatim.openstreetmap.org/search")!
        url.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "format", value: "jsonv2"),
            URLQueryItem(name: "accept-language", value: "fr"),
            URLQueryItem(name: "limit", value: "8")
        ]
        guard let endpoint = url.url else { throw URLError(.badURL) }
        var request = URLRequest(url: endpoint, timeoutInterval: 15)
        request.setValue("ClimatSolaire/1.0 (fr.houssamwail.ClimatSolaire, Universite Orleans)", forHTTPHeaderField: "User-Agent")

        // Nominatim autorise au maximum une requête par seconde.
        while ContinuousClock.now < nextRequest {
            try await Task.sleep(until: nextRequest, clock: .continuous)
        }
        try Task.checkCancellation()
        nextRequest = .now + .seconds(1)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([ResultItem].self, from: data).map { item in
            guard let lat = Double(item.lat), let lon = Double(item.lon),
                  (-90...90).contains(lat), (-180...180).contains(lon) else {
                throw URLError(.cannotParseResponse)
            }
            return Place(coordinate: .init(latitude: lat, longitude: lon), label: item.display_name, shortName: item.name)
        }
    }
}
