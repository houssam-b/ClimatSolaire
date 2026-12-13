import Foundation
import Observation

@MainActor @Observable
final class CostViewModel {
    enum State {
        case idle, loading
        case ready(ElectricityTariff)
        case failed(String)
    }

    var costText = ""   // vide = coût de référence
    var selfConsumption = SolarCostDefaults.defaultSelfConsumption
    var priceGrowth = SolarCostDefaults.defaultPriceGrowth
    private(set) var state = State.idle
    private let service: CREService

    init(service: CREService = CREService()) {
        self.service = service
    }

    // Le tarif ne dépend pas du lieu : un seul chargement suffit.
    func loadIfNeeded() async {
        switch state {
        case .ready, .loading: return
        case .idle, .failed: await load()
        }
    }

    func load() async {
        state = .loading
        do {
            state = .ready(try await service.currentBaseTariff())
        } catch {
            state = Task.isCancelled
                ? .idle
                : .failed("Impossible de récupérer le prix de l’électricité (CRE). Vérifie ta connexion.")
        }
    }

    // Montant saisi par l'utilisateur, accepte « 7 500 » ou « 7500,50 ».
    var customCost: Double? {
        let text = costText.filter { !$0.isWhitespace }.replacingOccurrences(of: ",", with: ".")
        guard !text.isEmpty, text.allSatisfy({ $0.isNumber || $0 == "." }),
              let value = Double(text), value > 0, value.isFinite else { return nil }
        return value
    }

    var costIsInvalid: Bool {
        !costText.trimmingCharacters(in: .whitespaces).isEmpty && customCost == nil
    }

    func referenceCost(for production: SolarProduction) -> Double {
        SolarCostDefaults.installationCost(peakKW: production.peakKW)
    }

    func result(for production: SolarProduction) -> PaybackResult? {
        guard case let .ready(tariff) = state, !costIsInvalid else { return nil }
        let input = PaybackInput(annualKWh: production.annualKWh,
                                 installationCost: customCost ?? referenceCost(for: production),
                                 selfConsumption: selfConsumption,
                                 electricityPrice: tariff.pricePerKWh,
                                 priceGrowth: priceGrowth)
        return try? PaybackCalculator.calculate(input)
    }
}
