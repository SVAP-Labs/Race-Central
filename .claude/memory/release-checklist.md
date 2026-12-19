# Store release checklist (RL1 audit, release-platform, 2026-11-30)

Target (user 2026-11-30): web + Play Store (update the live app) + App Store (first submission).
Build proof 2026-11-30: `flutter build web --release` OK; `flutter build apk --release` OK but signed
with the DEBUG key (not uploadable). iOS not built (Mac).

## Code / config changes (agents, after user OK; iOS items verified on the Mac)
| ID | Item | Status |
|---|---|---|
| A1 | Info.plist camera/photo texts say WHY (profile photo, registration documents, engine seal photos) | DONE 2026-11-30 (verify on Mac) |
| A2 | Remove unused location: 3 NSLocation* keys (Info.plist), `PERMISSION_LOCATION=1` in ios/Podfile, `locationPermission` in permissions_util.dart | DONE 2026-11-30; 2026-12-06 NSLocationWhenInUseUsageDescription added back (ITMS-90683 on build 13), location still never requested |
| A3 | Delete Account: dialog says which records are kept (Supabase app_users / registrations / results) + how to request full erasure; re-authenticate in-flow instead of "sign in again" error | DONE 2026-11-30 (QA PASS; user tests reauth on web/APK) |
| A7 | PrivacyInfo.xcprivacy: NSPrivacyTracking=false, NSPrivacyCollectedDataTypes, missing required-reason APIs (check Xcode Privacy Report) | DONE 2026-11-30 (verify on Mac) |
| A8 | Info.plist `ITSAppUsesNonExemptEncryption=false` | DONE 2026-11-30 (verify on Mac) |
| A9 | iPhone-only (user 2026-11-30): TARGETED_DEVICE_FAMILY=1 (3 configs), ~ipad orientations removed | DONE 2026-11-30 (verify on Mac) |
| B1 | android/app/build.gradle release uses `signingConfigs.debug` → `signingConfigs.release` + guard (needs key.properties + upload keystore from user) | DONE in code 2026-12-06: release signs with `signingConfigs.release` when `android/key.properties` exists (else debug). User has the FlutterFlow upload keystore (same key as the live app); keeps it at C:/keys/ (outside repo) and fills the git-ignored key.properties template |
| B2 | pubspec version `1.0.3+1` → build number above the live Play versionCode | DONE 2026-12-06: live Play = 1.0.3 (4), iOS 1.0.3 (13) in review → pubspec `1.0.4+14`. Signed .aab built (96.9 MB, upload cert SHA1 F7:10:…:12:FA:43 verified); user uploads to Internal testing |
| B4 | AndroidManifest: WRITE_EXTERNAL_STORAGE + requestLegacyExternalStorage dropped; camera + autofocus `required=false`; 16 KB page size OK (all 6 64-bit libs) | DONE 2026-12-02 (user checks uploads/sheets on a phone); .aab upload waits for B1/B2 |
| B5 | Android launcher icon was the Flutter default → Race Central legacy + adaptive icons (made with Pillow from app_launcher_icon.png; don't run flutter_launcher_icons, it overwrites the iOS set). Gemini watermark still in the source art | DONE 2026-12-02 (user checks on a phone) |
| N | Nice: remove unused sign_in_with_apple / google_sign_in / webviewx_plus; KGP warning | later |

Facts: Sign in with Apple NOT required (only email/password login is shown; Google sign-in code
unused — if a Google button is ever added, Apple sign-in becomes mandatory). Entitlements empty
(correct). targetSdk 36 / minSdk 24 OK. iOS target 15.0. Icons OK (1024 RGB, no alpha).
applicationId / bundle id `com.mycompany.racecontrol` (matches Firebase; keep). Payments are for
real-world events → no in-app purchase (guideline 3.1.3(e)); say so in review notes.

## User only
1. Play upload keystore (or Play Console upload-key reset) + current live versionCode.
2. Privacy policy (https://ranbolt.com/RaceCentral_PrivacyPolicy): data collected, records kept after
   account deletion + why + how long + erasure contact; account-deletion page URL (Play); support URL.
3. App Review demo logins (Driver + Scrutineer) + a visible test event.
4. Apple Developer: app record for the bundle id, signing team in Xcode, App Privacy label, age
   rating, screenshots; iPad decision (A9).
5. Play Data safety form; web hosting decision (D3) + Firebase Auth authorized domain.

## Data safety / App Privacy draft
Name, e-mail, phone/address/DOB/blood group/emergency contact (confirm fields), profile photo +
uploaded documents, signatures, payment proof — all linked to the user, shared with the event
organiser, for account/registration/safety. Firebase Performance diagnostics. No location, no ads,
no tracking, encrypted in transit, deletion available (with the kept-records note).

## RL2 (2026-11-30) edits done, verify on the Mac
A1/A2/A7/A8 applied (Info.plist, Podfile, PrivacyInfo.xcprivacy, permissions_util.dart). Privacy manifest declares
Name, Email, Phone, OtherUserContactInfo, Health (blood group, conservative), PhotosorVideos, OtherUserContent,
UserID, PerformanceData; all linked, no tracking. Mac: `pod install`, Archive, Product > Archive > Generate Privacy
Report, compare with App Store Connect App Privacy answers; add DiskSpace/SystemBootTime reasons only if Xcode warns.

## Apple 2.1 "Information Needed" (first submission, 2026-11-30)
Apple asked for: device screen recording (launch → register/login/delete, permission prompts), tested
devices + iOS, app description/audience, access instructions + demo logins (each role), external
services, regional differences, regulated-industry docs. Answers + recording script:
`docs/store/app-review-notes.md`. Privacy policy draft: `docs/store/privacy-policy.md` (user posts on
ranbolt.com; fill [ ] placeholders, retention period).

## Next Play release: 1.0.5 (15), planned 2026-12-20
First release that contains AU1. Live 1.0.4 (14), built 2026-12-06, has only the old dialog-only check:
no Play sheet, no optional prompt.
1. `pubspec.yaml` `version: 1.0.4+14` → `1.0.5+15`; `flutter build appbundle`.
2. Roll out as in "Update rollout" below (Internal testing → Production → Send for review).
3. On an Internal-testing phone: install 1.0.4 from Play, then confirm the 1.0.5 update appears
   (Play-installed only; sideloaded/debug builds get no Play answer).
4. When 1.0.5 is live at 100 %: Firestore `app_version.min_required_version` = `1.0.5` (1.0.4 users get
   the old blocking dialog → store) and `latest_version` = `1.0.5`. Not during an event weekend.
5. From 1.0.6 on, users get Play's in-app update sheet.

## Update rollout (AU1, 2026-12-10)
1. Upload .aab → Internal testing → install from Play on a phone, check with test logins.
2. Promote to Production → **Publishing overview → Send for review** (promoting alone only saves).
   Managed publishing is OFF: approved = live automatically. Staged rollout (20 → 50 → 100 %) for risky releases.
3. When "Available on Google Play" at 100 %: Firestore `app_version` → `latest_version` = new version
   (optional prompt + Play flexible update). Raise `min_required_version` only for a must-have fix, never
   during an event weekend, and only after 100 % rollout (else users are blocked with no update offered).
4. iOS (2026-12-19): the app asks Apple's lookup API for the live App Store version and only prompts
   for a version the App Store already has (forced only if it has `min_required_version`), so raising
   Firestore before Apple approves is safe for iOS. Store link comes from the lookup; `ios_store_url`
   is only a fallback. Lookup uses storefront `in` (`kAppStoreCountry`) and the runtime bundle id.
   Apple's lookup can lag a few hours after release. Native iOS alert: "Not Now" / "Update".
4b. Forced on Android (2026-12-19): Play's half sheet + blocking dialog -> "Restart now" (no way into the
   app until updated). Verify on an Internal-testing phone tomorrow.
5. DB changes must work with the old app version until min_required_version is raised (organiser app too).
