import Foundation

struct BoundingBox: Hashable {
    let west, south, east, north: Double
    // Format attendu par l'API « area » : ouest,sud,est,nord
    var text: String { String(format: "%.4f,%.4f,%.4f,%.4f", west, south, east, north) }
}

struct FireRequest: Equatable {
    let source: String   // VIIRS_SNPP_SP (archive) ou VIIRS_SNPP_NRT (quasi temps réel)
    let start: String    // "2026-08-01"
    let days: Int        // 1 à 5
}

struct FireSummary: Equatable {
    let count: Int
    let busiestDay: String?
    let busiestCount: Int
    let strongest: FireDetection?
}

// Niveau de confiance VIIRS : l (faible), n (nominale), h (haute).
enum FireConfidence: String, CaseIterable {
    case all = "Toutes"
    case nominal = "Nominale +"
    case high = "Haute"

    func accepts(_ code: String) -> Bool {
        switch self {
        case .all: true
        case .nominal: code.lowercased() != "l"
        case .high: code.lowercased() == "h"
        }
    }
}

struct DailyCount: Identifiable, Equatable {
    let day: String
    let count: Int
    var id: String { day }
    var date: Date { FireCalculator.date(day) ?? Date() }
}

struct FireResult {
    let detections: [FireDetection]
    let summary: FireSummary
    let box: BoundingBox
    // Nombre de détections par jour, pour l'histogramme (calculé ici et non dans la vue).
    var daily: [DailyCount] { FireCalculator.dailyCounts(detections) }
}

// Fonctions pures : ni réseau, ni interface.
enum FireCalculator {
    static let maxDaysPerRequest = 5   // l'API répond « Invalid day range. Expects [1..5]. » au-delà
    static let kmPerDegree = 111.32

    // Rectangle de radiusKm autour d'un point. Un degré de latitude vaut toujours ~111 km,
    // mais un degré de longitude rétrécit vers les pôles : on divise par cos(latitude).
    static func boundingBox(latitude: Double, longitude: Double, radiusKm: Double) -> BoundingBox {
        let dLat = radiusKm / kmPerDegree
        let dLon = radiusKm / (kmPerDegree * max(cos(latitude * .pi / 180), 0.01))
        return BoundingBox(west: max(longitude - dLon, -180), south: max(latitude - dLat, -90),
                           east: min(longitude + dLon, 180), north: min(latitude + dLat, 90))
    }

    // Une requête couvre 5 jours au plus. Les jours déjà archivés (jusqu'à archiveEnd)
    // sont lus dans SP, les plus récents dans NRT.
    static func requests(from start: String, to end: String, archiveEnd: String?) -> [FireRequest] {
        guard let first = date(start), let last = date(end), first <= last else { return [] }
        var periods: [(source: String, from: Date, to: Date)] = []
        if let archiveEnd, let archive = date(archiveEnd), first <= archive {
            periods.append(("VIIRS_SNPP_SP", first, min(last, archive)))
            if last > archive { periods.append(("VIIRS_SNPP_NRT", addDays(1, to: archive), last)) }
        } else {
            periods.append(("VIIRS_SNPP_NRT", first, last))
        }
        var result: [FireRequest] = []
        for period in periods {
            var day = period.from
            while day <= period.to {
                let remaining = (utc.dateComponents([.day], from: day, to: period.to).day ?? 0) + 1
                let days = min(maxDaysPerRequest, remaining)
                result.append(FireRequest(source: period.source, start: text(day), days: days))
                day = addDays(days, to: day)
            }
        }
        return result
    }

    static func summarize(_ detections: [FireDetection]) -> FireSummary {
        let perDay = Dictionary(grouping: detections, by: \.day).mapValues(\.count)
        // En cas d'égalité, on garde le jour le plus ancien.
        let busiest = perDay.max { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) }
        return FireSummary(count: detections.count, busiestDay: busiest?.key,
                           busiestCount: busiest?.value ?? 0,
                           strongest: detections.max { $0.frp < $1.frp })
    }

    static func filter(_ result: FireResult, confidence: FireConfidence) -> FireResult {
        let kept = result.detections.filter { confidence.accepts($0.confidence) }
        return FireResult(detections: kept, summary: summarize(kept), box: result.box)
    }

    // Nombre de détections par jour, dans l'ordre chronologique (pour l'histogramme).
    static func dailyCounts(_ detections: [FireDetection]) -> [DailyCount] {
        Dictionary(grouping: detections, by: \.day)
            .map { DailyCount(day: $0.key, count: $0.value.count) }
            .sorted { $0.day < $1.day }
    }

    // Jour choisi par l'utilisateur (dans son fuseau) → "2026-08-12".
    static func dayText(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func date(_ text: String) -> Date? { formatter.date(from: text) }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = utc
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func text(_ date: Date) -> String { formatter.string(from: date) }
    private static func addDays(_ days: Int, to date: Date) -> Date {
        utc.date(byAdding: .day, value: days, to: date) ?? date
    }
}
