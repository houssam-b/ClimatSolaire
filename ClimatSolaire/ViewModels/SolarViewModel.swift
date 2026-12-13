import Foundation
import Observation

@MainActor @Observable
final class SolarViewModel {
    enum State {
        case idle, loading
        case ready(SolarResource)
        case failed(String)
    }

    var input = SolarCalculator.Input.power
    var powerText = "3"
    var areaText = "15"
    private(set) var state = State.idle
    private(set) var fromCache = false
    private var request = UUID()
    private var location: [Double] = []
    private let service: NASAPowerService

    init(service: NASAPowerService = .shared) {
        self.service = service
    }

    var size: Double? {
        let text = input == .power ? powerText : areaText
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard normalized.allSatisfy({ $0.isNumber || $0 == "." }),
              let value = Double(normalized), value > 0, value.isFinite else { return nil }
        return value
    }

    // Le même résultat peut être lu par l'onglet Rentabilité.
    func production(for place: Place) -> SolarProduction? {
        guard location == place.locationKey, case let .ready(resource) = state,
              let size else { return nil }
        return try? SolarCalculator.calculate(size: size, input: input, resource: resource)
    }

    func load(for place: Place) async {
        let id = UUID()
        request = id
        location = place.locationKey
        fromCache = false
        state = .loading
        do {
            let response = try await service.solar(at: place.coordinate)
            guard request == id else { return }
            fromCache = response.fromCache
            state = .ready(response.value)
        } catch {
            guard request == id else { return }
            if Task.isCancelled {
                state = .idle
            } else if error is SolarData.DataError || error is DecodingError {
                state = .failed("Les données solaires de la NASA sont incomplètes pour ce lieu.")
            } else {
                state = .failed("Impossible de charger l’ensoleillement. Vérifie ta connexion.")
            }
        }
    }
}
