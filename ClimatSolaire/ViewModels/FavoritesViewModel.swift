import CoreLocation
import Foundation
import Observation

// Les favoris sont gardés entre deux lancements dans UserDefaults, encodés en JSON.
@MainActor @Observable
final class FavoritesViewModel {
    typealias Resolve = (CLLocationCoordinate2D) async throws -> City

    private(set) var favorites: [FavoritePlace] = []
    private(set) var current: City?       // ville du lieu choisi, demandée à Nominatim
    private(set) var resolving = false
    var showList = false
    private var currentCoordinate: CLLocationCoordinate2D?
    private var request = UUID()
    private let defaults: UserDefaults
    private let resolve: Resolve
    private let key = "favorites"

    init(defaults: UserDefaults = .standard, resolve: Resolve? = nil) {
        self.defaults = defaults
        let service = NominatimService()
        self.resolve = resolve ?? { try await service.city(at: $0) }
        if let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode([FavoritePlace].self, from: data) {
            favorites = saved
        }
    }

    // Appelé à chaque changement de lieu : on retrouve sa ville et son identifiant OSM.
    func update(for place: Place?) async {
        let id = UUID()
        request = id
        current = nil
        currentCoordinate = place?.coordinate
        guard let place else { return }
        resolving = true
        let city = try? await resolve(place.coordinate)
        guard request == id else { return }   // un autre lieu a été choisi entre-temps
        current = city
        resolving = false
    }

    var isCurrentFavorite: Bool {
        guard let current else { return false }
        return favorites.contains { $0.osmID == current.osmID }
    }

    func addCurrent() {
        guard let current, let currentCoordinate, !isCurrentFavorite else { return }
        favorites.append(FavoritePlace(city: current, at: currentCoordinate))
        save()
    }

    func removeCurrent() {
        guard let current else { return }
        favorites.removeAll { $0.osmID == current.osmID }
        save()
    }

    func remove(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(favorites) {
            defaults.set(data, forKey: key)
        }
    }
}
