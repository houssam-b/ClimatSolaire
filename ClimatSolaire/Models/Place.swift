import CoreLocation
import Foundation

struct Place {
    let coordinate: CLLocationCoordinate2D
    var label: String? = nil
    var shortName: String? = nil
    var name: String {
        if let shortName, !shortName.isEmpty { return shortName }
        if let first = label?.components(separatedBy: ", ").first,
           !first.isEmpty, Int(first) == nil { return first }
        return label ?? String(format: "%.4f°, %.4f°", coordinate.latitude, coordinate.longitude)
    }
}

extension Place {
    var locationKey: [Double] { [coordinate.latitude, coordinate.longitude] }
}
