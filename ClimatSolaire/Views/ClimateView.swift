import SwiftUI
import Charts

struct ClimateView: View {
    let place: Place
    @State private var model = ClimateViewModel()
    @State private var selectedYear: Int?
    @State private var showCards = false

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
                if model.fromCache { CacheNotice() }
                summary(comparison)
                Picker("Affichage", selection: $showCards) {
                    Label("Graphique", systemImage: "chart.xyaxis.line").tag(false)
                    Label("Cartes", systemImage: "square.grid.3x3").tag(true)
                }
                .pickerStyle(.segmented)
                if showCards {
                    cards(years, comparison)
                } else {
                    graph(years)
                }
                Link("Source : NASA POWER · T2M",
                     destination: URL(string: "https://power.larc.nasa.gov/")!)
                    .font(.footnote)
            }
        }
        .task { await model.load(for: place) }
    }

    private func summary(_ result: ClimateComparison) -> some View {
        VStack(spacing: 10) {
            Label("Évolution de la température", systemImage: "thermometer.medium")
                .font(.subheadline.bold())
            Text(result.change.formatted(.number.precision(.fractionLength(2))
                .sign(strategy: .always(includingZero: false))) + " °C")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.7)
            Text(answer(result))
                .font(.subheadline)
                .multilineTextAlignment(.center)
            Divider()
            HStack {
                period(result.firstPeriod, result.firstMean)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                period(result.lastPeriod, result.lastMean)
            }
        }
        .padding(18)
        .background(LinearGradient(colors: [.sky.opacity(0.55), .sky.opacity(0.13)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 24))
    }

    private func period(_ years: ClosedRange<Int>, _ mean: Double) -> some View {
        VStack(spacing: 4) {
            Text(String(years.lowerBound) + " – " + String(years.upperBound))
                .font(.caption.weight(.medium))
            Text(degrees(mean)).font(.headline)
        }
        .frame(maxWidth: .infinity)
    }

    private func graph(_ years: [AnnualTemperature]) -> some View {
        // La série validée par le calculateur est chronologique et complète.
        let start = years[0].year
        let end = years[years.count - 1].year
        let bottom = (years.map(\.celsius).min() ?? 0).rounded(.down) - 0.5
        let top = (years.map(\.celsius).max() ?? 0).rounded(.up) + 0.5
        let ticks = [start, start + (end-start)/3, start + 2*(end-start)/3, end]

        return VStack(alignment: .leading, spacing: 10) {
            Label("Moyennes annuelles (°C)", systemImage: "chart.xyaxis.line")
                .font(.headline)
            Text("Touche la courbe ou glisse pour lire une année.")
                .font(.footnote).foregroundStyle(.secondary)
            Chart {
                ForEach(years) { point in
                    AreaMark(x: .value("Année", point.year),
                             yStart: .value("Base", bottom), yEnd: .value("°C", point.celsius))
                        .foregroundStyle(LinearGradient(colors: [.sky.opacity(0.6), .sky.opacity(0.03)],
                                                        startPoint: .top, endPoint: .bottom))
                        .accessibilityHidden(true)
                    LineMark(x: .value("Année", point.year), y: .value("°C", point.celsius))
                        .foregroundStyle(Color.blue)
                }
                if let point = years.first(where: { $0.year == selectedYear }) {
                    RuleMark(x: .value("Année", point.year))
                        .foregroundStyle(Color.blue.opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                            Text(String(point.year) + " · " + degrees(point.celsius))
                                .font(.caption.bold()).foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Color.ocean, in: Capsule())
                        }
                    PointMark(x: .value("Année", point.year), y: .value("°C", point.celsius))
                        .foregroundStyle(Color.blue)
                }
            }
            .chartXScale(domain: start...end)
            .chartYScale(domain: bottom...top)
            .chartXAxis {
                AxisMarks(values: ticks) { value in
                    if let year = value.as(Int.self) {
                        AxisValueLabel(centered: false, anchor: year == start ? .topLeading : year == end ? .topTrailing : .top) {
                            Text(String(year))
                        }
                    }
                }
            }
            .chartXSelection(value: $selectedYear)
            .chartGesture { proxy in
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        proxy.selectXValue(at: gesture.location.x)
                    }
            }
            .frame(height: 165)
            .padding(.top, 30)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }

    // Une carte par année ; le nombre de cartes par ligne s'adapte à la largeur de l'écran.
    // Orange : plus chaud que la moyenne des dix premières années. Bleu : pas plus chaud.
    private func cards(_ years: [AnnualTemperature], _ comparison: ClimateComparison) -> some View {
        let reference = comparison.firstMean
        let first = comparison.firstPeriod
        return VStack(alignment: .leading, spacing: 10) {
            Text("Orange : plus chaud que la moyenne \(String(first.lowerBound))–\(String(first.upperBound)) (\(degrees(reference))).")
                .font(.footnote).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                ForEach(years.reversed()) { point in
                    VStack(spacing: 4) {
                        Text(String(point.year)).font(.caption.weight(.semibold))
                        Text(degrees(point.celsius)).font(.subheadline.bold()).monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background((point.celsius > reference ? Color.orange : Color.blue).opacity(0.18),
                                in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    // La réponse en une phrase à la question « de combien ? » demandée par le sujet.
    private func answer(_ result: ClimateComparison) -> String {
        let first = String(result.firstPeriod.lowerBound) + "–" + String(result.firstPeriod.upperBound)
        let last = String(result.lastPeriod.lowerBound) + "–" + String(result.lastPeriod.upperBound)
        let verb = result.change >= 0 ? "s’est réchauffé" : "s’est refroidi"
        return "\(place.name) \(verb) de \(degrees(abs(result.change))) entre \(first) et \(last) "
            + "(moyenne de \(degrees(result.firstMean)) puis \(degrees(result.lastMean)))."
    }

    private func degrees(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2))) + " °C"
    }
}
