import XCTest
@testable import ClimatSolaire

final class CREServiceTests: XCTestCase {
    private func ok(_ url: URL, _ json: String) -> (Data, URLResponse) {
        (Data(json.utf8), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }

    func testTarifEnVigueur() async throws {
        // Réponse réelle de l'API (décembre 2026), raccourcie : seule la première ligne n'a pas de date de fin.
        let json = """
        {"data": [
          {"__id": 112, "DATE_DEBUT": "2026-01-08", "DATE_FIN": null, "P_SOUSCRITE": 6, "PART_FIXE_TTC": 190.81, "PART_VARIABLE_TTC": 0.2001},
          {"__id": 107, "DATE_DEBUT": "2026-01-02", "DATE_FIN": "2026-07-31", "P_SOUSCRITE": 6, "PART_FIXE_TTC": 188.2, "PART_VARIABLE_TTC": 0.194}
        ], "meta": {"page": 1, "page_size": 5, "total": 23}}
        """
        let service = CREService { url in
            XCTAssertEqual(url.host, "tabular-api.data.gouv.fr")
            XCTAssertTrue(url.absoluteString.contains("P_SOUSCRITE__exact=6"))
            XCTAssertTrue(url.absoluteString.contains("DATE_DEBUT__sort=desc"))
            return self.ok(url, json)
        }
        let tariff = try await service.currentBaseTariff(power: 6)
        XCTAssertEqual(tariff, ElectricityTariff(pricePerKWh: 0.2001, power: 6))
    }

    func testAucunTarifEnVigueur() async {
        let json = #"{"data": [{"DATE_FIN": "2026-07-31", "P_SOUSCRITE": 6, "PART_VARIABLE_TTC": 0.194}]}"#
        let service = CREService { url in self.ok(url, json) }
        do {
            _ = try await service.currentBaseTariff()
            XCTFail("Une erreur était attendue")
        } catch {
            XCTAssertEqual(error as? ElectricityTariff.TariffError, .notFound)
        }
    }

    func testServeurIndisponible() async {
        let service = CREService { url in
            (Data(), HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: nil)!)
        }
        do {
            _ = try await service.currentBaseTariff()
            XCTFail("Une erreur HTTP était attendue")
        } catch {
            XCTAssertEqual((error as? URLError)?.code, .badServerResponse)
        }
    }
}
