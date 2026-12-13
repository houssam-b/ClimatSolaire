import Foundation

struct SolarData: Decodable {
    struct Header: Decodable { let fill_value: Double }
    struct Properties: Decodable {
        struct Parameter: Decodable { let ALLSKY_SFC_SW_DWN: [String: Double] }
        let parameter: Parameter
    }
    struct Metadata: Decodable { let units: String }

    let header: Header
    let properties: Properties
    let parameters: [String: Metadata]

    enum DataError: Error { case invalidUnit, missingMonth(String) }

    // Moyenne des cumuls mensuels sur toutes les années, en kWh/m².
    func irradiation(in years: ClosedRange<Int>) throws -> [Double] {
        guard parameters["ALLSKY_SFC_SW_DWN"]?.units == "kW-hr/m^2/day" else {
            throw DataError.invalidUnit
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var totals = Array(repeating: 0.0, count: 12)
        for year in years {
            for month in 1...12 {
                let key = String(format: "%04d%02d", year, month)
                guard let daily = properties.parameter.ALLSKY_SFC_SW_DWN[key],
                      daily != header.fill_value, daily.isFinite, daily >= 0,
                      let date = calendar.date(from: DateComponents(year: year, month: month)),
                      let days = calendar.range(of: .day, in: .month, for: date)?.count else {
                    throw DataError.missingMonth(key)
                }
                totals[month - 1] += daily * Double(days)
            }
        }
        return totals.map { $0 / Double(years.count) }
    }
}

struct SolarResource {
    let years: ClosedRange<Int>
    let monthlyIrradiation: [Double]
}
