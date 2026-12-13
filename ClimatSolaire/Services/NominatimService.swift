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

// Ajout pour les favoris : retrouver la ville (et son identifiant OpenStreetMap unique) d'un point.
struct City: Equatable {
    let osmID: String   // ex. "relation/76469" pour Marseille
    let name: String
}

extension NominatimService {
    private struct ReverseItem: Decodable {
        let osm_type: String?
        let osm_id: Int?
        let name: String?
        let display_name: String?
        let error: String?
    }

    func city(at coordinate: CLLocationCoordinate2D) async throws -> City {
        var url = URLComponents(string: "https://nominatim.openstreetmap.org/reverse")!
        url.queryItems = [
            URLQueryItem(name: "lat", value: String(coordinate.latitude)),
            URLQueryItem(name: "lon", value: String(coordinate.longitude)),
            URLQueryItem(name: "format", value: "jsonv2"),
            URLQueryItem(name: "zoom", value: "10"),          // 10 = niveau de la ville
            URLQueryItem(name: "accept-language", value: "fr")
        ]
        guard let endpoint = url.url else { throw URLError(.badURL) }
        var request = URLRequest(url: endpoint, timeoutInterval: 15)
        request.setValue("ClimatSolaire/1.0 (fr.houssamwail.ClimatSolaire, Universite Orleans)",
                         forHTTPHeaderField: "User-Agent")
        // Même limite d'une requête par seconde que la recherche.
        while ContinuousClock.now < nextRequest {
            try await Task.sleep(until: nextRequest, clock: .continuous)
        }
        try Task.checkCancellation()
        nextRequest = .now + .seconds(1)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try Self.city(from: data)
    }

    static func city(from data: Data) throws -> City {
        let item = try JSONDecoder().decode(ReverseItem.self, from: data)
        guard item.error == nil, let type = item.osm_type, let id = item.osm_id else {
            throw URLError(.cannotParseResponse)
        }
        let name = item.name.flatMap { $0.isEmpty ? nil : $0 }
            ?? item.display_name?.components(separatedBy: ", ").first ?? "Lieu"
        return City(osmID: "\(type)/\(id)", name: name)
    }
}
