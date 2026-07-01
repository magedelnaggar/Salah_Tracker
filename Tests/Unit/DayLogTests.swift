import XCTest
@testable import SalahTracker

final class DayLogTests: XCTestCase {
    func testCompletedForDateFiltersByDayAndCompletion() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let records = [
            PrayerRecord(day: today, salah: .fajr),
            PrayerRecord(day: today, salah: .dhuhr),
            PrayerRecord(day: yesterday, salah: .asr),
            PrayerRecord(day: today, salah: .isha, isCompleted: false)
        ]

        XCTAssertEqual(DayLog.completedSalahs(in: records, on: today), [.fajr, .dhuhr])
        XCTAssertEqual(DayLog.completedSalahs(in: records, on: yesterday), [.asr])
    }

    func testEmptyRecords() {
        XCTAssertTrue(DayLog.completedSalahs(in: [], on: .now).isEmpty)
    }
}
