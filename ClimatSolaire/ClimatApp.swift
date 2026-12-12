import SwiftUI

@main
struct ClimatApp: App {
    // Les quatre onglets partagent la même sélection pendant la session.
    @State private var model = PlaceViewModel()

    @Environment(\.colorScheme) private var scheme

    var body: some Scene {
        WindowGroup {
            MainTabView(model: model)
                .tint(scheme == .dark ? .sky : .ocean)
        }
    }
}
