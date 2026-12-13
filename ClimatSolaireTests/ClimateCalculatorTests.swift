import XCTest
@testable import ClimatSolaire

final class ClimateCalculatorTests: XCTestCase {
    func testParis() throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "ParisT2M", withExtension: "json"))
        let data = try JSONDecoder().decode(ClimateData.self, from: Data(contentsOf: file))
        let result = try ClimateCalculator.compare(data.annualTemperatures(in: 1981...2025))
        XCTAssertEqual(result.firstPeriod, 1981...1990)
        XCTAssertEqual(result.lastPeriod, 2016...2025)
        XCTAssertEqual(result.firstMean, 10.03, accuracy: 0.0001)
        XCTAssertEqual(result.lastMean, 11.633, accuracy: 0.0001)
        XCTAssertEqual(result.change, 1.603, accuracy: 0.0001)
    }

    func testRefroidissement() throws {
        let values = (2000...2019).map { AnnualTemperature(year: $0, celsius: $0 < 2010 ? 12 : 10) }
        XCTAssertEqual(try ClimateCalculator.compare(values).change, -2)
    }

    func testSerieTropCourte() {
        let values = (2000...2018).map { AnnualTemperature(year: $0, celsius: 10) }
        XCTAssertThrowsError(try ClimateCalculator.compare(values))
    }

    func testAnneeManquante() {
        let values = (2000...2020).filter { $0 != 2010 }.map { AnnualTemperature(year: $0, celsius: 10) }
        XCTAssertThrowsError(try ClimateCalculator.compare(values))
    }
}
