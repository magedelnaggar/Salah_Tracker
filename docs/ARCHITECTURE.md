# Architecture

## Layers
The app is a light **MVVM-without-ViewModels** design:

- **Views (SwiftUI)** own minimal `@State`/`@AppStorage`/`@Query` and call into services.
- **Services (`SalahTracker/Services/`)** hold the logic. Where there's a side effect
  (notifications, live activity), the decision logic is factored into a **pure function**
  that is unit-tested; the side-effecting wrapper calls it.
- **Models (`SalahTracker/Models/`)** are the SwiftData entity + value types.
- **Shared (`SalahTracker/Shared/`)** types are compiled into **both** the app and the
  widget extension.

```
View  ──calls──▶  Service (pure logic + side effects)  ──reads/writes──▶  Model / Storage
  ▲                                                                          │
  └───────────────────────── @Query / @AppStorage / @Observable ◀───────────┘
```

## Directory structure
```
SalahTracker/
├── project.yml                     # XcodeGen spec (source of truth)
├── AGENTS.md                       # agent entry point
├── README.md                       # human setup guide
├── docs/                           # this documentation
├── Scripts/
│   ├── generate_icon.swift         # renders Assets AppIcon-1024.png (CoreGraphics)
│   └── generate_alarm.swift        # renders Resources/adhan.wav alarm chime
├── SalahTracker/                   # APP target sources
│   ├── App/SalahTrackerApp.swift   # @main, ModelContainer (in-memory under -uitesting)
│   ├── Models/
│   │   ├── Salah.swift             # enum of the 5 prayers (names, arabic, SF symbol, order)
│   │   ├── PrayerRecord.swift      # @Model — one completed prayer on one day (sparse)
│   │   └── AppSettings.swift       # CalculationMethodOption (12), MadhabOption (2)
│   ├── Services/
│   │   ├── PrayerTimeService.swift # Adhan wrapper: times(...) + qiblaDirection(...)
│   │   ├── LocationManager.swift   # @Observable: GPS + manual geocode + compass heading
│   │   ├── NotificationManager.swift # ReminderConfig, plan(), schedule(), refreshSchedule()
│   │   ├── StatisticsService.swift # StatsPeriod, PeriodStats, computeStats(...)
│   │   ├── DayLog.swift            # completedSalahs(in:on:)
│   │   ├── NextPrayer.swift        # select(todayTimes:tomorrowFajr:now:)
│   │   └── LiveActivityManager.swift # ActivityKit start/update/end (local, no push)
│   ├── Shared/                     # compiled into APP **and** WIDGET
│   │   ├── SalahSnapshot.swift     # Codable snapshot + SalahSharedStore (UserDefaults suite)
│   │   └── SalahActivityAttributes.swift # ActivityAttributes for the Live Activity
│   ├── Views/
│   │   ├── RootView.swift          # TabView (Today / Statistics / Qibla / Settings)
│   │   ├── Today/{TodayView, PrayerRowView, DailyProgressRing}.swift
│   │   ├── Statistics/StatisticsView.swift
│   │   ├── Qibla/QiblaView.swift
│   │   ├── Settings/SettingsView.swift
│   │   └── Components/ProgressBarView.swift
│   ├── Theme/Theme.swift           # accent (explicit green), per-salah colors, backgrounds
│   └── Resources/
│       ├── Assets.xcassets/        # AppIcon-1024.png, AccentColor
│       └── adhan.wav               # 20s alarm chime (bundled, used by alarm reminders)
├── SalahTrackerWidget/             # WIDGET extension sources
│   ├── SalahTrackerWidgetBundle.swift # @main WidgetBundle (widget + live activity)
│   ├── SalahTrackerWidget.swift    # StaticConfiguration + TimelineProvider
│   ├── SalahWidgetView.swift       # small/medium home-screen views
│   └── SalahLiveActivity.swift     # Lock Screen + Dynamic Island countdown
└── Tests/
    ├── Unit/                       # XCTest (see TESTING in FEATURES.md)
    └── UI/SalahTrackerUITests.swift
```

## Dependency injection
- `RootView` creates `@State private var location = LocationManager()` and injects it via
  `.environment(location)`. Child views read it with `@Environment(LocationManager.self)`.
