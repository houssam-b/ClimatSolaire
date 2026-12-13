import SwiftUI

struct MainTabView: View {
    @Bindable var model: PlaceViewModel
    @State private var solar = SolarViewModel()
    @State private var cost = CostViewModel()
    @State private var fire = FireViewModel()

    var body: some View {
        TabView {
            ForEach(SectionInfo.allCases, id: \.self) { section in
                NavigationStack {
                    SectionHome(section: section, model: model, solar: solar, cost: cost, fire: fire)
                        .navigationTitle(section.rawValue)
                }.tabItem { Label(section.rawValue, systemImage: section.icon) }
            }
        }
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
