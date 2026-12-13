import XCTest
import CoreLocation
@testable import ClimatSolaire

final class FireTests: XCTestCase {
    private let header = "latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,satellite,instrument,confidence,version,bright_ti5,frp,daynight"

    private func ok(_ url: URL, _ text: String) -> (Data, URLResponse) {
        (Data(text.utf8), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }

    func testRectangleSelonLaLatitude() {
        // À l'équateur, 111,32 km = 1° dans les deux sens.
        let equateur = FireCalculator.boundingBox(latitude: 0, longitude: 0, radiusKm: 111.32)
        XCTAssertEqual(equateur.north, 1, accuracy: 1e-9)
        XCTAssertEqual(equateur.east, 1, accuracy: 1e-9)
        // À 60° de latitude, un degré de longitude est deux fois plus court : il en faut 2.
        let nord = FireCalculator.boundingBox(latitude: 60, longitude: 10, radiusKm: 111.32)
        XCTAssertEqual(nord.north - nord.south, 2, accuracy: 1e-9)
        XCTAssertEqual(nord.east - nord.west, 4, accuracy: 1e-6)
    }

    func testPaquetsDeCinqJours() {
        let requests = FireCalculator.requests(from: "2026-07-01", to: "2026-07-12", archiveEnd: nil)
        XCTAssertEqual(requests, [
            FireRequest(source: "VIIRS_SNPP_NRT", start: "2026-07-01", days: 5),
            FireRequest(source: "VIIRS_SNPP_NRT", start: "2026-07-06", days: 5),
            FireRequest(source: "VIIRS_SNPP_NRT", start: "2026-07-11", days: 2)
        ])
    }

    func testArchivePuisTempsReel() {
        let requests = FireCalculator.requests(from: "2026-08-25", to: "2026-09-03", archiveEnd: "2026-08-31")
        XCTAssertEqual(requests, [
            FireRequest(source: "VIIRS_SNPP_SP", start: "2026-08-25", days: 5),
            FireRequest(source: "VIIRS_SNPP_SP", start: "2026-08-30", days: 2),
            FireRequest(source: "VIIRS_SNPP_NRT", start: "2026-09-01", days: 3)
        ])
    }

    func testResume() {
        let fires = [
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-01", frp: 5, confidence: "n"),
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-02", frp: 40, confidence: "h"),
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-02", frp: 12, confidence: "n")
        ]
        let summary = FireCalculator.summarize(fires)
        XCTAssertEqual(summary.count, 3)
        XCTAssertEqual(summary.busiestDay, "2026-08-02")
        XCTAssertEqual(summary.busiestCount, 2)
        XCTAssertEqual(summary.strongest?.frp, 40)
        XCTAssertNil(FireCalculator.summarize([]).busiestDay)
    }

    func testFiltreConfianceEtHistogramme() {
        let fires = [
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-02", frp: 5, confidence: "l"),
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-01", frp: 9, confidence: "n"),
            FireDetection(latitude: 0, longitude: 0, day: "2026-08-02", frp: 40, confidence: "h")
        ]
        let result = FireResult(detections: fires, summary: FireCalculator.summarize(fires),
                                box: BoundingBox(west: 0, south: 0, east: 1, north: 1))
        XCTAssertEqual(FireCalculator.filter(result, confidence: .all).summary.count, 3)
        XCTAssertEqual(FireCalculator.filter(result, confidence: .nominal).summary.count, 2)
        let haute = FireCalculator.filter(result, confidence: .high)
        XCTAssertEqual(haute.summary.count, 1)
        XCTAssertEqual(haute.summary.strongest?.frp, 40)
        XCTAssertEqual(FireCalculator.dailyCounts(fires), [
            DailyCount(day: "2026-08-01", count: 1),
            DailyCount(day: "2026-08-02", count: 2)
        ])
    }

    func testLectureCSV() throws {
        let csv = header + "\n"
            + "44.5,1.2,330.1,0.4,0.4,2026-08-12,1312,N,VIIRS,n,2.0NRT,290.2,12.5,D\n"
            + "44.6,1.3,345.0,0.4,0.4,2026-08-12,1312,N,VIIRS,h,2.0NRT,295.0,48.0,D\n"
        let fires = try FireDetection.parse(csv: csv)
        XCTAssertEqual(fires.count, 2)
        XCTAssertEqual(fires[1], FireDetection(latitude: 44.6, longitude: 1.3, day: "2026-08-12", frp: 48, confidence: "h"))
        XCTAssertEqual(try FireDetection.parse(csv: header + "\n"), [])
    }

    func testServiceArchiveEtTempsReel() async throws {
        let service = FIRMSService { url in
            XCTAssertEqual(url.host, "firms.modaps.eosdis.nasa.gov")
            XCTAssertTrue(url.path.contains("/CLE/"))
            if url.path.contains("data_availability") {
                return self.ok(url, "data_id,min_date,max_date\nVIIRS_SNPP_SP,2012-01-20,2026-08-31\nVIIRS_SNPP_NRT,2026-08-01,2026-12-13\n")
            }
            XCTAssertTrue(url.path.contains("/api/area/csv/CLE/VIIRS_SNPP_"))
            return self.ok(url, self.header + "\n44.5,1.2,330,0.4,0.4,2026-08-30,1312,N,VIIRS,n,2.0,290,10,D\n")
        }
        let paris = CLLocationCoordinate2D(latitude: 48.8566, longitude: 2.3522)
        let result = try await service.detections(key: "CLE", around: paris, radiusKm: 50,
                                                  from: "2026-08-30", to: "2026-09-01")
        // Deux requêtes (une SP, une NRT), une détection chacune.
        XCTAssertEqual(result.summary.count, 2)
    }

    func testPeriodeRefusee() async {
        let service = FIRMSService { url in self.ok(url, "Invalid day range. Expects [1..5].") }
        do {
            _ = try await service.lastArchivedDay(key: "CLE")
            XCTFail("Une erreur était attendue")
        } catch {
            XCTAssertEqual((error as? URLError)?.code, .badServerResponse)
        }
    }

    func testCleInvalide() async {
        let service = FIRMSService { url in self.ok(url, "Invalid MAP_KEY.") }
        do {
            _ = try await service.lastArchivedDay(key: "MAUVAISE")
            XCTFail("Une erreur était attendue")
        } catch {
            guard case FireError.invalidKey = error else { return XCTFail("Mauvaise erreur : \(error)") }
        }
    }
}
