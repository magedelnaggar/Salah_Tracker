import XCTest
@testable import SalahTracker

final class SalahTests: XCTestCase {
    func testAllCasesCount() {
        XCTAssertEqual(Salah.allCases.count, 5)
    }

    func testOrderedIsChronological() {
        XCTAssertEqual(Salah.ordered, [.fajr, .dhuhr, .asr, .maghrib, .isha])
    }

    func testMetadataIsPresent() {
        XCTAssertEqual(Salah.fajr.displayName, "Fajr")
        for salah in Salah.allCases {
            XCTAssertFalse(salah.displayName.isEmpty)
            XCTAssertFalse(salah.arabicName.isEmpty)
            XCTAssertFalse(salah.systemImage.isEmpty)
        }
    }
}
