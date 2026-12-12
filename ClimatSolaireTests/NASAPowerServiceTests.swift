import XCTest
import CoreLocation
@testable import ClimatSolaire

final class NASAPowerServiceTests: XCTestCase {
    private let paris = CLLocationCoordinate2D(latitude: 48.8566, longitude: 2.3522)

    func testRequeteParisEtLectureHorsLigne() async throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "ParisT2M", withExtension: "json"))
        let service = NASAPowerService { url in
            XCTAssertEqual(url.host, "power.larc.nasa.gov")
            XCTAssertEqual(url.path, "/api/temporal/monthly/point")
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let params = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
            XCTAssertEqual(params, ["parameters": "T2M", "community": "RE", "format": "JSON",
                                    "latitude": "48.8566", "longitude": "2.3522",
                                    "start": "1981", "end": "2025"])
            let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
            return (try Data(contentsOf: file), response)
        }
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-06-01T12:00:00Z"))
        let values = try await service.annualTemperatures(at: paris, asOf: date)
        XCTAssertEqual(values.count, 45)
        XCTAssertEqual(values.last, AnnualTemperature(year: 2025, celsius: 11.89))
    }

    func testServeurIndisponible() async throws {
        let service = NASAPowerService { url in
            let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: nil))
            return (Data(), response)
        }
        do {
            _ = try await service.annualTemperatures(at: paris)
            XCTFail("Une erreur HTTP était attendue")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .badServerResponse)
        }
    }
}
