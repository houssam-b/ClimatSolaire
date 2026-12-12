/// Température moyenne annuelle à deux mètres du sol, en °C.
struct AnnualTemperature: Identifiable, Equatable {
    let year: Int
    let celsius: Double

    var id: Int { year }
}

/// Structure du JSON renvoyé par NASA POWER pour la requête mensuelle T2M.
struct ClimateData: Decodable {
    private struct Header: Decodable {
        let fill_value: Double
    }

    private struct Properties: Decodable {
        struct Parameters: Decodable {
            let T2M: [String: Double]
        }
        let parameter: Parameters
    }

    private let header: Header
    private let properties: Properties

    enum DataError: Error, Equatable {
        case missingYear(Int)
    }

    func annualTemperatures(in years: ClosedRange<Int>) throws -> [AnnualTemperature] {
        try years.map { year in
            // Le suffixe 13 désigne la moyenne annuelle, 01 à 12 les mois.
            let key = "\(year)13"
            guard let value = properties.parameter.T2M[key], value != header.fill_value else {
                throw DataError.missingYear(year)
            }
            return AnnualTemperature(year: year, celsius: value)
        }
    }
}