- The SwiftData `ModelContainer` is attached in `SalahTrackerApp` via `.modelContainer(...)`.
  Views use `@Environment(\.modelContext)` and `@Query`.

## Data model
`PrayerRecord` (`@Model`):
| field | type | notes |
|---|---|---|
| `day` | `Date` | normalized to **start of day** (local) in `init` |
| `salahRaw` | `String` | `Salah.rawValue` |
| `isCompleted` | `Bool` | usually `true` (storage is sparse) |
| `completedAt` | `Date?` | when ticked |
| `salah` | computed | typed accessor |

**Sparse storage:** a record exists only once a prayer is ticked; un-ticking **deletes**
the record. "Completed for a day" = `DayLog.completedSalahs(in:on:)`.

## Settings (`@AppStorage` keys)
| Key | Type | Default | Used by |
|---|---|---|---|
| `calcMethod` | String (`CalculationMethodOption.rawValue`) | `muslimWorldLeague` | Today, Settings |
| `madhab` | String (`MadhabOption.rawValue`) | `shafi` | Today, Settings |
| `notificationsEnabled` | Bool | false | reminders (at prayer time) |
| `alarmEnabled` | Bool | false | at-time reminder uses adhan alarm sound |
| `preReminderEnabled` | Bool | false | "remind before prayer" |
| `preReminderMinutes` | Int | 10 | lead time (5/10/15/30) |
| `preReminderAlarm` | Bool | false | before-reminder uses alarm sound |
| `liveActivityEnabled` | Bool | false | Lock Screen countdown |

`LocationManager` also persists to **standard `UserDefaults`**: `loc_isManual`,
`loc_manualLat`, `loc_manualLon`, `loc_manualName`.

## Prayer-time data flow
```mermaid
flowchart LR
    GPS[LocationManager<br/>GPS / manual city] -->|effectiveCoordinate| SVC[PrayerTimeService.times]
    SET[Settings: method + madhab] --> SVC
    DATE[selectedDate / today] --> SVC
    SVC -->|Adhan calc| T[[Salah: Date]]
    T --> TODAY[TodayView rows + next prayer]
    T --> NOTIF[NotificationManager.schedule]
    T --> LIVE[LiveActivityManager + NextPrayer.select]
    TODAY -->|writeWidgetSnapshot| SNAP[SalahSharedStore<br/>shared UserDefaults]
    SNAP --> WIDGET[Home-screen widget]
```

## TodayView coordination (the busiest view)
`TodayView` is the hub. Key private members:
- `selectedDate` (`@State`) + a date navigator (◀ / DatePicker / ▶ / "Today") to log past days.
- `allRecords` (`@Query`) → `completed = DayLog.completedSalahs(in:on: selectedDate)`.
- `times` (`@State`) = `PrayerTimeService.times(for: selectedDate, ...)` (display).
- `recompute()` → recompute display times + `rescheduleToday()` + `writeWidgetSnapshot()` + `updateLiveActivity()`.
- `todayPrayerTimes()` always computes **today's** times (notifications/widget/live activity
  use today even while viewing a past day).
- Reminders/live activity are re-driven via `.onChange(of: reminderConfig)` /
  `.onChange(of: liveActivityEnabled)` / `.onChange(of: scenePhase)`.

## Widget data bridge
- App writes a `SalahSnapshot` (today's completed set + times) to a shared `UserDefaults`
  suite via `SalahSharedStore.save(...)`, then calls `WidgetCenter.shared.reloadAllTimelines()`.
- The widget reads it via `SalahSharedStore.load()`.
- ⚠️ This bridge needs an **App Group**, which was removed for free-account installs — so on
  a free-account device the widget shows the neutral `SalahSnapshot.empty` state. See
  [DECISIONS_AND_CONSTRAINTS.md](DECISIONS_AND_CONSTRAINTS.md).

## Live Activity bridge
- `SalahActivityAttributes` (in `Shared/`) is compiled into both targets; ActivityKit bridges
  the two processes by **type name + Codable** (this is why the file is in both targets).
- App: `LiveActivityManager.startOrUpdate(...)` (called from `TodayView.updateLiveActivity()`).
- Widget: `SalahLiveActivity` renders `Text(timerInterval:)` — a system-rendered countdown.
