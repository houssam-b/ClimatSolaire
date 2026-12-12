import SwiftUI

@main
struct ClimatApp: App {
    // Les quatre onglets partagent la même sélection pendant la session.
    @State private var model = PlaceViewModel()

    var body: some Scene {
        WindowGroup {
            MainTabView(model: model)
        }
    }
}
