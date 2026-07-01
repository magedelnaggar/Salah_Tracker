# Build, Run & Deploy

## Prerequisites
- **macOS** with **Xcode** installed (full Xcode, not just Command Line Tools) and licensed:
  ```bash
  sudo xcodebuild -license accept
  sudo xcodebuild -runFirstLaunch
  xcodebuild -downloadPlatform iOS     # if the iOS Simulator runtime is missing
  ```
- **Homebrew** + **XcodeGen**: `brew install xcodegen`
- The **Adhan** SPM package resolves automatically on first build/open.

## Generate the Xcode project (required after spec/file changes)
```bash
cd <repo-root>
xcodegen generate
```
The `.xcodeproj` is generated from `project.yml` and is git-ignored. Folder-based sources mean
new files under `SalahTracker/` are picked up automatically on regenerate; new files for the
**widget** must be added to that target's `sources` list in `project.yml`.

## Build (fast, reliable)
```bash
xcodebuild build -project SalahTracker.xcodeproj -scheme SalahTracker \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build
```
Find an available simulator name first:
```bash
xcrun simctl list devices available | grep iPhone
```

## Run on the simulator (CLI)
```bash
DEVICE=$(xcrun simctl list devices available | grep -m1 'iPhone 17 ' | grep -oE '[0-9A-F-]{36}')
open -a Simulator
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" build/Build/Products/Debug-iphonesimulator/SalahTracker.app
xcrun simctl launch "$DEVICE" com.yourname.SalahTracker
```
(Or just open `SalahTracker.xcodeproj` in Xcode and press Run.)

## Tests
```bash
# Unit tests only (fast)
xcodebuild test -scheme SalahTracker \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build \
  -only-testing:SalahTrackerTests

# UI tests only
xcodebuild test -scheme SalahTracker \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build \
  -only-testing:SalahTrackerUITests
```
> ⚠️ `xcodebuild test` has **hung intermittently** in this environment (the test runner, not the
> code). If it hangs: Ctrl-C, then use `xcodebuild build` to confirm compilation and run tests
> again separately. UI tests need `-uitesting` handling which the app already implements.

## Deploy to a physical iPhone
1. **Connect** the iPhone (USB), unlock, tap **Trust**. Enable **Developer Mode**
   (Settings → Privacy & Security → Developer Mode) on iOS 16+.
2. In **Xcode → Settings → Accounts**, add your **Apple ID** (creates a free *Personal Team*
   + signing certificate — required; CLI signing alone won't set this up).
3. Project → for **each target** (`SalahTracker`, `SalahTrackerWidget`) → **Signing & Capabilities**:
   - ✅ Automatically manage signing
   - **Team** = your Personal Team
   - If "bundle identifier not available", change the `com.yourname.*` prefix to something unique
     in your local Xcode settings or another ignored local override. Keep committed files on
     placeholders for the public repository.
4. Select the device, **Run**. First run: trust the developer profile on the phone
   (Settings → General → VPN & Device Management → Trust).

### Free Apple ID limits (important)
- Apps signed with a free account **expire after 7 days** — re-run from Xcode to refresh.
- **App Groups are NOT available** on a free account → the home-screen widget can't read the
  app's data on device (shows a neutral state). The App Group was removed so the app installs;
  re-enabling requires a **paid** Apple Developer Program membership.
- **Live Activities, local notifications, location, Qibla** all work on a free account.

## Bundle identifiers (public placeholders)
| Target | Placeholder |
|---|---|
| App | `com.yourname.SalahTracker` |
| Widget | `com.yourname.SalahTracker.widget` |
| Unit tests | `com.yourname.SalahTrackerTests` |
| UI tests | `com.yourname.SalahTrackerUITests` |
| (former App Group) | `group.com.yourname.SalahTracker` — referenced in `SalahShared.appGroup` |
