# Features & Implementation

Each feature lists **what it does**, the **files/types** involved, and **how it works**.

---

## 1. Daily prayer tracking (the checklist)
**What:** Tap any of the five prayers to mark it done; a ring shows N/5 for the day.

**Files:** `Views/Today/TodayView.swift`, `PrayerRowView.swift`, `DailyProgressRing.swift`,
`Models/PrayerRecord.swift`, `Models/Salah.swift`, `Services/DayLog.swift`.

**How:**
- `TodayView` has `@Query(sort: \PrayerRecord.day) allRecords`. `completed` for the visible
  day = `DayLog.completedSalahs(in: allRecords, on: selectedDate)`.
- `toggle(_:)` inserts a `PrayerRecord(day: selectedDate, salah:)` or deletes the existing one
  (sparse storage), then `context.save()`.
- `PrayerRowView` is a tap target with accessibility id `prayerRow_<salah.rawValue>`; the ring
  label has id `dailyProgressCount` ("N/5").
- Haptics via `.sensoryFeedback(.selection, trigger: completed)`.

---

## 2. Log / edit any past day (date navigation)
**What:** Move to earlier dates to backfill or correct prayers. Future dates are blocked.

**Files:** `TodayView.swift` (`dateNavigator`, `selectedDate`, `shiftDay`, `maxSelectableDate`).

**How:**
- `selectedDate` (`@State`, start of day). Navigator = ◀ button, a `DatePicker(in: ...maxSelectableDate)`,
  a "Today" button (when not today), and ▶ (disabled on today).
- `toggle`/`completed`/`times` all key off `selectedDate`. Notifications, widget snapshot and
  the Live Activity always use **today** via `todayPrayerTimes()` regardless of `selectedDate`.
- The model already keys by `day`, so this is essentially a UI feature.

---

## 3. Prayer times (on-device, offline)
**What:** Today's five times for the active location, method and madhab.

**Files:** `Services/PrayerTimeService.swift` (only file importing `Adhan`), `Models/AppSettings.swift`.

**How:**
- `times(for:coordinate:method:madhab:) -> [Salah: Date]` builds Adhan `Coordinates`,
  Gregorian `DateComponents`, and `CalculationParameters` (method + madhab), returns the 5 dates.
- `CalculationMethodOption` (12) and `MadhabOption` (2) are app-level enums mapped to Adhan
  inside the service (keeps Adhan out of the rest of the app).
- Times are absolute `Date`s (UTC); the UI formats them in the device's local time zone.
- To match a specific mosque you must pick the matching method/madhab/location — see
  [DECISIONS_AND_CONSTRAINTS.md](DECISIONS_AND_CONSTRAINTS.md) (Cambridge = Moonsighting + Hanafi).

---

## 4. Statistics (progress)
**What:** Month / 3 Months / 6 Months / Year completion %, current & best streak, a per-prayer
bar chart, and a per-prayer breakdown.

**Files:** `Services/StatisticsService.swift`, `Views/Statistics/StatisticsView.swift`,
`Views/Components/ProgressBarView.swift`.

**How:**
- `StatsPeriod` rolling windows: `month`=30, `threeMonths`=90, `sixMonths`=180, `year`=365 days.
- `computeStats(records:period:now:) -> PeriodStats` computes:
  - `windowStart = today − (days-1)`; **`effectiveStart = max(windowStart, firstLoggedDay)`** —
    the denominator is **anchored to the user's first logged day** so new users aren't unfairly 0%.
  - `totalPossible = 5 × daysElapsed`, `totalCompleted` = completed records in window, `completionRate`.
  - `currentStreak` (backward, today may be in progress) and `bestStreak` (forward) of all-5 days.
- `StatisticsView` uses Swift Charts (`BarMark`) + `ProgressBarView`; period control id `statsPeriodPicker`.
- ⚠️ Because of the anchored denominator, **all periods show the same number until you have
  >30 days of history**. Ideas to improve (heatmap, weekly trend, "perfect days", weakest-prayer)
  are in §Backlog below.

---

## 5. Reminders & alarm (at prayer time + before)
**What:** Local notification at each prayer time, optionally with a long **adhan alarm sound**,
plus an optional **"remind before prayer"** notification (lead 5/10/15/30 min) with its own alarm toggle.

