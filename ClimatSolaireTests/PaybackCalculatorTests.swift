import XCTest
@testable import ClimatSolaire

final class PaybackCalculatorTests: XCTestCase {
    private func input(cost: Double = 2_000, selfConsumption: Double = 1,
                       growth: Double = 0, degradation: Double = 0) -> PaybackInput {
        PaybackInput(annualKWh: 1_000, installationCost: cost, selfConsumption: selfConsumption,
                     electricityPrice: 0.2, feedInTariff: 0.011,
                     priceGrowth: growth, degradation: degradation, horizon: 25)
    }

    func testCasSimpleDixAns() throws {
        // 1 000 kWh × 0,20 € = 200 € par an ; 2 000 € / 200 € = 10 ans.
        let result = try PaybackCalculator.calculate(input())
        XCTAssertEqual(result.firstYearGain, 200, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(result.paybackYears), 10, accuracy: 1e-9)
        XCTAssertEqual(result.years.count, 25)
    }

    func testAnneeFractionnaire() throws {
        let result = try PaybackCalculator.calculate(input(cost: 2_100))
        XCTAssertEqual(try XCTUnwrap(result.paybackYears), 10.5, accuracy: 1e-9)
    }

    func testInjectionSeuleJamaisAmortie() throws {
        // Tout est vendu à 0,011 € : 11 € par an, jamais 7 500 € en 25 ans.
        let result = try PaybackCalculator.calculate(input(cost: 7_500, selfConsumption: 0))
        XCTAssertEqual(result.firstYearGain, 11, accuracy: 1e-9)
        XCTAssertNil(result.paybackYears)
    }

    func testHausseDuPrixEtVieillissement() throws {
        let hausse = try PaybackCalculator.calculate(input(growth: 0.10))
        XCTAssertEqual(hausse.years[1].gain, 220, accuracy: 1e-9)
        let vieillissement = try PaybackCalculator.calculate(input(degradation: 0.005))
        XCTAssertEqual(vieillissement.years[1].gain, 199, accuracy: 1e-9)
    }

    func testEntreesInvalides() {
        XCTAssertThrowsError(try PaybackCalculator.calculate(input(cost: 0)))
        XCTAssertThrowsError(try PaybackCalculator.calculate(input(selfConsumption: 1.5)))
    }

    func testCoutDeReferenceInterpole() {
        XCTAssertEqual(SolarCostDefaults.installationCost(peakKW: 3), 7_500, accuracy: 1e-9)
        XCTAssertEqual(SolarCostDefaults.installationCost(peakKW: 4.5), 10_050, accuracy: 1e-9)
        XCTAssertEqual(SolarCostDefaults.installationCost(peakKW: 0.5), 1_750, accuracy: 1e-9)
        XCTAssertEqual(SolarCostDefaults.installationCost(peakKW: 10), 18_600, accuracy: 1e-9)
    }
}
