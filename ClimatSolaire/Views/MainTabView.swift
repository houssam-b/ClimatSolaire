import SwiftUI

struct MainTabView: View {
    @Bindable var model: PlaceViewModel
    @State private var solar = SolarViewModel()
    @State private var cost = CostViewModel()
    @State private var fire = FireViewModel()
    @State private var favorites = FavoritesViewModel()

    var body: some View {
        TabView {
            ForEach(SectionInfo.allCases, id: \.self) { section in
                NavigationStack {
                    SectionHome(section: section, model: model, solar: solar, cost: cost, fire: fire)
                        .navigationTitle(section.rawValue)
                        .toolbar { favoritesButtons }
                }.tabItem { Label(section.rawValue, systemImage: section.icon) }
            }
        }
        .sheet(isPresented: $model.showMap) { PlaceMap(model: model) }
        .sheet(isPresented: $model.showSearch, onDismiss: model.resetSearch) {
            PlaceSearchView(model: model)
        }
        .sheet(isPresented: $favorites.showList) { FavoritesView(favorites: favorites, model: model) }
        // Chaque nouveau lieu est rattaché à sa ville OpenStreetMap : cela sert à reconnaître
        // les favoris et à nommer un point choisi sur la carte (au lieu d'afficher ses coordonnées).
        .task(id: model.place?.locationKey) {
            let place = model.place
            await favorites.update(for: place)
            if let place, let city = favorites.current {
                model.nameMapPoint(city, at: place.coordinate)
            }
        }
    }

    // Bouton « hamburger » vers les favoris, et étoile pour ajouter ou retirer le lieu choisi.
    @ToolbarContentBuilder
    private var favoritesButtons: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button { favorites.showList = true } label: {
                Image(systemName: "line.3.horizontal")
            }
            .accessibilityLabel("Favoris")
        }
        if model.place != nil {
            ToolbarItem(placement: .topBarTrailing) {
                let saved = favorites.isCurrentFavorite
                Button {
                    saved ? favorites.removeCurrent() : favorites.addCurrent()
                } label: {
                    Image(systemName: saved ? "star.fill" : "star")
                }
                .disabled(favorites.current == nil)   // ville pas encore reconnue
                .accessibilityLabel(saved ? "Retirer des favoris" : "Ajouter aux favoris")
            }
        }
    }
}

enum SectionInfo: String, CaseIterable {
    case climate = "Climat", solar = "Solaire", cost = "Rentabilité", fire = "Feux"
    var icon: String {
        switch self {
        case .climate: "thermometer.sun.fill"
        case .solar: "sun.max.fill"
        case .cost: "eurosign.circle.fill"
        case .fire: "flame.fill"
        }
    }
    var accent: Color {
        switch self {
        case .climate: .blue
        case .solar: .orange
        case .cost: .green
        case .fire: .red
        }
    }

    var prompt: String {
        switch self {
        case .climate: "Comment la température a-t-elle évolué depuis 1981 ?"
        case .solar: "Combien d’électricité ton toit pourrait-il produire ?"
        case .cost: "En combien d’années pourrais-tu amortir tes panneaux ?"
        case .fire: "Quels feux les satellites ont-ils détectés autour de toi ?"
        }
    }
}
