import Foundation
import ActivityKit

/// Starts, updates, and ends the next-prayer Lock Screen Live Activity.
/// Uses only local updates (no push), so it works with a free Apple account.
enum LiveActivityManager {

    static var areActivitiesEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Starts the activity (or updates the existing one) for the given prayer.
    static func startOrUpdate(prayerName: String, symbol: String, start: Date, target: Date) {
        guard areActivitiesEnabled, target > start else { return }

        let state = SalahActivityAttributes.ContentState(
            prayerName: prayerName,
            prayerSymbol: symbol,
            start: start,
            target: target
        )
        let content = ActivityContent(state: state, staleDate: target)

        if let activity = Activity<SalahActivityAttributes>.activities.first {
            Task { await activity.update(content) }
        } else {
            do {
                _ = try Activity.request(
                    attributes: SalahActivityAttributes(),
                    content: content,
                    pushType: nil
                )
            } catch {
                // The activity could not be started (e.g. limit reached); ignore.
            }
        }
    }

    /// Ends any running countdown activity.
    static func end() {
        Task {
            for activity in Activity<SalahActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
