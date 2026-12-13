struct ClimateComparison {
    let firstPeriod: ClosedRange<Int>
    let lastPeriod: ClosedRange<Int>
    let firstMean: Double
    let lastMean: Double

    // Un écart négatif indique un refroidissement.
    var change: Double { lastMean - firstMean }
}

enum ClimateCalculator {
    enum CalculationError: Error {
        case insufficientYears
        case invalidSeries
    }

    static func compare(_ temperatures: [AnnualTemperature]) throws -> ClimateComparison {
        // Deux périodes complètes de dix ans sans année commune.
        guard temperatures.count >= 20, let first = temperatures.first, let last = temperatures.last else {
            throw CalculationError.insufficientYears
        }
        for (index, value) in temperatures.enumerated() {
            guard value.year == first.year + index, value.celsius.isFinite else {
                throw CalculationError.invalidSeries
            }
        }

        let firstTen = temperatures.prefix(10)
        let lastTen = temperatures.suffix(10)
        return ClimateComparison(
            firstPeriod: first.year...(first.year + 9),
            lastPeriod: (last.year - 9)...last.year,
            firstMean: firstTen.reduce(0) { $0 + $1.celsius } / 10,
            lastMean: lastTen.reduce(0) { $0 + $1.celsius } / 10
        )
    }
}
