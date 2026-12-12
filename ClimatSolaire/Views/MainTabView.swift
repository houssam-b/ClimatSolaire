import SwiftUI

struct MainTabView: View {
    @Bindable var model: PlaceViewModel

    var body: some View {
        TabView {
            ForEach(SectionInfo.allCases, id: \.self) { section in
                NavigationStack {
                    VStack(spacing: 22) {
                        Image(systemName: section.icon)
                            .font(.system(size: 66))
                            .symbolRenderingMode(.multicolor)
                        Text(model.place?.name ?? "Choisis un lieu")
                            .lineLimit(3)
                            .font(.title.bold())
                        Text(model.place == nil ? section.prompt : "Lieu sélectionné pour les quatre onglets. Analyse à venir.")
                            .foregroundStyle(.secondary)
                        Button("Rechercher un lieu") { model.showSearch = true }
                            .buttonStyle(.borderedProminent)
                        Button(model.place == nil ? "Choisir sur la carte" : "Changer de lieu") {
                            model.showMap = true
                        }.buttonStyle(.bordered)
                    }
                    .multilineTextAlignment(.center).padding(28)
                    .navigationTitle(section.rawValue)
                }.tabItem { Label(section.rawValue, systemImage: section.icon) }
            }
        }.tint(.teal)
        .sheet(isPresented: $model.showMap) { PlaceMap(model: model) }
        .sheet(isPresented: $model.showSearch, onDismiss: model.resetSearch) {
            PlaceSearchView(model: model)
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
    var prompt: String {
        switch self {
        case .climate: "Comment la température a-t-elle évolué depuis 1981 ?"
        case .solar: "Combien d’électricité ton toit pourrait-il produire ?"
        case .cost: "En combien d’années pourrais-tu amortir tes panneaux ?"
        case .fire: "Quels feux les satellites ont-ils détectés autour de toi ?"
        }
    }
}
