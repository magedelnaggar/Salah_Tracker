import Foundation
import UserNotifications

/// User configuration for prayer reminders.
struct ReminderConfig: Equatable {
    var atTimeEnabled: Bool = false
    var atTimeAlarm: Bool = false
    var beforeEnabled: Bool = false
    var beforeMinutes: Int = 10
    var beforeAlarm: Bool = false

    var anyEnabled: Bool { atTimeEnabled || beforeEnabled }
}

/// A single planned reminder (pure value, used for scheduling and tests).
struct PlannedNotification: Equatable {
    let id: String
    let salah: Salah
    let hour: Int
    let minute: Int
    let isAlarm: Bool
    /// Minutes before the prayer (0 means at the prayer time).
    let leadMinutes: Int
}

/// Schedules and cancels local notifications that remind the user at — and
/// optionally before — each prayer time.
enum NotificationManager {

    static let alarmSoundName = "adhan.wav"

    private static var identifiers: [String] {
        Salah.allCases.flatMap { ["salah_\($0.rawValue)", "salah_pre_\($0.rawValue)"] }
    }

    /// Asks the user for permission to send notifications.
    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Pure planning: maps prayer times + config into the notifications to schedule.
    static func plan(times: [Salah: Date], config: ReminderConfig, calendar: Calendar = .current) -> [PlannedNotification] {
        guard config.anyEnabled else { return [] }
        var planned: [PlannedNotification] = []
        for salah in Salah.ordered {
            guard let time = times[salah] else { continue }
            if config.atTimeEnabled {
                let components = calendar.dateComponents([.hour, .minute], from: time)
                planned.append(PlannedNotification(
                    id: "salah_\(salah.rawValue)",
                    salah: salah,
                    hour: components.hour ?? 0,
                    minute: components.minute ?? 0,
                    isAlarm: config.atTimeAlarm,
                    leadMinutes: 0
                ))
            }
            if config.beforeEnabled,
               let preTime = calendar.date(byAdding: .minute, value: -config.beforeMinutes, to: time) {
                let components = calendar.dateComponents([.hour, .minute], from: preTime)
                planned.append(PlannedNotification(
                    id: "salah_pre_\(salah.rawValue)",
                    salah: salah,
                    hour: components.hour ?? 0,
                    minute: components.minute ?? 0,
                    isAlarm: config.beforeAlarm,
                    leadMinutes: config.beforeMinutes
                ))
            }
        }
        return planned
    }

    /// Replaces all pending prayer reminders according to the config.
    static func schedule(times: [Salah: Date], config: ReminderConfig) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)

        for item in plan(times: times, config: config) {
            let content = UNMutableNotificationContent()
            if item.leadMinutes > 0 {
                content.title = "\(item.salah.displayName) in \(item.leadMinutes) min"
                content.body = "Get ready — \(item.salah.displayName) is in \(item.leadMinutes) minutes."
            } else {
                content.title = item.isAlarm ? "\(item.salah.displayName) — Time to pray" : "\(item.salah.displayName) Prayer"
                content.body = "It's time for \(item.salah.displayName). Tap to log your prayer."
            }
            content.sound = item.isAlarm
                ? UNNotificationSound(named: UNNotificationSoundName(alarmSoundName))
                : .default
            content.interruptionLevel = .timeSensitive

            var components = DateComponents()
            components.hour = item.hour
            components.minute = item.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
        }
    }

    /// Reschedules using the latest prayer times saved in the shared snapshot.
    /// Useful from screens that don't compute times themselves (e.g. Settings).
    static func refreshSchedule(config: ReminderConfig) {
        guard config.anyEnabled, let snapshot = SalahSharedStore.load() else {
            cancelAll()
            return
        }
        var times: [Salah: Date] = [:]
        for (key, value) in snapshot.times {
            if let salah = Salah(rawValue: key) { times[salah] = value }
        }
        schedule(times: times, config: config)
    }

    /// Removes all scheduled prayer reminders.
    static func cancelAll() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
