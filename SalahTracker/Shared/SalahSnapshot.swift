import Foundation

enum SalahShared {
    /// App Group used to share data between the app and the widget.
    /// Keep the committed value as a public placeholder; use a local ignored override
    /// if you need a real App Group for paid-account deployment.
    static let appGroup = "group.com.yourname.SalahTracker"
    static let snapshotKey = "todaySnapshot"
}

/// A small, Codable snapshot of today's state, shared with the widget.
struct SalahSnapshot: Codable {
    var date: Date
    var completedRaw: [String]
    var times: [String: Date]
    var placeName: String?

    static var placeholder: SalahSnapshot {
        SalahSnapshot(
            date: .now,
            completedRaw: ["fajr", "dhuhr", "asr"],
            times: [:],
            placeName: nil
        )
    }

    static var empty: SalahSnapshot {
        SalahSnapshot(date: .now, completedRaw: [], times: [:], placeName: nil)
    }
}

/// Reads/writes the snapshot in the shared App Group container.
enum SalahSharedStore {
    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: SalahShared.appGroup)
    }

    static func save(_ snapshot: SalahSnapshot) {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: SalahShared.snapshotKey)
    }

    static func load() -> SalahSnapshot? {
        guard let defaults, let data = defaults.data(forKey: SalahShared.snapshotKey) else { return nil }
        return try? JSONDecoder().decode(SalahSnapshot.self, from: data)
    }
}
