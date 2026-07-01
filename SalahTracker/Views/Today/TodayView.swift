import SwiftUI
import SwiftData
import CoreLocation
import WidgetKit

/// The home screen: a date selector, a progress ring, the next prayer, and the
/// tap-to-tick checklist of the five daily prayers. You can move to earlier days
/// to log or correct prayers.
struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(LocationManager.self) private var location
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("calcMethod") private var calcMethodRaw = CalculationMethodOption.muslimWorldLeague.rawValue
    @AppStorage("madhab") private var madhabRaw = MadhabOption.shafi.rawValue
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false
    @AppStorage("alarmEnabled") private var alarmEnabled = false
    @AppStorage("preReminderEnabled") private var preReminderEnabled = false
    @AppStorage("preReminderMinutes") private var preReminderMinutes = 10
    @AppStorage("preReminderAlarm") private var preReminderAlarm = false
    @AppStorage("liveActivityEnabled") private var liveActivityEnabled = false

    @Query(sort: \PrayerRecord.day) private var allRecords: [PrayerRecord]

    @State private var selectedDate = Calendar.current.startOfDay(for: .now)
    @State private var times: [Salah: Date] = [:]

    private let calendar = Calendar.current

    // MARK: - Derived state

    private var todayStart: Date { calendar.startOfDay(for: .now) }
    private var isToday: Bool { calendar.isDate(selectedDate, inSameDayAs: todayStart) }
    private var maxSelectableDate: Date {
        calendar.date(byAdding: DateComponents(day: 1, second: -1), to: todayStart) ?? todayStart
    }

    private var completed: Set<Salah> {
        DayLog.completedSalahs(in: allRecords, on: selectedDate)
    }

    private var method: CalculationMethodOption { CalculationMethodOption(rawValue: calcMethodRaw) ?? .muslimWorldLeague }
    private var madhab: MadhabOption { MadhabOption(rawValue: madhabRaw) ?? .shafi }

    private var reminderConfig: ReminderConfig {
        ReminderConfig(
            atTimeEnabled: notificationsEnabled,
            atTimeAlarm: alarmEnabled,
            beforeEnabled: preReminderEnabled,
            beforeMinutes: preReminderMinutes,
            beforeAlarm: preReminderAlarm
        )
    }

    private var locationKey: String {
        let coordinate = location.effectiveCoordinate
        return "\(coordinate.latitude),\(coordinate.longitude)"
    }

    private var nextPrayer: (salah: Salah, date: Date)? {
        guard isToday else { return nil }
        let now = Date()
        return times
            .filter { $0.value > now }
            .sorted { $0.value < $1.value }
            .first
            .map { ($0.key, $0.value) }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    dateNavigator
                    header
                    prayerList
                }
                .padding()
            }
            .background(Theme.groupedBackground)
            .navigationTitle(isToday ? "Today" : "Log Day")
            .toolbar {
                if let name = location.displayName {
                    ToolbarItem(placement: .topBarTrailing) {
                        Label(name, systemImage: location.isManual ? "mappin.circle.fill" : "location.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: completed)
        .task(id: locationKey) { recompute() }
        .onChange(of: selectedDate) { recomputeDisplayTimes() }
        .onChange(of: calcMethodRaw) { recompute() }
        .onChange(of: madhabRaw) { recompute() }
        .onChange(of: reminderConfig) { rescheduleToday() }
        .onChange(of: liveActivityEnabled) { updateLiveActivity() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { updateLiveActivity() }
        }
        .onChange(of: completed) { writeWidgetSnapshot() }
    }

    private var dateNavigator: some View {
        HStack {
            Button { shiftDay(-1) } label: {
                Image(systemName: "chevron.left").font(.headline).frame(width: 36, height: 36)
            }
            Spacer()
            DatePicker("", selection: $selectedDate, in: ...maxSelectableDate, displayedComponents: .date)
                .labelsHidden()
            if !isToday {
                Button("Today") { selectedDate = todayStart }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
            }
            Spacer()
            Button { shiftDay(1) } label: {
                Image(systemName: "chevron.right").font(.headline).frame(width: 36, height: 36)
            }
            .disabled(isToday)
        }
        .padding(.horizontal, 4)
    }

    private var header: some View {
        VStack(spacing: 16) {
            Text(selectedDate, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.headline)
                .foregroundStyle(.secondary)

            DailyProgressRing(completed: completed.count, total: Salah.allCases.count)
                .frame(width: 150, height: 150)

            if completed.count == Salah.allCases.count {
                Label("All prayers complete. Masha'Allah!", systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else if let next = nextPrayer {
                VStack(spacing: 4) {
                    Text("Next: \(next.salah.displayName) • \(next.date.formatted(date: .omitted, time: .shortened))")
                        .font(.subheadline.weight(.semibold))
                    Text(next.date, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if !isToday {
                Text("Tap a prayer to log it for this day.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var prayerList: some View {
        VStack(spacing: 0) {
            ForEach(Salah.ordered) { salah in
                PrayerRowView(
                    salah: salah,
                    time: times[salah],
                    isCompleted: completed.contains(salah),
                    onToggle: { toggle(salah) }
                )
                if salah != Salah.ordered.last {
                    Divider().padding(.leading, 60)
                }
            }
        }
        .padding(.horizontal)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Actions

    private func shiftDay(_ delta: Int) {
        guard let shifted = calendar.date(byAdding: .day, value: delta, to: selectedDate) else { return }
        let normalized = calendar.startOfDay(for: shifted)
        if normalized <= todayStart {
            selectedDate = normalized
        }
    }

    private func toggle(_ salah: Salah) {
        let dayRecords = allRecords.filter { calendar.isDate($0.day, inSameDayAs: selectedDate) }
        if let existing = dayRecords.first(where: { $0.salah == salah }) {
            context.delete(existing)
        } else {
            context.insert(PrayerRecord(day: selectedDate, salah: salah))
        }
        try? context.save()
    }

    private func recompute() {
        recomputeDisplayTimes()
        rescheduleToday()
        writeWidgetSnapshot()
        updateLiveActivity()
    }

    private func upcomingPrayer() -> (salah: Salah, target: Date)? {
        let todayTimes = todayPrayerTimes()
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: todayStart)
        let tomorrowFajr = tomorrow.flatMap {
            PrayerTimeService.times(for: $0, coordinate: location.effectiveCoordinate, method: method, madhab: madhab)[.fajr]
        }
        return NextPrayer.select(todayTimes: todayTimes, tomorrowFajr: tomorrowFajr, now: Date())
    }

    private func updateLiveActivity() {
        guard liveActivityEnabled else {
            LiveActivityManager.end()
            return
        }
        guard let upcoming = upcomingPrayer() else { return }
        LiveActivityManager.startOrUpdate(
            prayerName: upcoming.salah.displayName,
            symbol: upcoming.salah.systemImage,
            start: Date(),
            target: upcoming.target
        )
    }

    private func recomputeDisplayTimes() {
        times = PrayerTimeService.times(
            for: selectedDate,
            coordinate: location.effectiveCoordinate,
            method: method,
            madhab: madhab
        )
    }

    private func todayPrayerTimes() -> [Salah: Date] {
        if isToday { return times }
        return PrayerTimeService.times(
            for: todayStart,
            coordinate: location.effectiveCoordinate,
            method: method,
            madhab: madhab
        )
    }

    private func rescheduleToday() {
        NotificationManager.schedule(times: todayPrayerTimes(), config: reminderConfig)
    }

    private func writeWidgetSnapshot() {
        let todayTimes = todayPrayerTimes()
        let todayCompleted = DayLog.completedSalahs(in: allRecords, on: todayStart)
        let snapshot = SalahSnapshot(
            date: todayStart,
            completedRaw: todayCompleted.map { $0.rawValue },
            times: Dictionary(uniqueKeysWithValues: todayTimes.map { ($0.key.rawValue, $0.value) }),
            placeName: location.displayName
        )
        SalahSharedStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

#Preview {
    TodayView()
        .environment(LocationManager())
        .modelContainer(for: PrayerRecord.self, inMemory: true)
}
