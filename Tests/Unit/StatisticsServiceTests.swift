import XCTest
@testable import SalahTracker

final class StatisticsServiceTests: XCTestCase {
    private let cal = Calendar.current

    private func day(_ offset: Int, from now: Date) -> Date {
        cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now))!
    }

    private func fullDay(_ offset: Int, from now: Date) -> [PrayerRecord] {
        Salah.allCases.map { PrayerRecord(day: day(offset, from: now), salah: $0) }
    }

    func testEmptyRecordsGiveZero() {
        let stats = StatisticsService.computeStats(records: [], period: .month)
        XCTAssertEqual(stats.totalCompleted, 0)
        XCTAssertEqual(stats.totalPossible, 0)
        XCTAssertEqual(stats.completionRate, 0)
        XCTAssertEqual(stats.currentStreak, 0)
        XCTAssertEqual(stats.bestStreak, 0)
        XCTAssertEqual(stats.perSalah.count, Salah.allCases.count)
    }

    func testSingleFullDayToday() {
        let now = Date()
        let stats = StatisticsService.computeStats(records: fullDay(0, from: now), period: .month, now: now)
        XCTAssertEqual(stats.totalCompleted, 5)
        XCTAssertEqual(stats.totalPossible, 5)
        XCTAssertEqual(stats.completionRate, 1.0, accuracy: 0.0001)
        XCTAssertEqual(stats.currentStreak, 1)
        XCTAssertEqual(stats.bestStreak, 1)
    }

    /// The denominator should be anchored to the first logged day, not the full window.
    func testAnchoringToFirstRecordWithinYear() {
        let now = Date()
        var records: [PrayerRecord] = []
        for offset in -9 ... 0 { records += fullDay(offset, from: now) }
        let stats = StatisticsService.computeStats(records: records, period: .year, now: now)
        XCTAssertEqual(stats.totalPossible, 50, "10 elapsed days x 5 prayers")
        XCTAssertEqual(stats.totalCompleted, 50)
        XCTAssertEqual(stats.completionRate, 1.0, accuracy: 0.0001)
        XCTAssertEqual(stats.currentStreak, 10)
        XCTAssertEqual(stats.bestStreak, 10)
    }

    func testStreakBreak() {
        let now = Date()
        var records: [PrayerRecord] = []
        records += fullDay(-5, from: now)
        records += fullDay(-4, from: now)
        records += fullDay(-3, from: now)
        for s in [Salah.fajr, .dhuhr, .asr] {
            records.append(PrayerRecord(day: day(-2, from: now), salah: s))
        }
        records += fullDay(-1, from: now)
        records += fullDay(0, from: now)
        let stats = StatisticsService.computeStats(records: records, period: .month, now: now)
        XCTAssertEqual(stats.bestStreak, 3)
        XCTAssertEqual(stats.currentStreak, 2)
    }

    func testCurrentStreakWithTodayInProgress() {
        let now = Date()
        var records: [PrayerRecord] = []
        records += fullDay(-2, from: now)
        records += fullDay(-1, from: now)
        for s in [Salah.fajr, .dhuhr] {
            records.append(PrayerRecord(day: day(0, from: now), salah: s))
        }
        let stats = StatisticsService.computeStats(records: records, period: .month, now: now)
        XCTAssertEqual(stats.currentStreak, 2, "Today in progress should not break the streak")
    }

    func testPerSalahCounts() {
        let now = Date()
        var records: [PrayerRecord] = []
        for offset in -2 ... 0 {
            records.append(PrayerRecord(day: day(offset, from: now), salah: .fajr))
        }
        records.append(PrayerRecord(day: day(0, from: now), salah: .isha))
        let stats = StatisticsService.computeStats(records: records, period: .month, now: now)
        XCTAssertEqual(stats.perSalah[.fajr]?.completed, 3)
        XCTAssertEqual(stats.perSalah[.fajr]?.possible, 3)
        XCTAssertEqual(stats.perSalah[.isha]?.completed, 1)
        XCTAssertEqual(stats.perSalah[.asr]?.completed, 0)
    }
}
