import XCTest
import CoreLocation
@testable import SalahTracker

final class PrayerTimeServiceTests: XCTestCase {
    private let makkah = CLLocationCoordinate2D(latitude: 21.4225, longitude: 39.8262)

    func testReturnsFiveStrictlyIncreasingTimes() {
        let times = PrayerTimeService.times(for: Date(), coordinate: makkah, method: .ummAlQura, madhab: .shafi)
        XCTAssertEqual(times.count, 5)

        let ordered = Salah.ordered.compactMap { times[$0] }
        XCTAssertEqual(ordered.count, 5, "All five prayers should have a time")
        for index in 1 ..< ordered.count {
            XCTAssertLessThan(ordered[index - 1], ordered[index], "Prayer times should increase through the day")
        }
    }

    func testHanafiAsrIsLaterThanShafi() {
        let date = Date()
        let shafi = PrayerTimeService.times(for: date, coordinate: makkah, method: .muslimWorldLeague, madhab: .shafi)
        let hanafi = PrayerTimeService.times(for: date, coordinate: makkah, method: .muslimWorldLeague, madhab: .hanafi)
        guard let shafiAsr = shafi[.asr], let hanafiAsr = hanafi[.asr] else {
            return XCTFail("Missing Asr time")
        }
        XCTAssertGreaterThan(hanafiAsr, shafiAsr)
    }

    func testQiblaDirectionIsFinite() {
        let direction = PrayerTimeService.qiblaDirection(from: CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060))
        XCTAssertTrue(direction.isFinite)
        XCTAssertGreaterThanOrEqual(direction, 0)
        XCTAssertLessThanOrEqual(direction, 360)
    }
}
