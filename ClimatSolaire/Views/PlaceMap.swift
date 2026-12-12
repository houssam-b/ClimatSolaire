import SwiftUI
import MapKit

struct PlaceMap: View {
    let model: PlaceViewModel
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
