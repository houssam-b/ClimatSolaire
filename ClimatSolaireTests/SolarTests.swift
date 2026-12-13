import XCTest
@testable import ClimatSolaire

final class SolarTests: XCTestCase {
    func testParisSurDixAns() async throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "ParisSolar", withExtension: "json"))
        let service = NASAPowerService { url in
            XCTAssertTrue(url.absoluteString.contains("parameters=ALLSKY_SFC_SW_DWN"))
            XCTAssertTrue(url.absoluteString.contains("start=2016&end=2025"))
            return (try Data(contentsOf: file), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-06-01T12:00:00Z"))
        let result = try await service.solar(at: .init(latitude: 48.8566, longitude: 2.3522), asOf: date)
        let power = try SolarCalculator.calculate(size: 3, input: .power, resource: result.value)
        let area = try SolarCalculator.calculate(size: 15, input: .area, resource: result.value)
        XCTAssertEqual(power.monthlyKWh.count, 12)
        XCTAssertEqual(power.annualKWh, 2979.953352, accuracy: 0.001)
        XCTAssertEqual(area.monthlyKWh, power.monthlyKWh)
    }

    func testFevrierBissextileEtValeurAbsente() throws {
        var days = Dictionary(uniqueKeysWithValues: (1...12).map { (String(format: "2024%02d", $0), 1.0) })
        func sample() -> SolarData {
            SolarData(header: .init(fill_value: -999),
                      properties: .init(parameter: .init(ALLSKY_SFC_SW_DWN: days)),
                      parameters: ["ALLSKY_SFC_SW_DWN": .init(units: "kW-hr/m^2/day")])
        }
        XCTAssertEqual(try sample().irradiation(in: 2024...2024)[1], 29)
        days["202402"] = -999
        XCTAssertThrowsError(try sample().irradiation(in: 2024...2024))
        days.removeValue(forKey: "202402")
        XCTAssertThrowsError(try sample().irradiation(in: 2024...2024))
    }

    func testInstallationInvalide() {
        let sun = SolarResource(years: 2016...2025, monthlyIrradiation: Array(repeating: 100, count: 12))
        for size in [0.0, -1, .nan, .infinity] {
            XCTAssertThrowsError(try SolarCalculator.calculate(size: size, input: .power, resource: sun))
        }
    }
}
