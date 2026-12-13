import Foundation

// Une ligne renvoyée par l'API tabulaire de data.gouv.fr.
// Les noms sont ceux des colonnes du CSV de la CRE ; l'API donne déjà des nombres (0.2001, pas « 0,2001 »).
struct TariffRow: Decodable {
    let DATE_FIN: String?          // null tant que le tarif est en vigueur
    let P_SOUSCRITE: Int           // puissance souscrite (kVA)
    let PART_VARIABLE_TTC: Double  // prix du kWh (€ TTC)
}

struct TariffPage: Decodable {
    let data: [TariffRow]
}

struct ElectricityTariff: Equatable {
    let pricePerKWh: Double
    let power: Int

    enum TariffError: Error { case notFound }

    // Le tarif en vigueur est la ligne qui n'a pas encore de date de fin.
    static func current(in rows: [TariffRow]) throws -> ElectricityTariff {
        guard let row = rows.first(where: { $0.DATE_FIN == nil }) else { throw TariffError.notFound }
        return ElectricityTariff(pricePerKWh: row.PART_VARIABLE_TTC, power: row.P_SOUSCRITE)
    }
}
