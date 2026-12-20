# iOS resubmission: 1.0.4 (14) — fix for App Review 5.1.1(v)

Steps on the Mac to build, test and resubmit the iPhone app. You can also open Claude Code on the Mac
in this repo and ask it to work through this file.

## Why
Apple rejected **iOS 1.0.3 (13)** under guideline **5.1.1(v)**: the app asked people to log in before
they could see any content. Until a new build is submitted, Apple accepts nothing else for the app.

## What is in this build
- **Guest mode.** The app still opens on the Login screen. A **Skip** button in the top-right corner of
  Login and Create Account opens a read-only **List of events open** (cover image, name, dates, place).
  Each card shows **Log in to register**.
  Registering and everything else still needs an account.
- **Upcoming Events (logged in):** when registration for an event has ended, the card shows **Registration
  Closed** where the Register button used to be.
- **All newer work** on `migration_to_flutter` since 1.0.3 (scrutiny hub counts and search, driver scrutiny
  status on Race Day, scrutiny fixes, "No internet" bar, race history, location usage text, and more).
- **No push notifications on iOS.** The code is in the app but switched off for iOS
  (`kIosPushEnabled = false` in `lib/backend/push/push_notifications.dart`). Drivers will **not** see a
  notification permission prompt. Notifications come in a later version.
- Android is not part of this submission.

---

## 1. Get the latest code
```bash
git checkout migration_to_flutter
git pull
flutter pub get
cd ios && LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 pod install && cd ..
```
Check:
- `git log --oneline -3` shows the latest guest-mode commits (Skip, iOS push off).
- `flutter --version` matches the Windows machine (3.47.6).

## 2. Do NOT add the push capabilities
Skip `docs/mac-tasks-ios-push.md` for this build. In Xcode → Runner → **Signing & Capabilities** there should
be **no** Push Notifications and **no** Background Modes capability. Leave `Runner.entitlements` empty.

After the upload Apple may email a warning **ITMS-90078 "Missing Push Notification Entitlement"**, because the
Firebase Messaging library is in the app. It is only a warning: the upload still goes through and review is
not affected. Ignore it for this version.

## 3. Check the version
- `pubspec.yaml` says `version: 1.0.4+14`. Build **14** is above the rejected build 13, so it is accepted.
- `open ios/Runner.xcworkspace` (the workspace, not `.xcodeproj`) → Runner target → **General**: Version
  `1.0.4`, Build `14`. If Xcode shows something else, run `flutter build ios --release` once and check again.

## 4. Test on a real iPhone
Install a release build on your iPhone (from Xcode with the Release scheme, or through TestFlight after step 5).
Use the official demo logins on the demo event only, never real drivers or a live event.

Guest mode (the part Apple will look at):
- [ ] Delete the app first, then a fresh install opens on the **Login** screen.
- [ ] **Skip** is visible in the top-right corner of **Login** and of **Create Account**.
- [ ] Skip opens **List of events open** with the Race Central banner; events load; pull down refreshes.
- [ ] Every event card shows **Log in to register**; it goes back to Login, with no spinner left on the
      button.
- [ ] No other screen opens without logging in.

Normal app:
- [ ] Demo **Driver** login: events list, registration, scrutiny forms, results work. **No notification
      prompt appears.**
- [ ] Upcoming Events: an event whose registration has ended shows **Registration Closed** instead of the
      Register button; an open one still shows **Register for Event**.
- [ ] Demo **Scrutineer** login: scrutiny list, sealing, weighment work.
- [ ] Account delete works with the spare "delete-test" Driver (recreate it afterwards if needed; see
      `docs/store/app-review-notes.md`).
- [ ] Camera / photo library permission prompts show their explanation text.

## 5. Archive and upload
1. Xcode: choose **Any iOS Device (arm64)** as the target.
2. **Product → Archive**.
3. In the Organizer: **Distribute App → App Store Connect → Upload**, keep the default options.
4. Wait until App Store Connect shows build **1.0.4 (14)** as processed (usually 10–30 minutes; you get an email).

## 6. App Store Connect
1. Open the app → **iOS App** → the rejected version **1.0.3**.
2. Change the version number from **1.0.3** to **1.0.4**. Apple allows this because 1.0.3 was never
   approved. The build must have the same version as this page.
3. **Build** section: remove build 13, then add build **1.0.4 (14)**. Answer the export compliance question
   the same way as before.
4. **App Review Information → Notes**: add this line at the top (keep the demo logins there, and check they
   still work):
   > Guest access: on the login screen, tap **Skip** (top-right) to browse public events without an account.
5. **What's New in This Version**: for example
   > You can now browse upcoming events without an account. Tap Skip on the login screen.
6. **App Privacy**: no change needed for this version (no push notifications).
7. Screenshots: optional. You may add one of the guest events list.

## 7. Reply and resubmit
1. Open **Resolution Center** (App Review → the rejection message) and reply:
   > Thank you for the review. We have updated the app so that content is available without an account.
   > On the login screen, tap **Skip** (top-right) to browse all public events without logging in or
   > registering. An account is only needed to register for an event, because registration collects the
   > driver's and vehicle details for the organiser. This is in build 1.0.4 (14).
2. Back on the version page, click **Add for Review**, then **Submit for Review**.
3. Optional: request an **expedited review** again (App Store Connect → Contact Us → App Review), giving
   the reason (fix for a rejected version, drivers waiting to register for upcoming events).

## 8. After submitting
- Tell Claude Code to update `.claude/memory/tasks.md` (tasks **G1** and **P4**) with the date submitted and
  then the review result.
- If approved: release 1.0.4. Push notifications follow in the next version: steps 7–10 of
  `docs/push-notifications-setup.md`, then set `kIosPushEnabled = true`.
- If rejected again: copy the full rejection text to Claude Code before changing anything.
