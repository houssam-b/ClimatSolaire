import XCTest
@testable import ClimatSolaire

@MainActor
final class ClimateViewModelTests: XCTestCase {
    private let paris = Place(coordinate: .init(latitude: 48.8566, longitude: 2.3522))
    private let values = (1981...2025).map { AnnualTemperature(year: $0, celsius: $0 < 2000 ? 10 : 12) }

    func testSansLieu() async {
        let model = ClimateViewModel { _ in
            XCTFail("Aucun appel attendu")
            return []
        }
        await model.load(for: nil)
        guard case .idle = model.state else { return XCTFail() }
    }

    func testErreurPuisNouvelleTentative() async {
        var attempts = 0
        let model = ClimateViewModel { [values, paris] place in
            XCTAssertEqual(place.name, paris.name)
            attempts += 1
            if attempts == 1 { throw URLError(.notConnectedToInternet) }
            return values
        }
        await model.load(for: paris)
        guard case .failed = model.state else { return XCTFail() }
        await model.retry()
        guard case let .loaded(series, result) = model.state else { return XCTFail() }
        XCTAssertEqual(series, values)
        XCTAssertEqual(result.change, 2)
    }

    func testAnneeAbsente() async {
        let model = ClimateViewModel { _ in throw ClimateData.DataError.missingYear(2001) }
        await model.load(for: paris)
        guard case let .failed(message) = model.state else { return XCTFail() }
        XCTAssertTrue(message.contains("2001"))
    }

    func testReponseTardiveIgnoree() async {
        var pending: CheckedContinuation<[AnnualTemperature], Never>?
        let model = ClimateViewModel { _ in
            await withCheckedContinuation { pending = $0 }
        }
        let first = Task { await model.load(for: paris) }
        while pending == nil { await Task.yield() }
        guard case .loading = model.state else { return XCTFail() }
        await model.load(for: nil)
        pending?.resume(returning: values)
        await first.value
        guard case .idle = model.state else { return XCTFail() }
    }
}
