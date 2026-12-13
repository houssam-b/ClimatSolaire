import XCTest
@testable import ClimatSolaire

@MainActor
final class SolarViewModelTests: XCTestCase {
    func testSaisie() {
        let model = SolarViewModel()
        for text in ["", "0", "-2", "abc", "3,4.0"] {
            model.powerText = text
            XCTAssertNil(model.size)
        }
        model.powerText = "3,5"
        XCTAssertEqual(model.size, 3.5)
        model.input = .area
        model.areaText = "17.5"
        XCTAssertEqual(model.size, 17.5)
    }

    func testMemeLieuEtChangementDeVille() async throws {
        var calls = 0
        let service = NASAPowerService { url in
            calls += 1
            let last = Calendar(identifier: .gregorian).component(.year, from: Date()) - 1
            var values = [String: Double]()
            for year in (last - 9)...last {
                for month in 1...12 { values[String(format: "%04d%02d", year, month)] = 3 }
            }
            let json: [String: Any] = [
                "header": ["fill_value": -999],
                "properties": ["parameter": ["ALLSKY_SFC_SW_DWN": values]],
                "parameters": ["ALLSKY_SFC_SW_DWN": ["units": "kW-hr/m^2/day"]]
            ]
            return (try JSONSerialization.data(withJSONObject: json), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let model = SolarViewModel(service: service)
        let paris = Place(coordinate: .init(latitude: 48.8566, longitude: 2.3522))
        await model.load(for: paris)
        let value = try XCTUnwrap(model.production(for: paris))
        XCTAssertFalse(model.fromCache)
        model.powerText = "6"
        XCTAssertEqual(model.production(for: paris)?.annualKWh, value.annualKWh * 2)
        XCTAssertNil(model.production(for: Place(coordinate: .init(latitude: 48, longitude: 2))))
        await model.load(for: paris)
        XCTAssertTrue(model.fromCache)
        XCTAssertEqual(calls, 1)
    }
}
