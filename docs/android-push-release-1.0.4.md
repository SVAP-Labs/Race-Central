# Android release 1.0.4 (14): push notifications

**Who does this:** the project owner. **Date prepared:** 2026-12-23.
**File to upload:** `C:\Sai_WorkArea\12_ff\Race-Central-releases\race-central-1.0.4-14.aab`
(package `com.mycompany.racecontrol`, versionName `1.0.4`, versionCode `14`, 107 MB, signed with the upload key
SHA1 `F7:10:F3:EA:…:12:FA:43`). Built 2026-12-23 from `main` @ `f19fcc5`. Upload only this file.
Suggested tag for that commit (not created yet): `android-1.0.4-14` on `f19fcc5`.

The notification backend is already live (steps 1–6 of [push-notifications-setup.md](push-notifications-setup.md)).
A phone receives nothing until this version is installed and a driver has logged in and allowed notifications.

## 1. Privacy policy (before any release)

Fill the three placeholders in [store/privacy-policy.md](store/privacy-policy.md), then publish the text at
<https://ranbolt.com/RaceCentral_PrivacyPolicy>:

- [ ] `[DATE OF PUBLISHING]` (the "Last updated" date)
- [ ] `[ORGANISATION TO CONFIRM A PERIOD ...]` in section 5: how long event records are kept
- [ ] `[POSTAL ADDRESS, if required]` in section 10: add the address, or remove the placeholder
- [ ] Open the public URL and check the notification text is there and no `[...]` is left

## 2. Play Console

- [ ] **App content → Data safety:** re-read the answers. The notification token and the Firebase
  installation ID fall under **Device or other IDs**. If that type is not declared yet, add it:
  collected, purpose **App functionality**, encrypted in transit, can be deleted on request. Google's
  Firebase services process it on our behalf.
- [ ] Data safety also asks for an account deletion link. Check it is filled and that the page explains how
  to ask for deletion (section 6 of the policy does).
- [ ] **App bundle explorer:** check the highest versionCode listed is **below 14** (live is 1.0.3 (4); nothing else was released on Android). If 14 or higher is
  there, stop and ask for a new build number.

## 3. Internal testing

- [ ] **Testing → Internal testing → Create new release**, upload the `.aab`.
- [ ] Release notes, for example: `Race updates as notifications (new notices, entry approval, scrutiny
  status). New driver Home and Events screens. Event codes.`
- [ ] Install from the tester link on a real phone, ideally **Android 13 or newer**.

## 4. Test with the TEST logins and the TEST event only

Never post notices or approve entries on **live** events while testing, and never test with a real driver's
login.

| # | Do this | Expect |
|---|---|---|
| 1 | Log in as the **test driver** | Home shows "Get race updates" → **Allow** → system prompt → **Allow** (Android 12 and older: no question, notifications are already on) |
| 2 | SQL editor: `select platform, count(*) from public.device_tokens group by platform;` | 1 Android row |
| 3 | App in the background. Organiser app: approve the test driver's entry on the test event | **Entry approved**. Tap → Race Day |
| 4 | Organiser app: post a notice on the test event | **New notice · {event}**. Tap → Noticeboard |
| 5 | Swipe the app closed, post another notice, tap the notification | App starts, then opens the Noticeboard (may take a few seconds) |
| 6 | Scrutineer test login: vehicle scrutiny of the test driver, type remarks, **Scrutiny OK off**, Save | **Scrutineer remarks · Vehicle** |
| 7 | Same form: **Scrutiny OK on** + comments + signature, Save | **Vehicle scrutiny OK** |
| 8 | Driver scrutiny of the same driver: **Scrutiny OK**, Save | **Scrutiny complete** |
| 9 | Save the same form again without changes | Nothing |
| 10 | Keep the app **open**, repeat step 6 with new remarks | Message at the bottom of the screen, no system banner |
| 11 | Log out, repeat step 2 | The phone's row is gone |
| 12 | Log in again as the test driver, repeat step 2 | The row is back, with no question this time |

Steps 6 and 7 are done on a second device or the web app, so the driver stays logged in on the phone.

Also check on this build, because it carries all changes since the live 1.0.3: login and logout, guest
**Skip**, Home / Events / View Event, Register (MECO, IAME, JK sheets), add and remove an event code,
scrutiny forms, PDF sheets, camera and photo upload.

If nothing arrives, see "If a notification doesn't arrive" in
[push-notifications-setup.md](push-notifications-setup.md).

## 5. Production (staged)

- [ ] Promote the tested release to **Production** with a **staged rollout**: 10–20% first.
- [ ] After 1–2 days, check **Android vitals** (crashes, ANRs) and `send-push` logs, then raise to 50%, then 100%.
- [ ] Problem found: **Halt rollout** in Play Console. To stop all notifications at once, run
  `supabase/proposed/2026-12-20_n1_push_notifications_rollback.sql`.
- [ ] Don't raise the forced-update version (`app_version` in Firestore) until the rollout is at 100%.
- [ ] Never publish from FlutterFlow again.

## Known behaviour (not blockers)

- "Not now" is remembered: the app does not ask again. The driver can turn notifications on in
  **Android Settings → Apps → Race Central → Notifications**; the phone registers at the next app start.
- Notifications arrive in Android's default category (shown as "Miscellaneous"). They normally appear in the
  status bar without a pop-up banner.
- Tapping a notification while filling a form (app in the background) can leave the form and lose unsaved
  input, mainly for race-day notifications.

## iOS

iOS follows as **1.0.5** after App Review of iOS 1.0.4 (14), using the local branch `ios-push-ready` merged into `main`
(Mac build, push capabilities, TestFlight). Don't merge that branch before the review result.
