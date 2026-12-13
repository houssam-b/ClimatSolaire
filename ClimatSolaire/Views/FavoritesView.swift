import SwiftUI

// Écran de gestion des favoris, ouvert par le bouton « hamburger » de la barre du haut.
struct FavoritesView: View {
    let favorites: FavoritesViewModel
    let model: PlaceViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let city = favorites.current, !favorites.isCurrentFavorite {
                    Section {
                        Button {
                            favorites.addCurrent()
                        } label: {
                            Label("Ajouter « \(city.name) »", systemImage: "star.fill")
                        }
                    }
                }
                Section("Mes lieux") {
                    if favorites.favorites.isEmpty {
                        Text("Aucun favori. Choisis un lieu puis ajoute-le ici ou avec l’étoile.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(favorites.favorites) { favorite in
                        Button {
                            model.select(favorite.place)
                            dismiss()
                        } label: {
                            Label(favorite.name, systemImage: "mappin.circle.fill")
                        }
                    }
                    .onDelete { favorites.remove(at: $0) }
                }
            }
            .navigationTitle("Favoris")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) { Button("Fermer") { dismiss() } }
            }
        }
    }
}
