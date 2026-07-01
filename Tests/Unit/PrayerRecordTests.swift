import XCTest
@testable import SalahTracker

final class PrayerRecordTests: XCTestCase {
    func testDayNormalizedToStartOfDay() {
        let cal = Calendar.current
        let noon = cal.date(bySettingHour: 13, minute: 30, second: 0, of: Date())!
        let record = PrayerRecord(day: noon, salah: .asr)
        XCTAssertEqual(record.day, cal.startOfDay(for: noon))
        XCTAssertEqual(record.salah, .asr)
        XCTAssertTrue(record.isCompleted)
        XCTAssertNotNil(record.completedAt)
    }

    func testNotCompletedHasNoTimestamp() {
        let record = PrayerRecord(day: Date(), salah: .fajr, isCompleted: false)
        XCTAssertFalse(record.isCompleted)
        XCTAssertNil(record.completedAt)
    }

    func testSalahRoundTrip() {
        let record = PrayerRecord(day: Date(), salah: .maghrib)
        XCTAssertEqual(record.salahRaw, "maghrib")
        XCTAssertEqual(record.salah, .maghrib)
    }
}
