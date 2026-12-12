import MapKit
import Observation

@MainActor @Observable
final class PlaceSuggestions: NSObject, @preconcurrency MKLocalSearchCompleterDelegate {
    private var completer: MKLocalSearchCompleter?
    private(set) var items: [MKLocalSearchCompletion] = []
    private var pending: Task<Void, Never>?

    func update(_ text: String) {
        clear()
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else { return }
        pending = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self else { return }
            let source = MKLocalSearchCompleter()
            source.resultTypes = .address
            source.delegate = self
            self.completer = source
            source.queryFragment = query
        }
    }

    func resolve(_ item: MKLocalSearchCompletion) async throws -> Place {
        let request = MKLocalSearch.Request(completion: item)
        let response = try await MKLocalSearch(request: request).start()
        guard let result = response.mapItems.first else { throw URLError(.badServerResponse) }
        let coordinate: CLLocationCoordinate2D
        if #available(iOS 26, *) {
            coordinate = result.location.coordinate
        } else {
            coordinate = result.placemark.coordinate
        }
        return Place(coordinate: coordinate, label: item.title, shortName: item.title)
    }

    func clear() {
        pending?.cancel()
        completer?.cancel()
        completer = nil
        items = []
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        guard completer === self.completer else { return }
        items = Array(completer.results.prefix(6))
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        if completer === self.completer { items = [] }
    }
}
