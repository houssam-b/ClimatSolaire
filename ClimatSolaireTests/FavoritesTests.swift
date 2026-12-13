import XCTest
import CoreLocation
@testable import ClimatSolaire

@MainActor
final class FavoritesTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        // Un espace UserDefaults à part, pour ne pas toucher aux vrais favoris.
        defaults = UserDefaults(suiteName: "FavoritesTests")
        defaults.removePersistentDomain(forName: "FavoritesTests")
    }

    // Faux Nominatim : tout point au sud de 45° est « Marseille », le reste « Paris ».
    private func model() -> FavoritesViewModel {
        FavoritesViewModel(defaults: defaults) { coordinate in
            coordinate.latitude < 45
                ? City(osmID: "relation/76469", name: "Marseille")
                : City(osmID: "relation/7444", name: "Paris")
        }
    }

    private let marseilleApple = Place(coordinate: .init(latitude: 43.2965, longitude: 5.3698), shortName: "Marseille")
    private let marseilleNominatim = Place(coordinate: .init(latitude: 43.2803, longitude: 5.3806),
                                           label: "Marseille, Bouches-du-Rhône, France")
    private let paris = Place(coordinate: .init(latitude: 48.8566, longitude: 2.3522), shortName: "Paris")

    func testMemeVilleQuelleQueSoitLaSource() async {
        let favorites = model()
        await favorites.update(for: marseilleApple)
        favorites.addCurrent()
        // Autre point, autre nom, mais même identifiant OpenStreetMap : déjà en favori.
        await favorites.update(for: marseilleNominatim)
        XCTAssertTrue(favorites.isCurrentFavorite)
        favorites.addCurrent()
        XCTAssertEqual(favorites.favorites.count, 1)
    }

    func testAjoutEtSuppression() async {
        let favorites = model()
        await favorites.update(for: paris)
        XCTAssertFalse(favorites.isCurrentFavorite)
        favorites.addCurrent()
        XCTAssertEqual(favorites.favorites.map(\.name), ["Paris"])
        favorites.removeCurrent()
        XCTAssertTrue(favorites.favorites.isEmpty)
    }

    func testGardesEntreDeuxLancements() async {
        let first = model()
        await first.update(for: paris)
        first.addCurrent()
        // Une nouvelle instance relit UserDefaults, comme au prochain lancement.
        let relu = model()
        XCTAssertEqual(relu.favorites.first?.osmID, "relation/7444")
        XCTAssertEqual(relu.favorites.first?.place.name, "Paris")
    }

    func testLectureReponseNominatim() throws {
        let json = #"{"place_id":1,"osm_type":"relation","osm_id":76469,"name":"Marseille","display_name":"Marseille, Bouches-du-Rhône, France"}"#
        XCTAssertEqual(try NominatimService.city(from: Data(json.utf8)), City(osmID: "relation/76469", name: "Marseille"))
        XCTAssertThrowsError(try NominatimService.city(from: Data(#"{"error":"Unable to geocode"}"#.utf8)))
    }
}
