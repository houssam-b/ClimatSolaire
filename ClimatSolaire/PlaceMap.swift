import SwiftUI
import MapKit

@Observable
final class PlaceModel {
    var showMap = false
    var place: Place?
    func select(_ coordinate: CLLocationCoordinate2D) {
        place = Place(coordinate: coordinate)
        showMap = false
    }
}

struct Place {
    let coordinate: CLLocationCoordinate2D
    var name: String { String(format: "%.4f°, %.4f°", coordinate.latitude, coordinate.longitude) }
}

struct PlaceMap: View {
    let model: PlaceModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            MapReader { proxy in
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: model.place?.coordinate ?? CLLocationCoordinate2D(latitude: 47.9, longitude: 1.91),
                    latitudinalMeters: 30000, longitudinalMeters: 30000))) {
                    if let place = model.place { Marker(place.name, coordinate: place.coordinate) }
                }
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.45)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onEnded { value in
                        if case let .second(true, drag?) = value,
                           let point = proxy.convert(drag.location, from: .local) {
                            model.select(point)
                        }
                    })
            }
            .navigationTitle("Appui long pour choisir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fermer") { dismiss() } }
        }
    }
}
