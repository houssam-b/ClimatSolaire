import SwiftUI
import Charts

struct ClimateView: View {
    let place: Place
    @State private var model = ClimateViewModel()
    @State private var selectedYear: Int?

    var body: some View {
        VStack(spacing: 16) {
            switch model.state {
            case .idle, .loading:
                ProgressView("Chargement des températures…")
            case .failed(let message):
                Text(message)
                Button("Réessayer") { Task { await model.retry() } }
                    .buttonStyle(.borderedProminent)
            case .loaded(let years, let comparison):
                summary(comparison)
                graph(years)
                Link("Source : NASA POWER · T2M",
                     destination: URL(string: "https://power.larc.nasa.gov/")!)
                    .font(.footnote)
            }
        }
        .task { await model.load(for: place) }
    }

    private func summary(_ result: ClimateComparison) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Évolution de la température")
                .font(.headline)
            Text(result.change.formatted(.number.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false))) + " °C")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            Text("La moyenne est passée de \(degrees(result.firstMean)) à \(degrees(result.lastMean)) entre les deux périodes.")
            Divider()
            period(result.firstPeriod, result.firstMean)
            period(result.lastPeriod, result.lastMean)
        }
        .padding(20)
        .background(Color.sky.opacity(0.28), in: RoundedRectangle(cornerRadius: 22))
    }

    private func period(_ years: ClosedRange<Int>, _ mean: Double) -> some View {
        HStack {
            Text("\(years.lowerBound, format: .number.grouping(.never)) – \(years.upperBound, format: .number.grouping(.never))")
            Spacer()
            Text(degrees(mean)).bold()
        }
    }

    private func graph(_ years: [AnnualTemperature]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Moyennes annuelles (°C)").font(.headline)
            if let point = years.first(where: { $0.year == selectedYear }) {
                Text(String(point.year) + " · " + degrees(point.celsius)).bold()
            } else {
                Text("Touche la courbe pour lire une année.")
                    .foregroundStyle(.secondary)
            }
            Chart(years) { point in
                LineMark(x: .value("Année", point.year), y: .value("°C", point.celsius))
                    .foregroundStyle(Color.blue)
                if point.year == selectedYear {
                    PointMark(x: .value("Année", point.year), y: .value("°C", point.celsius))
                }
            }
            .chartXScale(domain: .automatic(includesZero: false))
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) {
                    AxisValueLabel(format: Decimal.FormatStyle.number.grouping(.never))
                }
            }
            .chartXSelection(value: $selectedYear)
            .frame(height: 180)
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func degrees(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2))) + " °C"
    }
}
