import CoreLocation
import Foundation

struct Place {
    let coordinate: CLLocationCoordinate2D
    var name: String { String(format: "%.4f°, %.4f°", coordinate.latitude, coordinate.longitude) }
}
