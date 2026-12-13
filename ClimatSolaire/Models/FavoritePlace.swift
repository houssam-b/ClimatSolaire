import CoreLocation
import Foundation

// Un favori est une ville, reconnue par son identifiant OpenStreetMap (ex. "relation/76469").
// Ainsi « Marseille » venant d'Apple, de Nominatim ou d'un appui long sur la carte
// donne toujours le même favori.
struct FavoritePlace: Codable, Identifiable, Equatable {
    let osmID: String
    let name: String
    let latitude: Double
    let longitude: Double
    var id: String { osmID }

    init(city: City, at coordinate: CLLocationCoordinate2D) {
        osmID = city.osmID
        name = city.name
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    var place: Place {
        Place(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude), shortName: name)
    }
}
