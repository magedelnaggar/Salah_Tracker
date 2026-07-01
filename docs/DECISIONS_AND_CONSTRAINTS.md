# Decisions & Constraints

The "why" behind the design, plus hard limits and gotchas a future agent must know.

## Platform / account constraints
- **Full Xcode is required** to build and deploy to a device (provides iOS SDK, simulators,
  signing). Command Line Tools alone are insufficient.
- **Free Apple ID (Personal Team)** capability limits:
  - ❌ **App Groups** — not available. This is why the widget's app↔app-extension data sharing
    is disabled on device (see below).
  - ❌ **Push, iCloud/CloudKit, Critical Alerts** — not available.
  - ✅ **Local notifications, Live Activities, CoreLocation, time-sensitive interruption level** — available.
  - ⏳ Apps expire after **7 days**; reinstall from Xcode to refresh.

## Key decisions
1. **XcodeGen over a hand-managed `.xcodeproj`.** `project.yml` is the source of truth; the
   `.xcodeproj` is generated and git-ignored. Always `xcodegen generate` after spec/file changes.
2. **SwiftData (`@Model PrayerRecord`), sparse storage.** A record exists only when a prayer is
   completed; un-ticking deletes it. Keeps the store small and "completed for a day" trivial.
3. **`Salah` enum name** (not `Prayer`) to avoid a clash with Adhan's `Prayer` type.
4. **Adhan for prayer times/Qibla** — astronomical, **offline**, no network/API. The only file
   importing `Adhan` is `PrayerTimeService` (isolation).
5. **No ViewModel layer.** Views own light state; logic lives in `Services/`. Side-effecting
   managers expose a **pure** function that is the unit-test surface.
6. **Settings via `@AppStorage`.** Simple, observable, shared across views.
7. **App Group removed** to let the app install on a free account (see next section).
8. **Live Activity is local-only** (no push) so it works on a free account.
9. **`Theme.accent` is an explicit green** (not the asset `AccentColor`) so the widget and Live
   Activity render the brand color without needing the app's asset catalog.
10. **Time-sensitive interruption level is set in code** (no entitlement) — harmless without the
    Time-Sensitive capability, beneficial if a paid team later adds it.

## The App Group / widget tradeoff (most important gotcha)
- The home-screen widget reads the app's data through a **shared `UserDefaults` suite**, which
  requires an **App Group** capability shared by the app and the widget extension.
- Free accounts can't provision App Groups → with the entitlement present, the **whole app fails
  to install** on a free-account device.
- **Decision:** the App Group entitlement was **removed** (and the orphaned `*.entitlements`
  files deleted) so the app installs on a free account. Consequence: on device the widget shows
  `SalahSnapshot.empty` ("Open the app to sync"); the timer/countdown Live Activity still works.
- **To re-enable widget live data (requires a paid account):** make a private/local deployment
  change that adds `entitlements` blocks with
  `com.apple.security.application-groups: [group.com.yourname.SalahTracker]` to **both** the app
  and widget targets, regenerate, and set a paid Team. Keep the public repo on placeholder
  identifiers; `SalahShared.appGroup` and the read/write code paths are already in place.

## Prayer-time accuracy (don't file this as a bug)
- Times are correct for the **active location + chosen method + madhab**. Mismatches with a
  mosque's published table are almost always:
  1. **Location** — on the simulator there's no GPS, so the app uses the **Makkah fallback**; on
     device you must allow location (or set a city manually).
  2. **Method** — e.g. **Cambridge Central Mosque uses Moonsighting.com** → set method
     **"Moonsighting Committee"**.
  3. **Madhab** — Cambridge's Asr is **Hanafi**.
  4. **Wrong column** — mosque tables list **"Begins"** (calculated) and **"Jama'at"** (the
     congregation time set by the mosque). The app computes **Begins**; Jama'at will never match.
  5. **High latitude / rounding** — a few minutes can remain at high latitudes in summer and from
     a mosque's precaution rounding.
- Only **Fajr/Isha** change much between methods; **Dhuhr/Maghrib/Sunrise** are method-independent;
  **Asr** changes with **madhab**.

## Alarm vs. real alarm
- Third-party apps **cannot** create Clock-style alarms that override silent/DND mode without the
  **Critical Alerts** entitlement (paid + Apple approval). The "alarm" here is a **time-sensitive
  notification with a long custom sound** (`adhan.wav`) — the standard prayer-app approach.

## Live Activity caveats
- The **countdown is system-rendered** (`Text(timerInterval:)`), so it ticks with the app closed.
- Without push (free account), the app must be opened to **roll over to the next prayer** and to
  **restart** after iOS auto-ends activities (~8h) — notably the long Isha→Fajr gap.
- `SalahActivityAttributes` lives in `Shared/` and is compiled into **both** targets; ActivityKit
  bridges app↔widget by **type name + Codable**, so the duplicate compilation is intentional.

## Environment quirks observed
- `xcodebuild test` has **hung** intermittently here (test runner, not the code). Prefer
  `xcodebuild build` for a quick compile check; run tests separately and Ctrl-C if a run hangs.
- **Simulator** has no GPS (Makkah fallback) and no magnetometer (Qibla shows direction-from-North).

## Verification status (as of this documentation)
- The batch through **pre-prayer reminders + date picker + manual city location** passed the full
  unit suite (green).
- **Qibla** and the **Live Activity** were added afterward; run a fresh `xcodebuild build`
  (+ unit tests) to confirm before shipping. The code was written to compile against iOS 17 APIs
  but had not been re-validated by a completed build at doc time due to the test-runner hang above.
