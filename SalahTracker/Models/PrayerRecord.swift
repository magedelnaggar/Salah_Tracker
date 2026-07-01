import Foundation
import SwiftData

/// A persisted record that a specific prayer was completed on a specific day.
///
/// Storage is sparse: a record only exists once a prayer has been logged.
/// `isCompleted` reflects its current state so the model can be extended later
/// (e.g. to distinguish "missed" from "not yet logged").
@Model
final class PrayerRecord {
    /// The day this record belongs to, normalized to the start of the day (local time).
    var day: Date

    /// The raw value of the `Salah` this record refers to.
    var salahRaw: String

    /// Whether the prayer was marked as performed.
    var isCompleted: Bool

    /// When the prayer was last marked completed.
    var completedAt: Date?

    init(day: Date, salah: Salah, isCompleted: Bool = true, completedAt: Date? = .now) {
        self.day = Calendar.current.startOfDay(for: day)
        self.salahRaw = salah.rawValue
        self.isCompleted = isCompleted
        self.completedAt = isCompleted ? completedAt : nil
    }

    /// Strongly-typed accessor for the stored salah.
    var salah: Salah {
        Salah(rawValue: salahRaw) ?? .fajr
    }
}
