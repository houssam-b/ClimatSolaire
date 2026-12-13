import SwiftUI
import Charts

struct CostView: View {
    let place: Place
    let solar: SolarViewModel
    @Bindable var model: CostViewModel
    @FocusState private var editing: Bool

    var body: some View {
        VStack(spacing: 16) {
            switch solar.state {
            case .idle, .loading:
                ProgressView("Calcul de la production solaire…")
            case .failed(let message):
                Text(message)
                Button("Réessayer") { Task { await solar.load(for: place) } }
                    .buttonStyle(.borderedProminent)
            case .ready:
                if let production = solar.production(for: place) {
                    tariffContent(production)
                } else {
                    Text("Indique une taille d’installation valide dans l’onglet Solaire.")
                        .foregroundStyle(.red)
                }
            }
        }
        // La production vient de l'onglet Solaire : on la charge si elle manque pour ce lieu.
        .task { if solar.production(for: place) == nil { await solar.load(for: place) } }
        .task { await model.loadIfNeeded() }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Terminé") { editing = false }
            }
        }
    }

    @ViewBuilder
    private func tariffContent(_ production: SolarProduction) -> some View {
        switch model.state {
        case .idle, .loading:
            ProgressView("Chargement du tarif réglementé (CRE)…")
        case .failed(let message):
            Text(message)
            Button("Réessayer") { Task { await model.load() } }
                .buttonStyle(.borderedProminent)
        case .ready(let tariff):
            hypotheses(production, tariff)
            if model.costIsInvalid {
                Text("Saisis un montant positif, par exemple 7 500.").foregroundStyle(.red)
            } else if let result = model.result(for: production) {
                summary(result)
                graph(result)
                sources(tariff)
            }
        }
    }

    private func hypotheses(_ production: SolarProduction, _ tariff: ElectricityTariff) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Mes hypothèses", systemImage: "slider.horizontal.3")
                .font(.headline)
            Text("Installation de \(production.peakKW, format: .number.precision(.fractionLength(0...2))) kWc, \(kWh(production.annualKWh)) par an (onglet Solaire).")
                .font(.subheadline).foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Coût de l’installation").font(.subheadline.weight(.semibold))
                HStack {
                    TextField(euros(model.referenceCost(for: production)), text: $model.costText)
                        .accessibilityLabel("Coût de l’installation")
                        .keyboardType(.decimalPad)
                        .focused($editing)
                        .font(.title3.bold())
                    Text("€").foregroundStyle(.secondary)
                }
                .padding(12)
                .background(Color.sky.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
                Text("Vide : prix de référence (\(SolarCostDefaults.referenceDate)). Sinon, le montant de ton devis.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading) {
                Text("Autoconsommation : \(percent(model.selfConsumption))")
                    .font(.subheadline.weight(.semibold))
                Slider(value: $model.selfConsumption, in: 0...1, step: 0.05)
                Text("Part de la production consommée chez toi. Le reste est vendu au réseau.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading) {
                Text("Hausse du prix de l’électricité : \(percent(model.priceGrowth, digits: 1)) par an")
                    .font(.subheadline.weight(.semibold))
                Slider(value: $model.priceGrowth, in: 0...0.08, step: 0.005)
            }
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func summary(_ result: PaybackResult) -> some View {
        VStack(spacing: 8) {
            Text("Temps de retour").font(.headline)
            Group {
                if let years = result.paybackYears {
                    Text("\(years, format: .number.precision(.fractionLength(1))) ans")
                } else {
                    Text("Plus de \(SolarCostDefaults.horizon) ans")
                }
            }
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .minimumScaleFactor(0.65).lineLimit(1)
            Text("Gain la première année : \(euros(result.firstYearGain))")
                .font(.subheadline)
            Text("Coût : \(euros(result.installationCost))")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(LinearGradient(colors: [.green.opacity(0.35), .green.opacity(0.1)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22))
    }

    private func graph(_ result: PaybackResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Gains cumulés comparés au coût", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
            Chart {
                ForEach(result.years) { year in
                    LineMark(x: .value("Année", year.year), y: .value("Gains cumulés", year.cumulative))
                        .foregroundStyle(Color.green)
                }
                RuleMark(y: .value("Coût", result.installationCost))
                    .foregroundStyle(Color.red)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5]))
                    .annotation(position: .top, alignment: .leading) {
                        Text("Coût de l’installation").font(.caption).foregroundStyle(.red)
                    }
            }
            .chartXAxisLabel("Années")
            .chartYAxisLabel("€")
            .frame(height: 200)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func sources(_ tariff: ElectricityTariff) -> some View {
        VStack(spacing: 8) {
            Text("Prix du kWh : \(tariff.pricePerKWh, format: .number.precision(.fractionLength(4))) € TTC (tarif Bleu option Base en vigueur, \(tariff.power) kVA).")
            Text("Rachat du surplus : \(SolarCostDefaults.feedInTariff, format: .number.precision(.fractionLength(3))) €/kWh (tarif en vigueur depuis le \(SolarCostDefaults.feedInDate)). Perte des panneaux : 0,5 % par an. Calcul sur \(SolarCostDefaults.horizon) ans.")
            Link("Source : CRE · tarifs réglementés (data.gouv.fr)",
                 destination: URL(string: "https://www.data.gouv.fr/datasets/historique-des-tarifs-reglementes-de-vente-delectricite-pour-les-consommateurs-residentiels")!)
            Link("Source : photovoltaique.info · tarifs d’achat",
                 destination: URL(string: "https://www.photovoltaique.info/fr/tarifs-dachat-et-autoconsommation/tarifs-dachat/arrete-tarifaire-en-vigueur/")!)
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }

    private func euros(_ value: Double) -> String {
        value.formatted(.currency(code: "EUR").precision(.fractionLength(0)))
    }

    private func kWh(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0))) + " kWh"
    }

    private func percent(_ value: Double, digits: Int = 0) -> String {
        value.formatted(.percent.precision(.fractionLength(0...digits)))
    }
}
