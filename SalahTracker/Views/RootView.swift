import SwiftUI

/// Root tab interface tying the three main screens together.
struct RootView: View {
    @State private var location = LocationManager()

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Today", systemImage: "checklist") }

            StatisticsView()
                .tabItem { Label("Statistics", systemImage: "chart.bar.fill") }

            QiblaView()
                .tabItem { Label("Qibla", systemImage: "location.north.line.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(Theme.accent)
        .environment(location)
        .task {
            if !ProcessInfo.processInfo.arguments.contains("-uitesting") {
                location.request()
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: PrayerRecord.self, inMemory: true)
}
