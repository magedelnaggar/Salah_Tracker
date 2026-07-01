# AGENTS.md — Salah Tracker

> Entry point for any coding agent or developer picking up this project.
> Read this first, then dive into [`docs/`](docs/) for depth.

## What this is
**Salah Tracker** is a native **iOS** app (SwiftUI + SwiftData) that helps a Muslim
user track their five daily prayers, see prayer times, build streaks, view progress
statistics, find the Qibla, and get reminders/alarms — fully **local-first** (no server,
works offline; prayer times are computed on-device).

- **Repo root:** this directory
- **Language/UI:** Swift 5 mode, SwiftUI, SwiftData (`@Model`), Swift Charts
- **Min iOS:** 17.0 · **Built with:** Xcode 26.x
- **Project generator:** **XcodeGen** — `project.yml` is the source of truth; the
  `.xcodeproj` is generated and git-ignored. **After editing `project.yml` or adding
  files, run `xcodegen generate`.**
- **Prayer-time engine:** [`adhan-swift`](https://github.com/batoulapps/adhan-swift) SPM package (astronomical, offline)

## Targets
| Target | Type | Purpose |
|---|---|---|
| `SalahTracker` | iOS app | The app |
| `SalahTrackerWidget` | app-extension | Home-screen widget + Live Activity |
| `SalahTrackerTests` | unit-test | XCTest unit tests (`Tests/Unit`) |
| `SalahTrackerUITests` | ui-testing | XCUITest (`Tests/UI`) |

Scheme `SalahTracker` wires the test targets (see `project.yml` → `schemes`).

## Fast orientation (where things live)
- App entry + DI: `SalahTracker/App/SalahTrackerApp.swift`, `SalahTracker/Views/RootView.swift`
- Tabs: `Views/Today`, `Views/Statistics`, `Views/Qibla`, `Views/Settings`
- Data model: `SalahTracker/Models/` (`Salah`, `PrayerRecord`, `AppSettings`)
- Business logic: `SalahTracker/Services/` (prayer times, location, notifications, stats, live activity)
- Shared app↔widget: `SalahTracker/Shared/` (`SalahSnapshot`, `SalahActivityAttributes`)
- Widget + Live Activity: `SalahTrackerWidget/`
- Tests: `Tests/Unit`, `Tests/UI`

A full feature→file map is in [`docs/FEATURES.md`](docs/FEATURES.md). Architecture and
data flow in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Build / run / test (commands)
```bash
cd <repo-root>
xcodegen generate                       # after any project.yml / file add

# Build for simulator (reliable)
xcodebuild build -scheme SalahTracker \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build

# Unit tests
xcodebuild test -scheme SalahTracker \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build \
  -only-testing:SalahTrackerTests
```
> ⚠️ `xcodebuild test` has hung intermittently in this dev environment. If a run hangs,
> Ctrl-C it and prefer `xcodebuild build` for a quick compile check; run tests separately.
> Pick a simulator that exists: `xcrun simctl list devices available | grep iPhone`.

Deploying to a physical iPhone, signing, and the **free Apple ID** limits are documented
in [`docs/BUILD_RUN_DEPLOY.md`](docs/BUILD_RUN_DEPLOY.md).

## Conventions
- **No ViewModel layer**: views own their light state; heavy logic lives in `Services/`
  as pure/static functions where possible (this is what's unit-tested).
- **Settings** are `@AppStorage` keys (see table in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)).
- **`Salah`** is the prayer enum (named to avoid clashing with Adhan's `Prayer`).
- **PrayerRecord storage is sparse**: a record exists only when a prayer is completed.
- **Testability**: side-effecting managers expose a **pure** function that's unit-tested
  (e.g. `NotificationManager.plan(...)`, `NextPrayer.select(...)`, `StatisticsService.computeStats(...)`,
  `LocationManager.resolve(...)`, `DayLog.completedSalahs(...)`).
- **UI testing hooks**: launch arg `-uitesting` ⇒ in-memory SwiftData + no location prompt.
  Accessibility ids: `dailyProgressCount`, `prayerRow_<salah>`, `statsPeriodPicker`.

## Public repo hygiene
- Do not commit credentials, private keys, API tokens, Apple ID emails, signing certificates,
  provisioning profiles, paid-team identifiers, real bundle IDs, App Group IDs, local usernames,
  absolute machine paths, device names, or personal location data.
- Keep committed bundle identifiers as placeholders (`com.yourname.*`). Any real Team, signing,
  bundle ID, or App Group setup should stay in local Xcode settings or another ignored local file.
- Keep generated/local artifacts out of source control: `SalahTracker.xcodeproj/`, `build/`,
  `DerivedData/`, `xcuserdata/`, `.xcresult`, and signing material are ignored.
- Use generic paths in documentation and scripts, such as `<repo-root>`, never a developer's
  home directory.
- Before publishing or committing, run a quick hygiene scan:
  ```bash
  rg -n --hidden --glob '!build/**' --glob '!SalahTracker.xcodeproj/**' \
    '(DEVELOPMENT[_]TEAM|PROVISIONING[_]PROFILE|CODE[_]SIGN[_]IDENTITY|/Users[/]|~[/]|@[A-Za-z0-9._%+-]+\\.[A-Za-z]{2,}|BEGIN .*PRIVATE[ ]KEY|api[_-]?key|client[_]s[e]cret|access[_]token|refresh[_]token|s[e]cret|p[a]ssword)'
  ```

## Hard constraints / gotchas (read before changing infra)
See [`docs/DECISIONS_AND_CONSTRAINTS.md`](docs/DECISIONS_AND_CONSTRAINTS.md) for the full list. Highlights:
- **Free Apple ID cannot use App Groups** → the home-screen widget can't read the app's
  data on device (shows a neutral state). The App Group was intentionally **removed** so the
  app installs on a free account. Re-adding it requires a **paid** account.
- **Live Activities DO work on a free account** (local, no push). Rollover to the next
  prayer happens when the app is opened (no push to advance it 24/7).
- **Bundle ids are placeholders** `com.yourname.*` — the developer must set their Team and
  unique ids in Xcode.
- Prayer times match a given mosque only with the **matching method + madhab + location**
  (e.g. Cambridge Central Mosque = Moonsighting Committee + Hanafi; compare its "Begins" column).

## Current status / backlog
- ✅ Implemented: prayer tracking, past-day logging (date picker), prayer times, statistics,
  at-time + before-prayer reminders with alarm sound, manual city location, Qibla compass,
  home-screen widget, Lock Screen Live Activity countdown, generated app icon + alarm sound.
- 🔬 Verification note: the batch through *pre-reminders / date picker / manual location*
  passed all unit tests. The most recent additions (**Qibla**, **Live Activity**) were added
  after that green run; run a fresh `xcodebuild build` to confirm before shipping.
- 💡 Suggested next: statistics upgrades (calendar heatmap, weekly trend, "perfect days",
  weakest-prayer callout — see `docs/FEATURES.md`), iCloud sync (needs paid), Qada/make-up
  tracking, Apple Watch app, localization (Arabic), Hijri date.
