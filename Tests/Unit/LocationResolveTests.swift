import XCTest
import CoreLocation
@testable import SalahTracker

final class LocationResolveTests: XCTestCase {
    private let manual = CLLocationCoordinate2D(latitude: 1, longitude: 2)
    private let gps = CLLocationCoordinate2D(latitude: 3, longitude: 4)
    private let fallback = LocationManager.fallbackCoordinate

    func testManualWins() {
        let result = LocationManager.resolve(manual: manual, gps: gps, fallback: fallback)
        XCTAssertEqual(result.latitude, 1, accuracy: 0.0001)
        XCTAssertEqual(result.longitude, 2, accuracy: 0.0001)
    }

    func testGpsUsedWhenNoManual() {
        let result = LocationManager.resolve(manual: nil, gps: gps, fallback: fallback)
        XCTAssertEqual(result.latitude, 3, accuracy: 0.0001)
        XCTAssertEqual(result.longitude, 4, accuracy: 0.0001)
    }

    func testFallbackWhenNothing() {
        let result = LocationManager.resolve(manual: nil, gps: nil, fallback: fallback)
        XCTAssertEqual(result.latitude, fallback.latitude, accuracy: 0.0001)
        XCTAssertEqual(result.longitude, fallback.longitude, accuracy: 0.0001)
    }
}
