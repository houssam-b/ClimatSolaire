import CoreLocation
import Foundation

struct Place {
    let coordinate: CLLocationCoordinate2D
    var label: String? = nil
    var name: String { label ?? String(format: "%.4f°, %.4f°", coordinate.latitude, coordinate.longitude) }
}
