import XCTest
@testable import SalahTracker

final class NextPrayerTests: XCTestCase {
    private func at(_ hour: Int, _ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now)!
    }

    private var todayTimes: [Salah: Date] {
        [.fajr: at(5, 0), .dhuhr: at(13, 0), .asr: at(17, 0), .maghrib: at(21, 0), .isha: at(22, 30)]
    }

    func testSelectsEarliestFuturePrayer() {
        let result = NextPrayer.select(todayTimes: todayTimes, tomorrowFajr: at(5, 0), now: at(14, 0))
        XCTAssertEqual(result?.salah, .asr)
        XCTAssertEqual(result?.target, at(17, 0))
    }

    func testRollsOverToTomorrowFajrAfterIsha() {
        let tomorrowFajr = Calendar.current.date(byAdding: .day, value: 1, to: at(5, 0))!
        let result = NextPrayer.select(todayTimes: todayTimes, tomorrowFajr: tomorrowFajr, now: at(23, 30))
        XCTAssertEqual(result?.salah, .fajr)
        XCTAssertEqual(result?.target, tomorrowFajr)
    }

    func testNilWhenNoData() {
        XCTAssertNil(NextPrayer.select(todayTimes: [:], tomorrowFajr: nil, now: .now))
    }
}
