import Foundation

/// Determines the upcoming prayer used for the Lock Screen countdown.
enum NextPrayer {
    /// The next prayer after `now`. If all of today's prayers have passed,
    /// rolls over to tomorrow's Fajr (when provided).
    static func select(todayTimes: [Salah: Date], tomorrowFajr: Date?, now: Date) -> (salah: Salah, target: Date)? {
        if let next = todayTimes
            .filter({ $0.value > now })
            .sorted(by: { $0.value < $1.value })
            .first {
            return (next.key, next.value)
        }
        if let fajr = tomorrowFajr {
            return (.fajr, fajr)
        }
        return nil
    }
}
