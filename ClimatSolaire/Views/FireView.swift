import SwiftUI
import MapKit
import Charts

struct FireView: View {
    let place: Place
    @Bindable var model: FireViewModel
    private let maxShown = 2_000   // au-delà, la carte devient lente
    @State private var pickerID = UUID()

    var body: some View {
        VStack(spacing: 16) {
            if model.hasKey {
                settings
                content
            } else {
                keyForm
            }
        }
        .task { if model.hasKey { await model.load(for: place) } }
    }

    private var keyForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Clé NASA FIRMS", systemImage: "key.fill").font(.headline)
            Text("Les feux viennent de NASA FIRMS, qui demande une clé gratuite (MAP_KEY). Elle est gardée dans le trousseau de l’appareil.")
                .font(.subheadline).foregroundStyle(.secondary)
            SecureField("Colle ta MAP_KEY", text: $model.keyText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(Color.sky.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
            Button("Enregistrer la clé") {
                model.saveKey()
                Task { await model.load(for: place) }
            }
            .buttonStyle(.borderedProminent)
            Link("Obtenir une clé gratuite", destination: URL(string: "https://firms.modaps.eosdis.nasa.gov/api/map_key/")!)
                .font(.footnote)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Période et zone", systemImage: "calendar").font(.headline)
            // Changer d'identifiant recrée les DatePicker : le calendrier se ferme quand on touche un jour
            // (changer seulement le mois ou l'année le laisse ouvert).
            Group {
                DatePicker("Du", selection: $model.start, in: ...Date(), displayedComponents: .date)
                DatePicker("Au", selection: $model.end, in: ...Date(), displayedComponents: .date)
            }
            .id(pickerID)
            .onChange(of: model.start) { old, new in closeIfDayChanged(old, new) }
            .onChange(of: model.end) { old, new in closeIfDayChanged(old, new) }
            if let error = model.periodError {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
            Picker("Rayon", selection: $model.radiusKm) {
                ForEach(FireViewModel.radii, id: \.self) { Text("\(Int($0)) km").tag($0) }
            }
            .pickerStyle(.segmented)
            Button {
                Task { await model.load(for: place) }
            } label: {
                Label("Rechercher les feux", systemImage: "magnifyingglass")
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.periodError != nil)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func closeIfDayChanged(_ old: Date, _ new: Date) {
        let calendar = Calendar.current
        if calendar.component(.day, from: old) != calendar.component(.day, from: new) { pickerID = UUID() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle, .loading:
            ProgressView("Recherche des détections NASA FIRMS…")
        case .failed(let message):
            Text(message)
            Button("Réessayer") { Task { await model.load(for: place) } }
                .buttonStyle(.borderedProminent)
            if model.keyRejected {
                Button("Changer de clé", role: .destructive) { model.forgetKey() }
            }
        case .ready(let all):
            let result = model.visible(all)
            confidencePicker
            summary(result.summary)
            if result.summary.count > 0 { histogram(result.daily) }
            map(result)
            sources
        }
    }

    private var confidencePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Niveau de confiance du satellite").font(.subheadline.weight(.semibold))
            Picker("Confiance", selection: $model.confidence) {
                ForEach(FireConfidence.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    private func histogram(_ days: [DailyCount]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Détections par jour", systemImage: "chart.bar.fill").font(.headline)
            Chart(days) { day in
                BarMark(x: .value("Jour", day.date, unit: .day),
                        y: .value("Détections", day.count))
                    .foregroundStyle(Color.red.gradient)
            }
            .frame(height: 160)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func summary(_ summary: FireSummary) -> some View {
        VStack(spacing: 8) {
            Text("Détections de feux").font(.headline)
            Text("\(summary.count)")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            if let day = summary.busiestDay {
                Text("Jour le plus actif : \(dayLabel(day)) (\(summary.busiestCount) détections)")
            }
            if let fire = summary.strongest {
                Text("Feu le plus intense : \(fire.frp, format: .number.precision(.fractionLength(1))) MW le \(dayLabel(fire.day))")
            }
            if summary.count == 0 {
                Text("Aucun feu détecté sur cette période.")
            }
            Text("Une détection est un pixel chaud vu par le satellite, pas un incendie : un même feu peut en produire des dizaines.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(LinearGradient(colors: [.red.opacity(0.3), .orange.opacity(0.1)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22))
    }

    private func map(_ result: FireResult) -> some View {
        let box = result.box
        let corners = [
            CLLocationCoordinate2D(latitude: box.north, longitude: box.west),
            CLLocationCoordinate2D(latitude: box.north, longitude: box.east),
            CLLocationCoordinate2D(latitude: box.south, longitude: box.east),
            CLLocationCoordinate2D(latitude: box.south, longitude: box.west)
        ]
        let region = MKCoordinateRegion(
            center: place.coordinate,
            span: MKCoordinateSpan(latitudeDelta: (box.north - box.south) * 1.2,
                                   longitudeDelta: (box.east - box.west) * 1.2))
        let shown = Array(result.detections.prefix(maxShown).enumerated())
        // Taille des points proportionnelle à la zone, pour qu'ils restent visibles
        // (environ 1,3 km pour 100 km de rayon, 670 m pour 50 km).
        let dotRadius = (box.north - box.south) * FireCalculator.kmPerDegree * 1000 / 150
        return VStack(alignment: .leading, spacing: 8) {
            Map(initialPosition: .region(region)) {
                MapPolygon(coordinates: corners)
                    .foregroundStyle(.blue.opacity(0.06))
                    .stroke(.blue, lineWidth: 1)
                // MapCircle est plus léger qu'une Annotation : utile avec des milliers de points.
                ForEach(shown, id: \.offset) { _, fire in
                    MapCircle(center: CLLocationCoordinate2D(latitude: fire.latitude, longitude: fire.longitude),
                              radius: dotRadius)
                        .foregroundStyle(.red.opacity(0.75))
                        .stroke(.white, lineWidth: 0.5)
                }
            }
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .id(box)
            if result.detections.count > maxShown {
                Text("Seules les \(maxShown) premières détections sont dessinées sur la carte.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var sources: some View {
        VStack(spacing: 8) {
            Link("Source : NASA FIRMS · VIIRS S-NPP (375 m)",
                 destination: URL(string: "https://firms.modaps.eosdis.nasa.gov/")!)
            Button("Changer de clé FIRMS") { model.forgetKey() }
        }
        .font(.footnote)
    }

    private func dayLabel(_ day: String) -> String {
        guard let date = FireCalculator.date(day) else { return day }
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted)
        style.timeZone = TimeZone(secondsFromGMT: 0)!
        return date.formatted(style)
    }
}
