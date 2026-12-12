import SwiftUI
import MapKit

struct PlaceSearchView: View {
    @Bindable var model: PlaceViewModel
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Ville, adresse ou pays", text: $model.query)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit(submit)
                    Button(model.message == nil ? "Rechercher" : "Réessayer", action: submit)
                        .disabled(model.loading || model.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } footer: {
                    Link("Nominatim · © OpenStreetMap contributors",
                         destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                }
                if !model.suggestions.items.isEmpty {
                    Section("Suggestions · Apple Plans") {
                        ForEach(model.suggestions.items, id: \.self) { item in
                            Button {
                                focused = false
                                model.chooseSuggestion(item)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(item.title)
                                    Text(item.subtitle).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                if model.loading { ProgressView("Recherche en cours…") }
                if let message = model.message { Text(message) }
                ForEach(model.results.indices, id: \.self) { index in
                    let place = model.results[index]
                    Button(place.label ?? place.name) { model.select(place) }
                }
            }
            .navigationTitle("Rechercher un lieu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fermer") { model.showSearch = false } }
            .onAppear { model.query = ""; focused = true }
        }
    }

    private func submit() {
        focused = false
        model.search()
    }
}