**Files:** `Services/NotificationManager.swift`, `Resources/adhan.wav`, `Scripts/generate_alarm.swift`,
Settings UI in `SettingsView.swift`, scheduling driven from `TodayView`.

**How:**
- `ReminderConfig { atTimeEnabled, atTimeAlarm, beforeEnabled, beforeMinutes, beforeAlarm }`.
- **Pure, tested:** `plan(times:config:calendar:) -> [PlannedNotification]` maps times+config to
  the notifications (ids `salah_<x>` and `salah_pre_<x>`, hour/minute, alarm flag, leadMinutes).
- `schedule(times:config:)` removes pending ones and adds `UNCalendarNotificationTrigger`s
  (repeats daily). Alarm ⇒ `UNNotificationSound(named: "adhan.wav")`; all are
  `interruptionLevel = .timeSensitive`.
- `refreshSchedule(config:)` reschedules from the shared snapshot (used by Settings).
- Driven by `TodayView` (`reminderConfig` + `.onChange`) using **live today times**; Settings
  also requests authorization and reschedules for immediacy.
- The bundled `adhan.wav` is a generated chime (no copyright). Replace with a real adhan
  recording (≤30s wav/caf/aiff) named `adhan.wav` to change it.
- iOS limitation: a true alarm that overrides silent mode needs the **Critical Alerts**
  entitlement (paid + Apple approval) — not used. See constraints doc.

---

## 6. Location: automatic GPS or manual city
**What:** Use GPS, or search a city to set the location manually. Distance/Qibla/times follow it.

**Files:** `Services/LocationManager.swift`, Location section in `SettingsView.swift`.

**How:**
- `LocationManager` (`@Observable`, `CLLocationManagerDelegate`) exposes `coordinate`,
  `placemarkName`, `isManual`, `manualCoordinate`, `manualName`, and:
  - `effectiveCoordinate` = manual → GPS → **Makkah fallback** (pure helper `resolve(...)`, tested).
  - `displayName` = manual name or reverse-geocoded GPS name.
  - `setManualLocation(query:)` `@MainActor async` geocodes via `CLGeocoder`, persists, sets `isManual`.
  - `useAutomaticLocation()` reverts to GPS.
- Settings "Set Location Manually" toggle reveals a city `TextField` + Search; success updates
  the location and reschedules. Manual values persist in `UserDefaults` (`loc_*`).
- Changing location changes `effectiveCoordinate` → `TodayView.locationKey` (a `.task(id:)`)
  re-runs and recomputes times.

---

## 7. Qibla compass
**What:** A live compass whose needle + Kaaba marker point to the Qibla; turns **green** when
you face it. Shows bearing-from-North and distance to Makkah.

**Files:** `Views/Qibla/QiblaView.swift`, heading support in `LocationManager.swift`,
`PrayerTimeService.qiblaDirection(from:)`, tab in `RootView.swift`.

**How:**
- `qiblaBearing = PrayerTimeService.qiblaDirection(from: effectiveCoordinate)` (Adhan `Qibla`).
- `LocationManager` adds `heading` + `headingAvailable` + `startHeading()/stopHeading()` and
  the `didUpdateHeading` delegate (uses `trueHeading`, falls back to `magneticHeading`).
- Needle rotation = `qiblaBearing − heading`; the N/E/S/W rose rotates by `−heading` so North
  is real north. `isAligned` (±6°) turns the needle green.
- `QiblaView` starts/stops heading in `.onAppear/.onDisappear`.
- Simulator has no magnetometer → shows direction-from-North with a note; works live on device.

---

## 8. Home-screen widget
**What:** Small/medium widget showing today's prayer dots/progress and the next prayer.

**Files:** `SalahTrackerWidget/{SalahTrackerWidgetBundle, SalahTrackerWidget, SalahWidgetView}.swift`,
shared `Shared/SalahSnapshot.swift`, app writes via `TodayView.writeWidgetSnapshot()`.

**How:**
- App serializes a `SalahSnapshot` (date, completedRaw, times, placeName) to a shared
  `UserDefaults` suite (`SalahSharedStore`) and reloads timelines.
