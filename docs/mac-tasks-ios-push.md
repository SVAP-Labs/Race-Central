# Mac tasks: iOS push notifications (go-live step 7)

Hand-off list for the Mac. Open Claude Code in this repo on the Mac and ask it to work through this
file. Steps 1–6 of [push-notifications-setup.md](push-notifications-setup.md) are already done
(Supabase functions, database triggers and the Apple push key in Firebase).

**Goal:** the iOS app may receive push notifications. Two capabilities need to be on: **Push
Notifications** and **Background Modes → Remote notifications**.

## Current state (checked on Windows, 2026-12-20)
- `ios/Runner/Runner.entitlements` exists but is empty (`<dict></dict>`).
- `project.pbxproj` already points all three build configs at it
  (`CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`). No pbxproj change should be needed.
- `ios/Runner/Info.plist` has no `UIBackgroundModes` key.
- `firebase_messaging` 16.7.1 is already in `pubspec.yaml`, so `pod install` must add `FirebaseMessaging`.

## Tasks

### 1. Get the latest code
```bash
git checkout migration_to_flutter
git pull
flutter pub get
cd ios && pod install && cd ..
```
Check: the `pod install` output lists `FirebaseMessaging`.

### 2. Add the two capabilities
Either do it in Xcode (preferred, because it also turns push on for the App ID) or edit the files
directly.

**In Xcode:** `open ios/Runner.xcworkspace` (the workspace, not `.xcodeproj`) → click **Runner**
(blue icon) → target **Runner** → **Signing & Capabilities**:
1. **+ Capability** → **Push Notifications**.
2. **+ Capability** → **Background Modes** → tick **Remote notifications** only.
3. The **Signing** section must show no red error. If it does, re-select the Team.

**Or by editing files** (the result must match what Xcode writes):
- `ios/Runner/Runner.entitlements`, inside `<dict>`:
  ```xml
  <key>aps-environment</key>
  <string>development</string>
  ```
  Leave it as `development`. When the app is archived for App Store or TestFlight, Xcode signs it with
  `production` automatically.
- `ios/Runner/Info.plist`, inside the top-level `<dict>`:
  ```xml
  <key>UIBackgroundModes</key>
  <array>
      <string>remote-notification</string>
  </array>
  ```
- If you edited the files, still open the workspace in Xcode once and look at Signing & Capabilities.
  Both capabilities should show, with no signing error. With automatic signing, Xcode then turns push on
  for the App ID.

### 3. Check that it builds
```bash
flutter build ios --release --no-codesign
```
It must finish without errors.

### 4. Review and commit
```bash
git status
git diff
```
Expected changes are **only**:
- `ios/Runner/Runner.entitlements` (adds `aps-environment`)
- `ios/Runner/Info.plist` (adds `UIBackgroundModes` → `remote-notification`)
- maybe `ios/Runner.xcodeproj/project.pbxproj` (Xcode capability bookkeeping)
- maybe `ios/Podfile.lock` (new FirebaseMessaging pods). Commit it as well (task P2).

If anything else changed (signing team, bundle id, `GoogleService-Info.plist`, version numbers), **stop
and ask the user** before committing. Never commit certificates, `.p8` keys or provisioning profiles.

```bash
git add ios/Runner/Runner.entitlements ios/Runner/Info.plist ios/Runner.xcodeproj/project.pbxproj ios/Podfile.lock
git commit -m "iOS: Push Notifications + Background Modes (remote notifications)"
git push
```
(`git add` on an unchanged file does nothing, so listing all four is fine.)

## After this
Back on Windows: step 8 (publish the privacy policy), step 9 (version bump and release builds), step 10
(test with the test logins on the test event). See [push-notifications-setup.md](push-notifications-setup.md).
