import Foundation

struct SolarProduction {
    let peakKW: Double
    let monthlyKWh: [Double]
    var annualKWh: Double { monthlyKWh.reduce(0, +) }
}

enum SolarCalculator {
    enum Input: String, CaseIterable {
        case power = "Puissance (kWc)"
        case area = "Surface (m²)"
    }

    static let efficiency = 0.20
    static let performanceRatio = 0.80
    enum CalculationError: Error { case invalidSize, invalidResource }

    static func calculate(size: Double, input: Input, resource: SolarResource) throws -> SolarProduction {
        guard size.isFinite, size > 0 else { throw CalculationError.invalidSize }
        let irradiation = resource.monthlyIrradiation
        guard irradiation.count == 12, irradiation.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            throw CalculationError.invalidResource
        }
        // À 1 kW/m² de référence, 1 m² de panneaux à 20 % fournit 0,2 kWc.
        let peak = input == .area ? size * efficiency : size
        let monthly = irradiation.map { $0 * peak * performanceRatio }
        let result = SolarProduction(peakKW: peak, monthlyKWh: monthly)
        guard result.annualKWh.isFinite else { throw CalculationError.invalidSize }
        return result
    }
}
