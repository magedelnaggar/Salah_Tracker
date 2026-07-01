import Foundation

/// Helpers for reading prayer completion for a specific day.
enum DayLog {
    /// The set of prayers marked completed for `date` within the given records.
    static func completedSalahs(in records: [PrayerRecord], on date: Date, calendar: Calendar = .current) -> Set<Salah> {
        Set(
            records
                .filter { $0.isCompleted && calendar.isDate($0.day, inSameDayAs: date) }
                .map { $0.salah }
        )
    }
}
