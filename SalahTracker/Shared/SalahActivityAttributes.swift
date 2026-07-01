import Foundation
import ActivityKit

/// Live Activity attributes for the next-prayer Lock Screen countdown.
/// Shared by the app (which starts/updates the activity) and the widget
/// extension (which renders it). ActivityKit bridges the two by type name + Codable.
struct SalahActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var prayerName: String
        var prayerSymbol: String
        var start: Date
        var target: Date
    }

    var title: String = "Salah Tracker"
}
