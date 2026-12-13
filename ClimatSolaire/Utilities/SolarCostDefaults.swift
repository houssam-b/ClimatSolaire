import Foundation

// Valeurs de référence pour la rentabilité, regroupées ici et non dans l'interface.
// Aucune API ne donne le prix d'une installation : ce sont des ordres de grandeur datés,
// que l'utilisateur peut remplacer par le montant de son devis.
enum SolarCostDefaults {
    static let referenceDate = "décembre 2026"

    // Prix TTC posé d'une installation résidentielle (kWc, euros).
    // 3 kWc ≈ 2 500 €/kWc soit 7 500 € (valeur donnée par le sujet) ; le prix par kWc baisse avec la taille.
    static let priceTable: [(kWc: Double, euros: Double)] = [
        (1, 3_500), (3, 7_500), (6, 12_600), (9, 17_100)
    ]

    // Tarif de rachat du surplus, ≤ 100 kWc, contrats demandés depuis le 5 juin 2026 (arrêté du 1er juin 2026).
    static let feedInTariff = 0.011          // €/kWh
    static let feedInDate = "5 juin 2026"

    static let subscribedPower = 6           // kVA, puissance la plus courante, option Base
    static let degradation = 0.005           // perte de production de 0,5 % par an
    static let horizon = 25                  // durée de vie retenue (années)
    static let defaultSelfConsumption = 0.5  // 50 % de la production consommée sur place
    static let defaultPriceGrowth = 0.02     // hausse du prix du kWh de 2 % par an

    // Interpolation linéaire entre les points du tableau.
    static func installationCost(peakKW: Double) -> Double {
        let table = priceTable
        guard peakKW > 0, let first = table.first, let last = table.last else { return 0 }
        if peakKW <= first.kWc { return peakKW * first.euros / first.kWc }
        for (low, high) in zip(table, table.dropFirst()) where peakKW <= high.kWc {
            let share = (peakKW - low.kWc) / (high.kWc - low.kWc)
            return low.euros + share * (high.euros - low.euros)
        }
        // Au-delà du tableau : on prolonge la pente du dernier segment.
        let previous = table[table.count - 2]
        let slope = (last.euros - previous.euros) / (last.kWc - previous.kWc)
        return last.euros + (peakKW - last.kWc) * slope
    }
}
