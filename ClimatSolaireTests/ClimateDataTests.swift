import XCTest
@testable import ClimatSolaire

final class ClimateDataTests: XCTestCase {
    func testParisSur45Ans() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "ParisT2M", withExtension: "json"))
        let climate = try JSONDecoder().decode(ClimateData.self, from: Data(contentsOf: url))
        let years = try climate.annualTemperatures(in: 1981...2025)
        XCTAssertEqual(years.map(\.year), Array(1981...2025))
        XCTAssertEqual(years.first?.celsius, 9.75)
        XCTAssertEqual(years.last?.celsius, 11.89)
    }

    private func sample(_ entries: String) throws -> ClimateData {
        let json = """
        {"header":{"fill_value":-999},"properties":{"parameter":{"T2M":{\(entries)}}}}
        """
        return try JSONDecoder().decode(ClimateData.self, from: Data(json.utf8))
    }

    func testIgnoreLesMoisEtAccepteUneTemperatureNegative() throws {
        let climate = try sample(#""198101":2.52,"198113":-5.2"#)
        let years = try climate.annualTemperatures(in: 1981...1981)
        XCTAssertEqual(years, [AnnualTemperature(year: 1981, celsius: -5.2)])
    }

    func testAnneeAbsente() throws {
        let climate = try sample(#""198113":9.75,"198201":1.62"#)
        XCTAssertThrowsError(try climate.annualTemperatures(in: 1981...1982)) {
            XCTAssertEqual($0 as? ClimateData.DataError, .missingYear(1982))
        }
    }

    func testValeurManquanteNASA() throws {
        let climate = try sample(#""198113":-999"#)
        XCTAssertThrowsError(try climate.annualTemperatures(in: 1981...1981)) {
            XCTAssertEqual($0 as? ClimateData.DataError, .missingYear(1981))
        }
    }
}
