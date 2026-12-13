import Foundation

// Tarif réglementé « Bleu » option Base publié par la CRE sur data.gouv.fr.
struct CREService {
    typealias Fetch = (URL) async throws -> (Data, URLResponse)
    private let fetch: Fetch

    init(fetch: @escaping Fetch = { url in
        try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 30))
    }) {
        self.fetch = fetch
    }

    // Ressource « Option Base » lue via l'API tabulaire (JSON) plutôt que le CSV brut :
    // l'API filtre la puissance et trie par date (plus récent d'abord), et renvoie des nombres déjà typés.
    func currentBaseTariff(power: Int = SolarCostDefaults.subscribedPower) async throws -> ElectricityTariff {
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "tabular-api.data.gouv.fr"
        endpoint.path = "/api/resources/c13d05e5-9e55-4d03-bf7e-042a2ade7e49/data/"
        endpoint.queryItems = [
            URLQueryItem(name: "P_SOUSCRITE__exact", value: String(power)),
            URLQueryItem(name: "DATE_DEBUT__sort", value: "desc"),
            URLQueryItem(name: "page_size", value: "5")
        ]
        guard let url = endpoint.url else { throw URLError(.badURL) }
        let (data, response) = try await fetch(url)
        try Task.checkCancellation()
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let page = try JSONDecoder().decode(TariffPage.self, from: data)
        return try ElectricityTariff.current(in: page.data)
    }
}
