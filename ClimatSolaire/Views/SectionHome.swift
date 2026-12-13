import SwiftUI

extension Color {
    static let sky = Color(red: 0.47, green: 0.81, blue: 1)
    static let ocean = Color(red: 0.02, green: 0.36, blue: 0.59)
}

struct SectionHome: View {
    let section: SectionInfo
    let model: PlaceViewModel
    let solar: SolarViewModel
    let cost: CostViewModel
    let fire: FireViewModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let place = model.place {
                    HStack {
                        Label(place.name, systemImage: "mappin.circle.fill")
                            .symbolRenderingMode(.multicolor)
                            .font(.headline)
                        Spacer()
                        Menu {
                            Button("Rechercher un lieu") { model.showSearch = true }
                            Button("Ma position") { Task { await model.useCurrentLocation() } }
                            Button("Choisir sur la carte") { model.showMap = true }
                        } label: {
                            Label("Modifier", systemImage: "chevron.down")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Color.sky.opacity(0.18), in: Capsule())
                        }
                    }
                    switch section {
                    case .climate: ClimateView(place: place).id(place.locationKey)
                    case .solar: SolarView(place: place, model: solar).id(place.locationKey)
                    case .cost: CostView(place: place, solar: solar, model: cost).id(place.locationKey)
                    case .fire: FireView(place: place, model: fire).id(place.locationKey)
                    }
                } else {
                    overview
                    locationCard
                }
            }
            .frame(maxWidth: 560)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: section.icon)
                .font(.title)
                .foregroundStyle(section.accent)
                .frame(width: 56, height: 56)
                .background(.background, in: Circle())
                .accessibilityHidden(true)
            Text(section.prompt)
                .font(.title2.bold())
                .fontDesign(.rounded)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background {
            let base = Color(uiColor: .systemBackground)
            LinearGradient(colors: [.sky, .sky.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(scheme == .dark ? 0.35 : 1)
                .background(base)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Choisis un lieu", systemImage: "mappin.circle.fill")
                .font(.title3.bold())
                .symbolRenderingMode(.hierarchical)
            Text("Ton choix s’appliquera aux quatre onglets.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            // Barre de recherche, puis deux petits boutons : position de l'appareil et carte.
            Button { model.showSearch = true } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Ville, adresse ou pays").foregroundStyle(.secondary)
                    Spacer()
                }
                .font(.body)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("Rechercher un lieu")
            HStack(spacing: 10) {
                Button { Task { await model.useCurrentLocation() } } label: {
                    Label(model.locating ? "Localisation…" : "Ma position", systemImage: "location.fill")
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(Color.sky.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                }
                .disabled(model.locating)
                Button { model.showMap = true } label: {
                    Label("Carte", systemImage: "map")
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(Color.sky.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .font(.subheadline.weight(.semibold))
            if let message = model.locationMessage {
                Text(message).font(.footnote).foregroundStyle(.red)
            }
        }
        .font(.headline)
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }
}
