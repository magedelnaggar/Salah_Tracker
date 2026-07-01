# Salah Tracker 🕌

A native iOS app to **track your five daily prayers** and **build consistency** through
progress statistics, streaks, and prayer‑time reminders.

Built with **SwiftUI** + **SwiftData** (no server required — all data lives privately on your device).

---

## ✨ Features

### Today (the checklist)
- The five daily prayers — **Fajr, Dhuhr, Asr, Maghrib, Isha** — each with a tap‑to‑tick toggle.
- Today's **prayer times** for your current location.
- A **progress ring** showing how many of today's prayers you've completed.
- The **next prayer** and a live countdown.
- Haptic feedback when you tick a prayer.

### Statistics
- Switch between **Month (30d)**, **3 Months (90d)**, **6 Months (180d)**, and **Year (365d)**.
- **Overall completion percentage** with a progress bar.
- **Current streak** and **best streak** (consecutive days where all 5 are completed).
- A **bar chart** of completion per prayer (Swift Charts).
- A **detailed breakdown** with a progress bar and percentage for each prayer.

### Settings
- **Location** for accurate prayer times (on‑device only).
- **Calculation method** (Muslim World League, Umm al‑Qura, ISNA, Karachi, and more).
- **Asr madhab** (Shafi'i/Maliki/Hanbali or Hanafi).
- **Prayer‑time notifications** you can toggle on/off.

---

## ✅ Requirements

| Tool | Status | Notes |
|------|--------|-------|
| macOS | Required | |
| Homebrew | Recommended | Used to install XcodeGen |
| XcodeGen | Required | Generates the `.xcodeproj` from `project.yml` |
| **Xcode** | ⚠️ **Required — must be installed** | Needed to build, run, and deploy to your iPhone |
| Apple ID | Needed for device install | A **free** Apple ID works (see notes) |

> **You must install Xcode to build and run this app on a physical iPhone.**
> The Command Line Tools alone are not enough — Xcode provides the iOS SDK, the
> simulators, and on‑device code signing.

---

## 🚀 Getting Started

### 1. Install Xcode (one time, ~7–15 GB)
Open the **Mac App Store**, search for **Xcode**, and install it. Then run once:

```bash
sudo xcodebuild -license accept
xcodebuild -runFirstLaunch
```

(Optional, faster alternative using the `xcodes` CLI — still requires your Apple ID:)
```bash
brew install xcodesorg/made/xcodes
xcodes install --latest
```

### 2. (Re)generate the Xcode project
The `.xcodeproj` is generated locally and is not committed. Create or re-create it any time
after editing `project.yml`:

```bash
cd <repo-root>
xcodegen generate
```

### 3. Open the project
```bash
open SalahTracker.xcodeproj
```
On first open, Xcode will automatically download the **Adhan** Swift package
(used for prayer‑time calculations). Let it finish.

### 4. Run in the iOS Simulator (quick test)
- At the top of Xcode, pick a simulator (e.g. **iPhone 15**).
- Press **▶︎ Run** (`Cmd‑R`).

---

## 📱 Deploy to a Physical iPhone

1. **Connect** your iPhone with a cable and tap **Trust** on the phone.
2. In Xcode, select the **SalahTracker** target → **Signing & Capabilities** tab.
3. Check **Automatically manage signing**.
4. Set **Team** to your Apple ID (click *Add an Account…* if needed — a free account works).
5. Change the **Bundle Identifier** to something unique, e.g. `com.yourname.SalahTracker`.
   Keep real identifiers out of public commits; use placeholders in committed files.
6. At the top of Xcode, choose your **iPhone** as the run destination.
7. Press **▶︎ Run**.
8. On the iPhone, go to **Settings → General → VPN & Device Management**, tap your
   developer profile, and **Trust** it. Re‑launch the app.

> **Free Apple ID note:** apps signed with a free account expire after **7 days** and
> you can have a limited number installed at once. Re‑run from Xcode to refresh.
> A paid **Apple Developer Program** membership ($99/yr) removes the 7‑day limit and
> is required for the App Store.

---

## 🗂 Project Structure

```
SalahTracker/
├── project.yml                  # XcodeGen spec (source of truth for the project)
├── README.md
└── SalahTracker/
    ├── App/
    │   └── SalahTrackerApp.swift     # @main entry point + SwiftData container
    ├── Models/
    │   ├── Salah.swift               # The five prayers (enum)
    │   ├── PrayerRecord.swift        # SwiftData @Model (the "database")
    │   └── AppSettings.swift         # Calculation method & madhab options
    ├── Services/                     # The "back end"
    │   ├── PrayerTimeService.swift   # Prayer-time calculation (Adhan)
    │   ├── LocationManager.swift     # CoreLocation wrapper
    │   ├── NotificationManager.swift # Local prayer reminders
    │   └── StatisticsService.swift   # Streaks & completion math
    ├── Views/                        # The "front end" (SwiftUI)
    │   ├── RootView.swift            # Tab bar
    │   ├── Today/                    # Checklist, progress ring, prayer rows
    │   ├── Statistics/               # Charts, streaks, breakdown
    │   ├── Settings/                 # Configuration
    │   └── Components/               # Reusable progress bar
    ├── Theme/
    │   └── Theme.swift               # Colors & styling
    └── Resources/
        └── Assets.xcassets           # App icon slot + accent color
```

### Where is the "back end"?
This is a **local‑first** app: your prayer log is stored on‑device with **SwiftData**
(Apple's database framework). No account, no internet, fully private. The `Services/`
folder is the app's backend logic (prayer‑time math, statistics, notifications,
location). See **Future ideas** below for optional **iCloud sync**.

---

## 🔮 Suggested Features (great next steps)

- **iCloud sync** — back up and sync your log across iPhone/iPad (SwiftData + CloudKit).
- **Home‑screen & Lock‑screen widgets** — today's progress and next prayer at a glance.
- **Qibla compass** — direction to the Kaaba (the `PrayerTimeService.qiblaDirection` helper is already included).
- **Hijri calendar** date display.
- **"Make‑up" (Qada) tracking** for missed prayers.
- **Jamaah / on‑time vs. late** logging, not just done/not‑done.
- **Adhan audio** notification with a chosen muezzin.
- **Apple Health / mindfulness** logging integration.
- **Tasbih counter** and daily adhkar checklist.
- **Ramadan mode** with Suhoor/Iftar times and fasting tracker (Adhan's `SunnahTimes` is available).
- **Friday (Jumu'ah)** reminders and a weekly summary.
- **App Lock** with Face ID for privacy.

---

## 🛠 Troubleshooting

- **"No account for team" / signing errors** → add your Apple ID in *Xcode → Settings → Accounts* and pick it under *Signing & Capabilities*.
- **"Untrusted Developer" on iPhone** → *Settings → General → VPN & Device Management → Trust*.
- **Package resolution stuck** → *File → Packages → Reset Package Caches* in Xcode.
- **App disappears after a week** → expected with a free Apple ID; re‑run from Xcode.
- **Prayer times look off** → set the correct **Calculation Method** and **Madhab** in Settings, and allow **Location**.

---

_May Allah accept your prayers._ 🤲
