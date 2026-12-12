import CoreLocation
import Foundation
import Observation

@MainActor @Observable
final class PlaceViewModel {
    var showMap = false
    var showSearch = false
    var place: Place?
    var query = "" { didSet { resetSearch() } }
    private(set) var results: [Place] = []
    private(set) var loading = false
    private(set) var message: String?
    private let service = NominatimService()
    private var task: Task<Void, Never>?

    func resetSearch() {
        task?.cancel()
        task = nil
        loading = false
        results = []
        message = nil
    }

    func search() {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !loading else { return }
        resetSearch()
        loading = true
        task = Task {
            do {
                let places = try await service.search(text)
                guard !Task.isCancelled else { return }
                results = places
                if places.isEmpty { message = "Aucun lieu trouvé. Précise la ville ou le pays." }
            } catch {
                guard !Task.isCancelled else { return }
                message = "Recherche indisponible. Vérifie ta connexion et réessaie."
            }
            loading = false
        }
    }

    func select(_ coordinate: CLLocationCoordinate2D) {
        select(Place(coordinate: coordinate))
    }

    func select(_ choice: Place) {
        place = choice
        showSearch = false
        showMap = false
    }
}