- Widget `SalahProvider` reads the snapshot; views compute completed set + next prayer.
- ⚠️ **Free-account caveat:** data sharing needs an App Group (removed for free installs), so on
  device the widget shows `SalahSnapshot.empty` ("Open the app to sync"). Re-enabling = paid
  account + restore the App Group entitlement in a private/local deployment change + keep the
  public repo on placeholder identifiers.

---

## 9. Lock Screen Live Activity (countdown)
**What:** A Lock Screen + Dynamic Island live countdown to the next prayer. Toggle in Settings.

**Files:** `Shared/SalahActivityAttributes.swift`, `Services/LiveActivityManager.swift`,
`Services/NextPrayer.swift`, `SalahTrackerWidget/SalahLiveActivity.swift`, wired in `TodayView`,
`INFOPLIST_KEY_NSSupportsLiveActivities: YES` in `project.yml`.

**How:**
- `NextPrayer.select(todayTimes:tomorrowFajr:now:)` (pure, tested) returns the next prayer,
  rolling over to **tomorrow's Fajr** after Isha.
- `LiveActivityManager.startOrUpdate(...)` starts/updates an `Activity<SalahActivityAttributes>`
  with `ContentState{prayerName, prayerSymbol, start, target}`; `end()` ends it.
- `SalahLiveActivity` renders `Text(timerInterval: start...target, countsDown: true)` — the
  **countdown is system-rendered**, so it ticks even with the app closed.
- `TodayView.updateLiveActivity()` runs on recompute / `liveActivityEnabled` change / scene
  becoming active.
- **Free-account friendly:** local only (no push). Advancing to the *following* prayer (and
  restarting after the long Isha→Fajr gap, since iOS ends activities after ~8h) happens when
  the app is opened.

---

## 10. App icon & alarm asset generation
**Files:** `Scripts/generate_icon.swift` (CoreGraphics → `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`),
`Scripts/generate_alarm.swift` (PCM WAV → `Resources/adhan.wav`).
Run with `swift Scripts/generate_icon.swift <out.png>` / `swift Scripts/generate_alarm.swift <out.wav>`.
Both are pure CoreGraphics/Foundation (no Xcode needed). Swap in real art/audio anytime.

---

## Testing
**Unit tests (`Tests/Unit/`)** — target the pure logic:
| File | Covers |
|---|---|
| `StatisticsServiceTests` | empty=0, first-day anchoring, per-salah counts, streak break, today-in-progress |
| `SalahTests` | count/order/metadata |
| `PrayerRecordTests` | start-of-day normalization, completed flag |
| `PrayerTimeServiceTests` | 5 ordered times, Hanafi Asr later than Shafi, Qibla finite |
| `OptionsTests` | method/madhab display names & counts |
| `NotificationPlanTests` | at-time/before counts, lead-time math, alarm flags, hour-boundary |
| `DayLogTests` | completion filtered by day + completed flag |
| `LocationResolveTests` | manual → GPS → fallback precedence |
| `NextPrayerTests` | earliest future, Isha→tomorrow Fajr rollover, nil-when-empty |
| `QiblaTests` | due-south from north of Makkah (180°), London ≈119°, range |

**UI tests (`Tests/UI/SalahTrackerUITests.swift`)** — launch with `-uitesting` (in-memory store,
no location prompt): tab existence/navigation, ticking a prayer updates `dailyProgressCount`
0/5→1/5, statistics period switch.

Run: `xcodebuild test -scheme SalahTracker -destination 'platform=iOS Simulator,name=iPhone 17'
-only-testing:SalahTrackerTests` (see [BUILD_RUN_DEPLOY.md](BUILD_RUN_DEPLOY.md)).

---

## Backlog / suggested next features
- **Statistics upgrades** (highest value): calendar **heatmap**, **weekly trend** line, **"perfect
  days"** metric, **weakest-prayer** callout, clearer calendar periods + an honest denominator label.
- **Qada / make-up** tracking for missed prayers.
- **iCloud sync** (SwiftData + CloudKit) — needs a paid account.
- **Apple Watch** companion, **complications**.
- **Localization** (Arabic, RTL), **Hijri** date display.
- **Notification action** "I prayed" to log from the alert.
- **Adhan audio** picker; per-prayer reminder customization.
