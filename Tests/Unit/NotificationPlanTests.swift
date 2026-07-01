import XCTest
@testable import SalahTracker

final class NotificationPlanTests: XCTestCase {
    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func time(_ hour: Int, _ minute: Int) -> Date {
        var comps = DateComponents()
        comps.year = 2026; comps.month = 6; comps.day = 30
        comps.hour = hour; comps.minute = minute
        return utcCalendar.date(from: comps)!
    }

    private var times: [Salah: Date] {
        [.fajr: time(5, 0), .dhuhr: time(13, 0), .asr: time(17, 0), .maghrib: time(21, 0), .isha: time(22, 30)]
    }

    func testDisabledProducesNothing() {
        let plan = NotificationManager.plan(times: times, config: ReminderConfig(), calendar: utcCalendar)
        XCTAssertTrue(plan.isEmpty)
    }

    func testAtTimeOnly() {
        let config = ReminderConfig(atTimeEnabled: true, atTimeAlarm: true)
        let plan = NotificationManager.plan(times: times, config: config, calendar: utcCalendar)
        XCTAssertEqual(plan.count, 5)
        XCTAssertTrue(plan.allSatisfy { $0.leadMinutes == 0 && $0.isAlarm })
        let fajr = try! XCTUnwrap(plan.first { $0.salah == .fajr })
        XCTAssertEqual(fajr.id, "salah_fajr")
        XCTAssertEqual(fajr.hour, 5)
        XCTAssertEqual(fajr.minute, 0)
    }

    func testBeforeOnlyComputesLead() {
        let config = ReminderConfig(beforeEnabled: true, beforeMinutes: 15, beforeAlarm: true)
        let plan = NotificationManager.plan(times: times, config: config, calendar: utcCalendar)
        XCTAssertEqual(plan.count, 5)
        let fajr = try! XCTUnwrap(plan.first { $0.salah == .fajr })
        XCTAssertEqual(fajr.id, "salah_pre_fajr")
        XCTAssertEqual(fajr.leadMinutes, 15)
        XCTAssertTrue(fajr.isAlarm)
        XCTAssertEqual(fajr.hour, 4)
        XCTAssertEqual(fajr.minute, 45)
    }

    func testBothProducesTenWithCorrectLeadTimes() {
        let config = ReminderConfig(atTimeEnabled: true, beforeEnabled: true, beforeMinutes: 10)
        let plan = NotificationManager.plan(times: times, config: config, calendar: utcCalendar)
        XCTAssertEqual(plan.count, 10)
        let dhuhrPre = try! XCTUnwrap(plan.first { $0.id == "salah_pre_dhuhr" })
        XCTAssertEqual(dhuhrPre.hour, 12)
        XCTAssertEqual(dhuhrPre.minute, 50)
        let dhuhrAt = try! XCTUnwrap(plan.first { $0.id == "salah_dhuhr" })
        XCTAssertEqual(dhuhrAt.hour, 13)
        XCTAssertEqual(dhuhrAt.minute, 0)
    }

    func testLeadAcrossHourBoundary() {
        let config = ReminderConfig(beforeEnabled: true, beforeMinutes: 30)
        let plan = NotificationManager.plan(times: [.fajr: time(5, 0)], config: config, calendar: utcCalendar)
        let fajr = try! XCTUnwrap(plan.first)
        XCTAssertEqual(fajr.hour, 4)
        XCTAssertEqual(fajr.minute, 30)
    }
}
