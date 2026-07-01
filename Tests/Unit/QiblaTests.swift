import XCTest
import CoreLocation
@testable import SalahTracker

final class QiblaTests: XCTestCase {
    private let makkah = CLLocationCoordinate2D(latitude: 21.4225, longitude: 39.8262)

    func testQiblaIsDueSouthFromDirectlyNorthOfMakkah() {
        // Same longitude, north of Makkah → Qibla is due south along the meridian (180°).
        let north = CLLocationCoordinate2D(latitude: makkah.latitude + 20, longitude: makkah.longitude)
        XCTAssertEqual(PrayerTimeService.qiblaDirection(from: north), 180, accuracy: 1.0)
    }

    func testQiblaFromLondonIsSouthEast() {
        // Well-known value: Qibla from London is ~119° (ESE).
        let london = CLLocationCoordinate2D(latitude: 51.5074, longitude: -0.1278)
        let direction = PrayerTimeService.qiblaDirection(from: london)
        XCTAssertGreaterThan(direction, 110)
        XCTAssertLessThan(direction, 130)
    }

    func testQiblaAlwaysInRange() {
        let coordinates = [
            CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060),
            CLLocationCoordinate2D(latitude: -33.8688, longitude: 151.2093),
            CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503)
        ]
        for coordinate in coordinates {
            let direction = PrayerTimeService.qiblaDirection(from: coordinate)
            XCTAssertGreaterThanOrEqual(direction, 0)
            XCTAssertLessThanOrEqual(direction, 360)
        }
    }
}
