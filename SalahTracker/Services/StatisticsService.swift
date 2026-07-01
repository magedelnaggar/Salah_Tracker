import Foundation

/// The time windows shown on the Statistics screen.
enum StatsPeriod: String, CaseIterable, Identifiable {
    case month = "Month"
    case threeMonths = "3 Months"
    case sixMonths = "6 Months"
    case year = "Year"

    var id: String { rawValue }

    /// Length of the rolling window, in days.
    var days: Int {
        switch self {
        case .month: return 30
        case .threeMonths: return 90
        case .sixMonths: return 180
        case .year: return 365
        }
    }
}

/// Aggregated statistics for a single period.
struct PeriodStats {
    var totalCompleted: Int = 0
    var totalPossible: Int = 0
    var perSalah: [Salah: (completed: Int, possible: Int)] = [:]
    var currentStreak: Int = 0
    var bestStreak: Int = 0

    /// Fraction of completed prayers (0...1).
    var completionRate: Double {
        totalPossible == 0 ? 0 : Double(totalCompleted) / Double(totalPossible)
    }
}

/// Computes progress statistics from the stored prayer records.
///
/// To keep early percentages fair, the denominator is anchored to the first day
/// the user logged a prayer rather than the full window length.
enum StatisticsService {

    static func computeStats(records: [PrayerRecord], period: StatsPeriod, now: Date = .now) -> PeriodStats {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)

        guard let windowStart = calendar.date(byAdding: .day, value: -(period.days - 1), to: todayStart) else {
            return PeriodStats()
        }

        let completed = records.filter { $0.isCompleted }

        // No data yet — return zeroed stats with all prayers present.
        guard let firstDay = completed.map({ calendar.startOfDay(for: $0.day) }).min() else {
            var empty = PeriodStats()
            empty.perSalah = Dictionary(
                uniqueKeysWithValues: Salah.allCases.map { ($0, (completed: 0, possible: 0)) }
            )
            return empty
        }

        let effectiveStart = max(windowStart, firstDay)
        let daysElapsed = max(0, (calendar.dateComponents([.day], from: effectiveStart, to: todayStart).day ?? 0) + 1)

        let windowRecords = completed.filter {
            let day = calendar.startOfDay(for: $0.day)
            return day >= effectiveStart && day <= todayStart
        }

        var perSalah: [Salah: (completed: Int, possible: Int)] = [:]
        for salah in Salah.allCases {
            let count = windowRecords.filter { $0.salah == salah }.count
            perSalah[salah] = (completed: count, possible: daysElapsed)
        }

        let totalCompleted = windowRecords.count
        let totalPossible = Salah.allCases.count * daysElapsed

        // Number of distinct prayers completed per day.
        let completedPerDay = Dictionary(grouping: windowRecords) { calendar.startOfDay(for: $0.day) }
            .mapValues { Set($0.map { $0.salah }).count }

        let fullDay = Salah.allCases.count

        // Best streak — forward scan over the window.
        var bestStreak = 0
        var run = 0
        var cursor = effectiveStart
        while cursor <= todayStart {
            if (completedPerDay[cursor] ?? 0) == fullDay {
                run += 1
                bestStreak = max(bestStreak, run)
            } else {
                run = 0
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }

        // Current streak — backward scan, allowing today to still be in progress.
        var currentStreak = 0
        var day = todayStart
        if (completedPerDay[day] ?? 0) < fullDay {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while (completedPerDay[day] ?? 0) == fullDay {
            currentStreak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }

        return PeriodStats(
            totalCompleted: totalCompleted,
            totalPossible: totalPossible,
            perSalah: perSalah,
            currentStreak: currentStreak,
            bestStreak: bestStreak
        )
    }
}
