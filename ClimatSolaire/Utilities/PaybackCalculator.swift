import Foundation

struct PaybackInput {
    var annualKWh: Double
    var installationCost: Double
    var selfConsumption: Double        // part de 0 à 1
    var electricityPrice: Double       // €/kWh payé au fournisseur
    var feedInTariff = SolarCostDefaults.feedInTariff
    var priceGrowth = SolarCostDefaults.defaultPriceGrowth
    var degradation = SolarCostDefaults.degradation
    var horizon = SolarCostDefaults.horizon
}

struct PaybackYear: Identifiable, Equatable {
    let year: Int
    let gain: Double
    let cumulative: Double
    var id: Int { year }
}

struct PaybackResult {
    let installationCost: Double
    let years: [PaybackYear]
    let paybackYears: Double?          // nil si l'installation n'est pas amortie sur l'horizon
    var firstYearGain: Double { years.first?.gain ?? 0 }
}

// Fonction pure : ni réseau, ni interface.
enum PaybackCalculator {
    enum CalculationError: Error { case invalidInput }

    static func calculate(_ input: PaybackInput) throws -> PaybackResult {
        guard input.annualKWh.isFinite, input.annualKWh > 0,
              input.installationCost.isFinite, input.installationCost > 0,
              (0...1).contains(input.selfConsumption),
              input.electricityPrice.isFinite, input.electricityPrice > 0,
              input.feedInTariff.isFinite, input.feedInTariff >= 0,
              input.priceGrowth.isFinite, input.priceGrowth > -1,
              (0..<1).contains(input.degradation), input.horizon > 0 else {
            throw CalculationError.invalidInput
        }
        var years: [PaybackYear] = []
        var cumulative = 0.0
        var payback: Double?
        for year in 1...input.horizon {
            let elapsed = Double(year - 1)
            // Les panneaux produisent un peu moins chaque année, le kWh coûte un peu plus.
            let production = input.annualKWh * pow(1 - input.degradation, elapsed)
            let price = input.electricityPrice * pow(1 + input.priceGrowth, elapsed)
            // kWh autoconsommé = facture économisée ; kWh injecté = tarif de rachat.
            let saved = production * input.selfConsumption * price
            let sold = production * (1 - input.selfConsumption) * input.feedInTariff
            let gain = saved + sold
            let previous = cumulative
            cumulative += gain
            if payback == nil, gain > 0, cumulative >= input.installationCost {
                // Fraction de l'année où le cumul rattrape le coût.
                payback = elapsed + (input.installationCost - previous) / gain
            }
            years.append(PaybackYear(year: year, gain: gain, cumulative: cumulative))
        }
        return PaybackResult(installationCost: input.installationCost, years: years, paybackYears: payback)
    }
}
