import WidgetKit
import SwiftUI

struct SalahEntry: TimelineEntry {
    let date: Date
    let snapshot: SalahSnapshot
}

struct SalahProvider: TimelineProvider {
    func placeholder(in context: Context) -> SalahEntry {
        SalahEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SalahEntry) -> Void) {
        completion(SalahEntry(date: .now, snapshot: SalahSharedStore.load() ?? .empty))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SalahEntry>) -> Void) {
        let snapshot = SalahSharedStore.load() ?? .empty
        let now = Date()

        // One entry now, plus one at each upcoming prayer time so "next prayer" advances.
        var entries = [SalahEntry(date: now, snapshot: snapshot)]
        for time in snapshot.times.values.filter({ $0 > now }).sorted() {
            entries.append(SalahEntry(date: time, snapshot: snapshot))
        }

        let refresh = Calendar.current.date(byAdding: .hour, value: 3, to: now) ?? now.addingTimeInterval(3 * 3600)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

struct SalahTrackerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SalahTrackerWidget", provider: SalahProvider()) { entry in
            SalahWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Salah Tracker")
        .description("Today's prayers and your next prayer time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
