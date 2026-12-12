import CoreLocation
import Observation

@Observable
final class PlaceViewModel {
    var showMap = false
    var place: Place?
    func select(_ coordinate: CLLocationCoordinate2D) {
        place = Place(coordinate: coordinate)
        showMap = false
    }
}
