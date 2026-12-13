import SwiftUI
import Charts

struct SolarView: View {
    let place: Place
    @Bindable var model: SolarViewModel
    @FocusState private var editing: Bool
    @State private var showDetails = false
    private let months = ["Janvier", "Février", "Mars", "Avril", "Mai", "Juin",
                          "Juillet", "Août", "Septembre", "Octobre", "Novembre", "Décembre"]

    var body: some View {
        VStack(spacing: 16) {
            installation
            switch model.state {
            case .idle, .loading:
                ProgressView("Chargement de l’ensoleillement…")
            case .failed(let message):
                Text(message)
                Button("Réessayer") { Task { await model.load(for: place) } }
                    .buttonStyle(.borderedProminent)
            case .ready(let resource):
                if model.fromCache { CacheNotice() }
                if let result = model.production(for: place) {
                    summary(result)
                    graph(result.monthlyKWh)
                    assumptions(resource)
                } else {
                    Text("Saisis une valeur positive, par exemple 3,5.")
                        .foregroundStyle(.red)
                }
            }
        }
        .task { await model.load(for: place) }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Terminé") { editing = false }
            }
        }
    }

    private var installation: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Mon installation", systemImage: "sun.max.fill")
                .font(.headline).symbolRenderingMode(.multicolor)
            Picker("Type de saisie", selection: $model.input) {
                ForEach(SolarCalculator.Input.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            HStack {
                TextField("Valeur", text: model.input == .power ? $model.powerText : $model.areaText)
                    .accessibilityLabel(model.input.rawValue)
                    .keyboardType(.decimalPad)
                    .focused($editing)
                    .font(.title2.bold())
                Text(model.input == .power ? "kWc" : "m²").foregroundStyle(.secondary)
                if editing { Button("OK") { editing = false } }
            }
            .padding(12)
            .background(Color.sky.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func summary(_ result: SolarProduction) -> some View {
        VStack(spacing: 8) {
            Text("Production annuelle estimée").font(.headline)
            Text(energy(result.annualKWh))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .minimumScaleFactor(0.65).lineLimit(1)
            Text("Pour \(result.peakKW, format: .number.precision(.fractionLength(0...3))) kWc de panneaux horizontaux")
                .font(.subheadline)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(LinearGradient(colors: [.sky.opacity(0.55), .sky.opacity(0.13)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22))
    }

    private func graph(_ values: [Double]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Production mensuelle (kWh)", systemImage: "chart.bar.fill")
                .font(.headline)
            Chart(values.indices, id: \.self) { i in
                BarMark(x: .value("Mois", months[i]), y: .value("kWh", values[i]))
                    .foregroundStyle(Color.orange.gradient)
                    .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: months) { value in
                    if let name = value.as(String.self) {
                        AxisValueLabel { Text(String(name.prefix(1))) }
                    }
                }
            }
            .frame(height: 155)
            DisclosureGroup("Détail par mois", isExpanded: $showDetails) {
                ForEach(values.indices, id: \.self) { i in
                    HStack {
                        Text(months[i])
                        Spacer()
                        Text(energy(values[i])).monospacedDigit()
                    }.padding(.vertical, 4)
                }
            }
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func assumptions(_ resource: SolarResource) -> some View {
        VStack(spacing: 8) {
            Text("Ensoleillement moyen de " + String(resource.years.lowerBound) + " à " + String(resource.years.upperBound) + ", nuages compris.")
            Text("Rendement des modules de 20 % en mode surface. Pertes globales estimées à 20 %. L’inclinaison et les ombres locales ne sont pas modélisées.")
            Link("Source : NASA POWER · ALLSKY_SFC_SW_DWN",
                 destination: URL(string: "https://power.larc.nasa.gov/")!)
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }

    private func energy(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1))) + " kWh"
    }
}
