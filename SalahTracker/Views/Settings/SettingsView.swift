import SwiftUI
import CoreLocation

/// App configuration: location (automatic or manual), calculation method/madhab,
/// and reminder notifications (at prayer time and/or before).
struct SettingsView: View {
    @Environment(LocationManager.self) private var location

    @AppStorage("calcMethod") private var calcMethodRaw = CalculationMethodOption.muslimWorldLeague.rawValue
    @AppStorage("madhab") private var madhabRaw = MadhabOption.shafi.rawValue
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false
    @AppStorage("alarmEnabled") private var alarmEnabled = false
    @AppStorage("preReminderEnabled") private var preReminderEnabled = false
    @AppStorage("preReminderMinutes") private var preReminderMinutes = 10
    @AppStorage("preReminderAlarm") private var preReminderAlarm = false
    @AppStorage("liveActivityEnabled") private var liveActivityEnabled = false

    @State private var manualMode = false
    @State private var cityQuery = ""
    @State private var isSearching = false
    @State private var searchMessage: String?
    @State private var searchSucceeded = false

    private var reminderConfig: ReminderConfig {
        ReminderConfig(
            atTimeEnabled: notificationsEnabled,
            atTimeAlarm: alarmEnabled,
            beforeEnabled: preReminderEnabled,
            beforeMinutes: preReminderMinutes,
            beforeAlarm: preReminderAlarm
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                locationSection
                calculationSection
                remindersSection
                lockScreenSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onAppear { manualMode = location.isManual }
            .onChange(of: manualMode) { _, isOn in
                if !isOn {
                    location.useAutomaticLocation()
                    searchMessage = nil
                }
            }
            .onChange(of: notificationsEnabled) { _, isOn in reminderSettingsChanged(requestAuth: isOn) }
            .onChange(of: preReminderEnabled) { _, isOn in reminderSettingsChanged(requestAuth: isOn) }
            .onChange(of: alarmEnabled) { reminderSettingsChanged(requestAuth: false) }
            .onChange(of: preReminderMinutes) { reminderSettingsChanged(requestAuth: false) }
            .onChange(of: preReminderAlarm) { reminderSettingsChanged(requestAuth: false) }
        }
    }

    private var locationSection: some View {
        Section {
            HStack {
                Label("Current Location", systemImage: location.isManual ? "mappin.circle.fill" : "location.fill")
                Spacer()
                Text(location.displayName ?? "Unknown")
                    .foregroundStyle(.secondary)
            }

            Toggle("Set Location Manually", isOn: $manualMode)

            if manualMode {
                HStack {
                    TextField("Enter a city", text: $cityQuery)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.search)
                        .onSubmit(searchCity)
                    Button("Search", action: searchCity)
                        .disabled(cityQuery.trimmingCharacters(in: .whitespaces).isEmpty || isSearching)
                }
                if isSearching {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Searching…").foregroundStyle(.secondary)
                    }
                }
                if let message = searchMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(searchSucceeded ? .green : .red)
                }
            } else if location.authorizationStatus == .denied {
                Text("Location access is off. Enable it in iOS Settings, or set a location manually above.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Button("Update Location") { location.useAutomaticLocation() }
            }
        } header: {
            Text("Location")
        } footer: {
            Text("Prayer times are calculated for this location.")
        }
    }

    private var calculationSection: some View {
        Section {
            Picker("Method", selection: $calcMethodRaw) {
                ForEach(CalculationMethodOption.allCases) { method in
                    Text(method.displayName).tag(method.rawValue)
                }
            }
            Picker("Asr Madhab", selection: $madhabRaw) {
                ForEach(MadhabOption.allCases) { madhab in
                    Text(madhab.displayName).tag(madhab.rawValue)
                }
            }
        } header: {
            Text("Calculation")
        } footer: {
            Text("The calculation method and madhab affect the prayer times shown on the Today screen.")
        }
    }

    private var remindersSection: some View {
        Section {
            Toggle("Prayer Time Notifications", isOn: $notificationsEnabled)
            if notificationsEnabled {
                Toggle("Adhan Alarm Sound", isOn: $alarmEnabled)
            }

            Toggle("Remind Before Prayer", isOn: $preReminderEnabled)
            if preReminderEnabled {
                Picker("Remind Me", selection: $preReminderMinutes) {
                    Text("5 minutes before").tag(5)
                    Text("10 minutes before").tag(10)
                    Text("15 minutes before").tag(15)
                    Text("30 minutes before").tag(30)
                }
                Toggle("Alarm Sound for Reminder", isOn: $preReminderAlarm)
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text("“At prayer time” alerts you when each salah begins. “Before prayer” gives you an earlier heads-up. Alarm uses a longer adhan-style sound.")
        }
    }

    private var lockScreenSection: some View {
        Section {
            Toggle("Lock Screen Countdown", isOn: $liveActivityEnabled)
        } header: {
            Text("Lock Screen")
        } footer: {
            Text("Shows a live countdown to the next prayer on your Lock Screen and Dynamic Island. Open the app now and then so it can roll over to the following prayer.")
        }
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("Version", value: "1.0")
        } footer: {
            Text("Salah Tracker\nMay Allah accept your prayers. 🤲")
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Actions

    private func reminderSettingsChanged(requestAuth: Bool) {
        if requestAuth && (notificationsEnabled || preReminderEnabled) {
            Task {
                let granted = await NotificationManager.requestAuthorization()
                if granted {
                    NotificationManager.refreshSchedule(config: reminderConfig)
                } else {
                    notificationsEnabled = false
                    preReminderEnabled = false
                }
            }
        } else {
            NotificationManager.refreshSchedule(config: reminderConfig)
        }
    }

    private func searchCity() {
        let query = cityQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        isSearching = true
        searchMessage = nil
        Task {
            let success = await location.setManualLocation(query: query)
            isSearching = false
            searchSucceeded = success
            searchMessage = success
                ? "Location set to \(location.displayName ?? query)."
                : "Couldn't find “\(query)”. Try a different name."
            if success {
                manualMode = true
                NotificationManager.refreshSchedule(config: reminderConfig)
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(LocationManager())
}
