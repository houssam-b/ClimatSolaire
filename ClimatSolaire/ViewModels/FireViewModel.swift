import Foundation
import Observation

@MainActor @Observable
final class FireViewModel {
    enum State {
        case idle, loading
        case ready(FireResult)
        case failed(String)
    }

    static let maxDays = 92          // environ 3 mois, pour rester loin du quota FIRMS
    static let radii: [Double] = [25, 50, 100, 200]

    var keyText = ""
    private(set) var hasKey: Bool
    var start: Date
    var end: Date
    var radiusKm = 50.0
    var confidence = FireConfidence.all   // filtre appliqué au résultat, sans nouvelle requête
    private(set) var state = State.idle
    private(set) var keyRejected = false   // pour proposer « Changer de clé » seulement dans ce cas
    private var request = UUID()
    private let service: FIRMSService

    init(service: FIRMSService = FIRMSService()) {
        self.service = service
        hasKey = KeychainStore.read() != nil
        end = Date()
        start = Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date()
    }

    func visible(_ result: FireResult) -> FireResult {
        FireCalculator.filter(result, confidence: confidence)
    }

    func saveKey() {
        let key = keyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        KeychainStore.save(key)
        keyText = ""
        hasKey = true
        state = .idle
    }

    func forgetKey() {
        KeychainStore.delete()
        hasKey = false
        state = .idle
    }

    var periodError: String? {
        let calendar = Calendar.current
        let days = (calendar.dateComponents([.day], from: calendar.startOfDay(for: start),
                                            to: calendar.startOfDay(for: end)).day ?? 0) + 1
        if days < 1 { return "La date de début doit être avant la date de fin." }
        if days > Self.maxDays { return "Choisis une période de 3 mois au plus." }
        return nil
    }

    func load(for place: Place) async {
        guard let key = KeychainStore.read() else { hasKey = false; return }
        guard periodError == nil else { return }   // l'erreur de période s'affiche sous les dates
        let id = UUID()
        request = id
        keyRejected = false
        state = .loading
        do {
            let result = try await service.detections(key: key, around: place.coordinate, radiusKm: radiusKm,
                                                      from: FireCalculator.dayText(start),
                                                      to: FireCalculator.dayText(end))
            guard request == id else { return }
            state = .ready(result)
        } catch {
            guard request == id else { return }
            if Task.isCancelled {
                state = .idle
            } else if case FireError.invalidKey = error {
                keyRejected = true
                state = .failed("Clé FIRMS refusée. Vérifie-la ou saisis-en une autre.")
            } else {
                state = .failed("Impossible de charger les feux. Vérifie ta connexion.")
            }
        }
    }
}
