import Foundation

// Une détection FIRMS = un pixel chaud vu par le satellite, pas un incendie entier.
struct FireDetection: Equatable {
    let latitude: Double
    let longitude: Double
    let day: String          // acq_date, ex. "2026-08-12" (UTC)
    let frp: Double          // puissance radiative du feu (MW) = son intensité
    let confidence: String   // VIIRS : l (faible), n (nominale), h (haute)

    // Lit le CSV de l'API « area » en repérant les colonnes par leur nom dans l'en-tête.
    static func parse(csv: String) throws -> [FireDetection] {
        let lines = csv.split(whereSeparator: \.isNewline).map(String.init)
        guard let first = lines.first else { return [] }
        let header = first.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let lat = header.firstIndex(of: "latitude"),
              let lon = header.firstIndex(of: "longitude"),
              let day = header.firstIndex(of: "acq_date"),
              let frp = header.firstIndex(of: "frp"),
              let conf = header.firstIndex(of: "confidence") else {
            throw FireError.badResponse
        }
        return lines.dropFirst().compactMap { line in
            let fields = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == header.count,
                  let latitude = Double(fields[lat]), let longitude = Double(fields[lon]),
                  let power = Double(fields[frp]) else { return nil }
            return FireDetection(latitude: latitude, longitude: longitude, day: fields[day],
                                 frp: power, confidence: fields[conf])
        }
    }
}

enum FireError: Error { case invalidKey, badResponse }
