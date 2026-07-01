import SwiftUI
import SwiftData

@main
struct SalahTrackerApp: App {
    let container: ModelContainer

    init() {
        let isUITesting = ProcessInfo.processInfo.arguments.contains("-uitesting")
        do {
            let configuration = ModelConfiguration(isStoredInMemoryOnly: isUITesting)
            container = try ModelContainer(for: PrayerRecord.self, configurations: configuration)
        } catch {
            fatalError("Could not create the SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
