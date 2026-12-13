import MapKit
import CoreLocation
import Foundation
import Observation

@MainActor @Observable
final class PlaceViewModel {
    var showMap = false
    var showSearch = false
    var place: Place?
    let suggestions = PlaceSuggestions()
    var query = "" {
        didSet {
            guard query != oldValue else { return }
            resetSearch()
            suggestions.update(query)
        }
    }
    private(set) var results: [Place] = []
    private(set) var loading = false
    private(set) var message: String?
    private let service = NominatimService()
    private let location = LocationService()
    private(set) var locating = false
    private(set) var locationMessage: String?
    private var task: Task<Void, Never>?

    func resetSearch() {
        suggestions.clear()
        task?.cancel()
        task = nil
        loading = false
        results = []
        message = nil
    }

    func chooseSuggestion(_ item: MKLocalSearchCompletion) {
        resetSearch()
        loading = true
        task = Task {
            do {
                let choice = try await suggestions.resolve(item)
                guard !Task.isCancelled else { return }
                select(choice)
            } catch {
                guard !Task.isCancelled else { return }
                message = "Lieu indisponible. Relance la recherche pour voir les résultats OpenStreetMap."
            }
            loading = false
        }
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

    // Ajout : position de l'appareil, demandée par le bouton « Ma position ».
    func useCurrentLocation() async {
        guard !locating else { return }
        locating = true
        locationMessage = nil
        do {
            let coordinate = try await location.currentCoordinate()
            // Même position que le lieu déjà affiché : on le garde, avec son nom.
            if place?.coordinate.latitude != coordinate.latitude
                || place?.coordinate.longitude != coordinate.longitude {
                select(coordinate)
            }
        } catch LocationService.LocationError.denied {
            locationMessage = "Localisation refusée. Autorise-la dans Réglages ou choisis un lieu autrement."
        } catch {
            locationMessage = "Position introuvable. Réessaie ou choisis un lieu autrement."
        }
        locating = false
    }

    // Ajout : un point choisi sur la carte n'a que des coordonnées.
    // Dès que sa ville est connue (API reverse de Nominatim), on l'affiche à la place.
    func nameMapPoint(_ city: City, at coordinate: CLLocationCoordinate2D) {
        guard let place, place.label == nil, place.shortName == nil,
              place.coordinate.latitude == coordinate.latitude,
              place.coordinate.longitude == coordinate.longitude else { return }
        self.place = Place(coordinate: coordinate, shortName: city.name)
    }

    func select(_ choice: Place) {
        place = choice
        showSearch = false
        showMap = false
    }
}
