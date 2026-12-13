import Foundation
import Observation

@MainActor @Observable
final class ClimateViewModel {
    enum State {
        case idle
        case loading
        case loaded([AnnualTemperature], ClimateComparison)
        case failed(String)
    }

    private(set) var state: State = .idle
    private var selectedPlace: Place?
    private var latestRequest = UUID()
    private(set) var fromCache = false
    private let fetch: (Place) async throws -> PowerResult<[AnnualTemperature]>

    init() {
        fetch = { try await NASAPowerService.shared.climate(at: $0.coordinate) }
    }

    init(fetch: @escaping (Place) async throws -> [AnnualTemperature]) {
        self.fetch = { PowerResult(value: try await fetch($0), fromCache: false) }
    }

    func load(for place: Place?) async {
        let request = UUID()
        latestRequest = request
        selectedPlace = place
        fromCache = false

        guard let place else {
            state = .idle
            return
        }

        state = .loading
        do {
            let response = try await fetch(place)
            let temperatures = response.value
            let comparison = try ClimateCalculator.compare(temperatures)
            // Une réponse tardive de Paris ne doit pas remplacer celle de Lyon.
            guard request == latestRequest else { return }
            fromCache = response.fromCache
            state = Task.isCancelled ? .idle : .loaded(temperatures, comparison)
        } catch {
            guard request == latestRequest else { return }
            if Task.isCancelled || error is CancellationError {
                state = .idle
            } else if case ClimateData.DataError.missingYear(let year) = error {
                state = .failed("La température moyenne de \(year) est indisponible.")
            } else if error is ClimateCalculator.CalculationError || error is DecodingError {
                state = .failed("Les données reçues ne permettent pas de comparer les périodes.")
            } else {
                state = .failed("Impossible de récupérer les températures. Vérifie ta connexion et réessaie.")
            }
        }
    }

    func retry() async {
        await load(for: selectedPlace)
    }
}
