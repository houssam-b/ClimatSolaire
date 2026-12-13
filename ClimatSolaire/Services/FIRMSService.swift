import Foundation
import CoreLocation

// Détections de feux NASA FIRMS (API « area », réponses en CSV).
struct FIRMSService {
    typealias Fetch = (URL) async throws -> (Data, URLResponse)
    private let fetch: Fetch

    init(fetch: @escaping Fetch = { url in
        try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 30))
    }) {
        self.fetch = fetch
    }

    func detections(key: String, around coordinate: CLLocationCoordinate2D, radiusKm: Double,
                    from start: String, to end: String) async throws -> FireResult {
        let box = FireCalculator.boundingBox(latitude: coordinate.latitude,
                                             longitude: coordinate.longitude, radiusKm: radiusKm)
        // Dernier jour disponible dans l'archive SP, pour savoir quand passer au NRT.
        let archiveEnd = try await lastArchivedDay(key: key)
        let requests = FireCalculator.requests(from: start, to: end, archiveEnd: archiveEnd)
        // Les paquets de 5 jours sont demandés en parallèle.
        let detections = try await withThrowingTaskGroup(of: [FireDetection].self) { group in
            for request in requests {
                group.addTask {
                    let path = "/api/area/csv/\(key)/\(request.source)/\(box.text)/\(request.days)/\(request.start)"
                    return try FireDetection.parse(csv: try await get(path))
                }
            }
            var all: [FireDetection] = []
            for try await part in group { all += part }
            return all.sorted { $0.day < $1.day }
        }
        return FireResult(detections: detections, summary: FireCalculator.summarize(detections), box: box)
    }

    // API data_availability : CSV « data_id,min_date,max_date ».
    func lastArchivedDay(key: String) async throws -> String? {
        let csv = try await get("/api/data_availability/csv/\(key)/ALL")
        for line in csv.split(whereSeparator: \.isNewline) {
            let fields = line.split(separator: ",").map(String.init)
            if fields.count >= 3, fields[0] == "VIIRS_SNPP_SP" { return fields[2] }
        }
        return nil
    }

    private func get(_ path: String) async throws -> String {
        guard let url = URL(string: "https://firms.modaps.eosdis.nasa.gov" + path) else {
            throw URLError(.badURL)
        }
        let (data, response) = try await fetch(url)
        try Task.checkCancellation()
        let text = String(decoding: data, as: UTF8.self)
        // FIRMS répond par un simple texte quand la clé est mauvaise.
        if text.localizedCaseInsensitiveContains("Invalid MAP_KEY") { throw FireError.invalidKey }
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              !text.hasPrefix("Invalid") else { throw URLError(.badServerResponse) }
        return text
    }
}
