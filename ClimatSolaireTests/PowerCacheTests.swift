import XCTest
import CoreLocation
@testable import ClimatSolaire

final class PowerCacheTests: XCTestCase {
    func testCacheParLieuEtParametre() async throws {
        var calls = 0
        let service = NASAPowerService { url in
            calls += 1
            return (Data([1]), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        func request(_ latitude: Double, _ parameter: String) async throws -> Bool {
            try await service.monthly(parameter, at: .init(latitude: latitude, longitude: 2), years: 2020...2025) { $0 }.fromCache
        }
        let first = try await request(48, "T2M")
        let second = try await request(48, "T2M")
        let other = try await request(47, "T2M")
        let solar = try await request(48, "ALLSKY_SFC_SW_DWN")
        XCTAssertEqual([first, second, other, solar], [false, true, false, false])
        XCTAssertEqual(calls, 3)
    }
}
