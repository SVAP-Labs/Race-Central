# Race Central — task list

Single source for "what's next". Read this first when resuming work. Update it whenever a task is
added, started, finished or decided. Status: `DECIDE` (needs user decision) · `TODO` · `DOING` ·
`DONE (date)` · `DEFERRED`. Owner = agent that does the work; `qa-reviewer` reviews every code task.

## ▶ Resume here (2026-11-30)
- **DOING (2026-12-22): UI2 driver redesign + EV1 event codes** — code DONE, not committed: Home, Events, guest page,
  View Event sheet, the 3 Register sheets, event codes (`org_code`), registration opening date. Next: user tests on
  phone + web with the test Driver login (add/remove a code, Register in all 3 sheets, Registered tab, Skip page).
  Android/iOS not built yet; web build OK before the opening-date and sheet changes: rebuild before release.
  For the organisers (data, seen 2026-12-22): IAME Winter Cup R2 is `is_public = false`; JK Championship R4 has
  registration start 2027-01-15 after its end 2026-12-23, so Register would never show.
  Goes into the version after 1.0.4. Scrutineer screens in the same style: only after the user is happy with
  the driver side. Better cover photos needed from organisers (≥1200 px wide, no logos; now 585×310).
- **SUBMITTED 2026-12-21: iOS 1.0.4 (14) is "Waiting for Review"** (fixes 5.1.1(v) via G1 guest mode + 2.3.6 via
  Age Rating "Age Assurance" = No in App Store Connect). Next: record the review result here (G1, P4).
- **DONE (2026-12-21): G1 guest mode for App Review 5.1.1(v)** — iOS 1.0.3 (13) was REJECTED: the app
  required login before showing events. Code DONE: Login stays the start screen; **Skip** (top-right,
  transparent, shared `lib/components/guest_skip_button.dart`) on Login and Create Account opens public route
  `/guest-events` (`guest_events_page_widget.dart`): Race Central banner, "List of events open", read-only
  cards (cover, name, dates, place) with a metallic "Log in to register" (back to Login) on EVERY card —
  user 2026-12-21: no "Registration Closed" on the guest page (don't confuse guests).
  Logged-in **Upcoming Events** card: "Registration Closed" chip in place of the hidden Register button
  (`kUpcomingRegistrationClosedLabel`, user 2026-12-21). No event type, no
  Schedule/Track Info (user removed them 2026-12-21). Registration + everything else still
  need login. User checked on Chrome.
  **User decisions 2026-12-21:** resubmit iOS WITHOUT push — `kIosPushEnabled = false` in
  `lib/backend/push/push_notifications.dart` (no prompt, no token on iOS; Android unchanged); push follows in
  the next iOS version (N1 steps 7–10, then flip the flag). **iPhone resubmission only — no Android release now.**
  NEXT (Mac): follow `docs/ios-resubmission-1.0.4.md` — build 1.0.4 (14), test, upload, change the rejected
  App Store Connect version to 1.0.4, attach build 14, reply in Resolution Center, resubmit. Until then Apple
  accepts no other items.
- **2026-12-23 (user): Android first.** Push ships on Google Play as **1.0.4 (14)** (user: nothing was released on Android after live 1.0.3 (4)); checklist `docs/android-push-release-1.0.4.md`; iOS prepared on local branch `ios-push-ready` (167f50a), merge after 1.0.4 review. 
  2026-12-23: a 1.0.5 (15) .aab was built, then the user chose 1.0.4 (14) → rebuilt from `main` @ f19fcc5 as 1.0.4 (14): `C:\Sai_WorkArea\12_ff\Race-Central-releases\race-central-1.0.4-14.aab` (not uploaded yet).
- **DOING (2026-12-20): N1 push notifications** — Supabase design (decisions.md 2026-12-20); ships in the next
  store release. Go-live follows `docs/push-notifications-setup.md`. **ON HOLD by user at step 7 (2026-12-20).**
  Steps 1–6 DONE and verified: secret; service account `race-central-push` (FCM API Admin only); Supabase
  secrets; both Edge Functions ACTIVE (verify_jwt off, smoke tests OK); Vault secret + forward SQL applied
  (4 triggers, `device_tokens` locked, 0 tokens); APNs key "Race Central Push" uploaded to Firebase.
  NEXT: step 7 on the Mac, per `docs/mac-tasks-ios-push.md` (entitlements `aps-environment`, Info.plist
  `UIBackgroundModes` remote-notification, Podfile.lock); then step 8 publish privacy policy (fill date,
  retention, address), step 9 version bump + builds, step 10 test with test logins on the test event.
  Optional, unanswered: clean up the old FlutterFlow service accounts/keys; open point 2 (does
  `notice_severity` mean urgent?). Later: results (5), Profile on/off switch, web push.
- **DONE 2026-12-20 (committed 78df79e):** hub status counts (OK / In Progress / Pending) +
  search by entry number or driver name; driver Race Day card shows Vehicle/Driver scrutiny status + scrutineer
  remarks. SKIPPED by user: "My next session" (timetable data not reliable yet).
- **DONE 2026-12-08 (code): M1 light motion system** (ui-designer; QA PASS with notes, 784 tests, analyze
  0/39/6) — page transitions, button press, skeletons + entrance on entry list/notice board/results, message
  icon pop/shake. Speedometer.json untouched (user). User checked on Chrome 2026-12-08: OK (also Profile back fix OK). NEXT: APK check. Form feedback (tick, shake +
  scroll, messages) DONE 2026-12-09 (committed 2070f0b; all reps OK, QA PASS, 892 tests) — user tests on the test
  event. DECIDE: touring Submit message wording (Make/Model vs 'FMSCI Homologation Number'). TODO: skeletons on more pages.
- **DONE 2026-12-04 (code): iOS Photos permission prompt** before the gallery opens (iOS only; Podfile
  macros fixed). User verifies on the Mac/TestFlight (pod install, fresh install) — see project-log 2026-12-04.
- **Done 2026-11-30:** kart U15 helmet age now from `app_users.dob` (`ageOnDate`/`kartDriverAge` in
  driver_scrutiny_helpers.dart, form `_ageOf`; stored age only without dob, 0 = unknown); PG (9)
  visuals kept; no reject state (decisions.md 2026-11-30). QA PASS with notes (490 tests, analyze 0/39/6). User: app check-list for PG (9) in project-log.
- **DONE 2026-11-30: scrutiny form rules** (decisions.md): Check all (8 forms), scrutineer signature
  required only when saving with Scrutiny OK on (5 vehicle forms), driver locked once approved
  (scrutineer never). scrutineer OK, QA PASS (504 tests, analyze 0/39/6). 1M4W NULL isSubmited crash
  fixed. User checks in the app (check-list in project-log 2026-11-30).
- **Done 2026-11-30:** driver forms: approving needs the driver signature
  (`kDriverSignatureRequiredMessage`). **Open:** C5 check lists (organisers). Look-only: some locked driver checkboxes/switches look enabled (ui-designer later).
- **2026-11-30 user:** driver + kart scrutiny forms and profile page DONE (user). Now: scrutiny list
  page (WithADropPage) compact layout — downloads → card header menu, one-row pinned filters. Done; user checks in app.
- **NEW TARGET (user 2026-11-30): store release** — web + Play Store (already live, update) + App
  Store (first submission). RL1 audit DONE → `.claude/memory/release-checklist.md` (code items await
  user OK; user items: keystore, versionCode, privacy policy, demo logins, iPad). SC2 JK sheets: spec
  in scrutineer/printable-sheets.md; PARKED until the user's team decides the homologation box (HIGH
  PRIO); Levitas: no turbo row. Still open: Q3 NULL type→touring, Q4 2W labels, Q5 headers, touring
  ticks fix.
- **NEXT (user plan 2026-11-30): TestFlight first, from the Mac.** Continue the App Store work in a
  session on the Mac: bump build number in pubspec (above the rejected iOS build and live Play
  versionCode), pod install, Archive + Privacy Report, upload, TestFlight on iPhone (camera/photo
  prompts, no location prompt, tester sees demo event, account delete). Submission steps after that
  (privacy policy URL, App Privacy, screenshots, review notes, recording) in `release-checklist.md` /
  `docs/store/app-review-notes.md`. Demo data still to finish: category types, approved demo entry,
  delete-test login (RL3).
- **Play Store (2026-12-02):** Android icon + manifest clean-up DONE (B4/B5); blocked on user for B1/B2
  (keystore, live versionCode + package name). Plan: Internal testing first, Production after TestFlight.
- **DONE in code 2026-11-30: App Store fixes** A1/A2/A7/A8/A9 (verify on the Mac), A3 delete account
  (QA PASS; user tests reauth on web/APK) — see `release-checklist.md`. Open for user: keystore +
  versionCode (B1/B2), privacy policy, demo logins.
- **DONE 2026-12-05 (code): PG (10) MECO entry form** — approved fixes (A, C, M1, M4, M5, M16) +
  QA follow-up (failed re-read keeps last entry); meco OK, QA PASS (654 tests, analyze 0/45). User
  checks on the test event (check-list in project-log 2026-12-05).
  Follow-up round 2026-12-05 DONE in code (flutter-dev): M9 free "0" fee passes the payment step,
  M10 Submit sends typed remarks, M18 Option 1 / no-numbers message, M20 case normalised at save on
  all platforms, MD6 2 Set Tyres case-insensitive (672 tests, analyze 0/45). Kept: M11 "0", M12
  (B3), emergency phone split. Visual pass D (M21, M23–M28) DONE (ui-designer). Round 2 + D: meco OK
  with notes, QA PASS with notes (673 tests, analyze 0/45); locked page-4 Next arrow → onAccent
  (2026-12-06). Committed by user (fa089f2); user tests on the test event (check-list in project-log).
- **DOING 2026-12-06: PG (11) event info pages** (event details, schedule, regulations, notice board,
  PDF viewer, entry list, results/track info, live timing, streaming) — review list E1-E25 delivered
  (project-log 2026-12-06). Round 1 (E1-E9, E12, E13, E15-E17 + app-wide placeholder sweep) DONE by
  flutter-dev 2026-12-06; QA PASS with notes (691 tests, analyze 0/45). E3 changed by user: flag not
  used, all existing result rows shown; race without rows -> "Results are yet to be published." (orchestrator,
  analyze 0/45, page tests pass). User checks on the test event.
- **DOING 2026-12-06: WS4 weighment sheet Min Weight column** (decisions.md 2026-12-06) — flutter-dev
  DONE 2026-12-06 (project-log; helper `lib/custom_code/weighment_sheet_helpers.dart` + tests);
  scrutineer OK with notes, QA PASS with notes (704 tests, analyze 0/45); no duplicate scrutiny rows
  in DB. User 2026-12-06: header "Minimum Weight:" line removed (column only); event / category / race
  lines centred (also when wrapping). NEXT: user prints a test race.
- **TESTING (user 2026-12-06): TA1 tyre lots move from the organiser app to the scrutineer.** Scrutineer:
  (1) register lots by scanning tyres (phone camera or barcode-scanner gun), (2) assign a lot to a comp no
  manually, (3) cross-check on track that a kart runs its assigned tyres. Same tables `tyre_lots` +
  `tyre_lot_tyres` (organiser module "Race Manage Pro": max 3 batches x 4 tyres, Race/Practice, barcode unique
  per event, lot no unique per event+category). Reference bundle from the user (organiser code, Riverpod —
  do NOT add Riverpod; port logic only). New dependency: mobile_scanner. User answers in decisions.md 2026-12-06.
  Spec `.claude/agent-memory/scrutineer/tyre-lots-spec.md`; mobile_scanner 7.5.0 = GO (release-platform).
  User answers 2026-12-06 in decisions.md. BUILT 2026-12-06 (tyre_lots_page/, driver_tyres_sheet.dart;
  MECO + scrutineer OK, QA PASS with notes, 8 review fixes applied, 744 tests, analyze 45, web build OK).
  Tyres button under Weighment (user). NEXT: user tests on Android with the test event (camera, gun,
  assign race, '' guard filter). Allocation sheet ON HOLD. Not on the iOS app. Engine seals later.
- **Play Store 2026-12-06:** B1 signing wired; `android/key.properties` filled from the FlutterFlow keystore
  (git-ignored; keystore still in Downloads — user to move + back up). Upload cert SHA1 F7:10:F3:EA:…:12:FA:43.
  B2: live Play 1.0.3 (4) → pubspec 1.0.4+14; signed .aab built 2026-12-06 (incl. uncommitted PG 11
  work). NEXT: user uploads to Internal testing, tests on a phone, then Production. Never publish from FlutterFlow again.
  Later: E10, E11, E14, E18, E19, visuals E20-E22.

- **DONE in code 2026-12-19: registration deadline** — end date open until 23:59 IST; unfinished entries
  after the deadline show "Registration Closed - Contact Organiser" (decisions.md 2026-12-19). QA PASS with notes (962 tests). User checks in
  the app; organisers enter the real last day from now on.

## Previous handoff (2026-11-29, session ended on token limit)
- **FIRST on resume: PG (9) driver scrutiny forms — only `qa-reviewer` still to (re-)run** (update maps
  vs HEAD, kart U15 values for age <15 / >=15 / null, adult duplicate-gear path, busy/mounted, helper
  move didn't change vehicle forms; 484 tests / analyze 0/39/6 by developer). Already received
  2026-11-29: scrutineer OK, jk OK, iame OK (all 8 Winter Cup drivers have app_users.age), meco OK
  with notes. Then give the user the app check-list (project-log "PG (9) ... implemented") + ask OK
  for unasked visuals (focus border teal → blue, bigger checkboxes).
- **User decision (from meco):** `app_users.age` is a STORED integer this app never writes; 93 of 333
  users with a dob have a stale age, 15 cross the U15 line (14 shown U15 though now 15+), 8 have age 0
  (→ U15), 35 no age. Option: derive kart U15 from `app_users.dob` instead (behaviour change).
- **Note for the user:** old RE 2W rows show standard text in serial boxes / shoes text in gloves until
  re-saved (expected, DS14); unknown age + driver had only a U15 helmet → could save null (scrutineer
  note 2, low).
- **PG (8) vehicle + kart scrutiny forms: DONE, QA PASS** (scrutineer + jk OK). User checks in the app
  (check-list in project-log "PG (8) ... implemented"). Kart visuals kept (user).
- **Open for the user (vehicle + driver forms, C rules):** C1 reject state, C2 pass gates (pass before
  submit / unticked items / no signature), C3 remarks→OK-switch gate, C4 read-only after submit/pass,
  C5 check lists (F4 has no fire extinguisher — ask organiser), DS20 per-form required standards (2W
  none).
- **VC1 column migration DEFERRED** until after the next events (1 IAME + 2 JK next month); full map
  in `.claude/memory/vc1-column-map.md`; then also PDF/Excel to proper columns + prefill triggers.
- **Next after PG (9): MECO entry form** (old frame / bottom cut-off, no step header), then event info
  pages.
- **2026-11-29 (end): SH2 (scrutiny hub + weighment) and PR1 (profile + Create Profile follow-up)
  DONE, QA PASS (430 tests, analyze 0/69/6). User checks in the app — check-lists in project-log
  2026-11-29 "SH2 + PR1 implemented". User: no "Log out" button on the Create Profile error card (Try again
  only). Next per user: vehicle + kart scrutiny forms
  (scrutineer side), then MECO form; sealing pages parked (SL1).
- **Current work: page-by-page review (task PG).** For each page: list problems (bugs, UX, consistency)
  → user picks → fix → `qa-reviewer` → user checks via hot reload (VS Code "Race Central — Chrome",
  `.vscode/launch.json`). Done so far: (1) Landing splash + scrutineer home; (2) Login / Create account /
  Forgot password; (3) driver events list + Race Day + nav bars; (4) IAME form (steps 1+2, layout, payment
  proof, IA1 view-only); (5) JK form (A+B+C fixes, step header + team skip by `noTeamName`, visual pass D
  with event-colour accents) — all QA PASS 2026-11-29, user checks in the app (see project-log).
- **2026-11-29 (later): review lists for (6) scrutineer pages and (7) profile delivered; user picked
  (decisions.md 2026-11-29): task SH2 (hub + weighment) and PR1 (profile) — DONE. Sealing pages
  parked (SL1).**
- **NEXT (user, 2026-11-29): (6) Scrutineer pages, then (7) Profile page (`auth_2_edit_profile` +
  first-time Create Profile). MECO form postponed by the user — do it later**, then scrutiny forms and
  event info pages. Start each with the review list (use `scrutineer` agent for scrutineer pages).
- **Open items on done pages (not blocking):** JK D10 spacing pages 3–4; clear-icon tap targets; D12
  shared input decoration (all forms, later); JK Back button still filled (offered outlined); JK
  page-4 Save writes 'NA' to attachmentLink without a PDF (pre-existing, user decides); MECO form
  likely has the old frame (bottom cut-off) + no step header — check when reviewing it.
- **Rules learned this session:** entry-form accent = event `event_pColour` (fills) + mustard `#D4B91F`
  (JK titles); category flags `lot_CompNumber` / `noTeamName` drive JK behaviour; never drop a
  `font:` override whose weight differs from the base style (design-system.md).
- **Uncommitted work in the tree** (user reviews + commits): T1, T1c, R1, R2, R6, R7, W1 (2026-11-27)
  + splash fixes, OA1, pull-to-refresh, E6 launch configs, new agents/memory (2026-11-27/28) — see
  project-log. Proof: 200/200 unit tests; analyze 0 errors / 72 warnings / 6 infos (baseline).
- **Agents:** championship reps `meco-/iame-/jk-championship` + `scrutineer` (advise/verify, sonnet);
  `flutter-dev`, `qa-reviewer` on opus; rest sonnet. Field matrices (S0) drafted, user answers in
  decisions.md "S0 answers".
- **Waiting on the user:** link the 6 unlinked scrutineers + test Scrutineer login in `organiser_users`
  (role `scrutiny`) before deploying OA1; M1 manual check; E5 test logins; D3 web hosting; printable
  sheet details (SC1); B5/UP1 shared upload component (later).
- **Open bug tasks:** B2 (S0 leftovers), B3 (time stored 5h30 late — DONE in code 2026-12-07, QA PASS with notes 2026-12-07;
  record release date; plan: b3-timestamp-plan.md),
  (B4 IAME payment_amount and B6 IAME resubmit block: DONE 2026-11-28; B3 fixed for IAME
  registered_at only.)

## Decisions needed from the user
| ID | Decision | Notes |
|---|---|---|
| D3 | Web hosting after the FlutterFlow URL | Undecided |
| D5 | Long-term split of Firestore vs Supabase data | Roles + users live in Firestore today |
| D7 | Is FlutterFlow export into a feature frozen once its restructure starts? | Asked 2026-11-27 with D2; assume yes per feature until told otherwise |

Decided 2026-11-27: D1 (only login, create account, forgot password, terms are public), D2 (go step by
step), D4 (no dark mode — light only), D6 (no separate test DB — test in production with test
accounts). See `decisions.md`.

## Local test ("sim") environment — do first
Checked 2026-11-27 on the Windows PC: Chrome ✔, Android emulator `Pixel_6_API_Test` ✔, Node 22 ✔,
Firebase CLI 14.15 ✔, Supabase CLI 2.101 ✔, Docker ✘. Flutter is FlutterFlow's bundled SDK
(`AppData\Roaming\FlutterFlow\flutterflow\flutter`, channel "user-branch"). Android SDK 34 installed but
app compiles against SDK 36; licences not accepted; `java` on PATH is JDK 11 (AGP 8.11 needs JDK 17+).

| ID | Task | Owner | Status |
|---|---|---|---|
| E1 | Use the existing official Flutter clone at `C:\Installation\flutter` (was 3.35.7, not on PATH): `git checkout 3.47.6` to match FlutterFlow's SDK, put its `bin` on PATH instead of FlutterFlow's; same version on the Mac. Upgrade to latest stable (3.50.1 on 2026-11-27) later as a deliberate task with R4 | user | DONE (2026-11-27) on Windows; Mac still to match |
| E2 | Android toolchain: install `platforms;android-36` + `build-tools;36.0.0` (sdkmanager), accept licences; then `flutter doctor` clean. JDK already OK: Flutter `jdk-dir` = `C:\Program Files\Java\jdk-17` | user | DONE (2026-11-27) |
| E2b | Optional: add a recent emulator image (API 35/36) — current AVDs `Pixel_6_API_Test` / `Nexus_10_API_30` both use the Android 11 (API 30) image | user | TODO (optional) |
| E5 | Official test logins (≥1 Driver, ≥1 Scrutineer) + a test event, for the user's APK/web testing. Credentials kept by the user (password manager), never in the repo or memory. Agents don't use them | user | TODO |
| RL3 | Permanent demo setup for App Review + E5: `is_tester` flag + `demo_organiser_id` (Firestore), demo organiser's non-public events shown to testers only. Code DONE 2026-11-30. Setup 2026-11-30: demo organiser "Race Central Demo" + championship "RACE CENTRAL Demo" + event "Weekend Race 2026 - Test Event" (Karting, non-public, May 2027) done; tester Driver verified in Chrome (local run). Still TODO: category types on the 4 event categories, test Scrutineer (role + `scrutiny` link + is_tester), delete-test login, optional Racing demo event | agents + user | code DONE, setup PARTIAL |
| E6 | One-command run: VS Code launch configs for Chrome and the Android emulator (`.vscode/launch.json`) | release-platform | DONE (2026-11-27) |
| E7 | iOS Simulator on the Mac | user | TODO |
| E3/E4 | Separate test DB + test/live switch in code | — | DEFERRED (D6: no test copy for now) |

Testing writes to production: use only the E5 test accounts/event, never real drivers or live events.

## Safety net (before any refactor)
| ID | Task | Owner | Status |
|---|---|---|---|
| T1 | Unit tests: `custom_functions.dart`, custom actions, models/serialization (no backend) — 137 tests in `test/unit/` | qa-reviewer | DONE (2026-11-27) |
| T1e | Seams for custom actions: move pure helpers out of private `_xxx` functions so they can be unit-tested — first `force_update_check` `_isOlder`/`_parse` (DONE 2026-12-10 via AU1: app_update_policy.dart), gear-serial message formatting, sheet value helpers | flutter-dev → qa-reviewer | PARTIAL |
| AU1 | App updates: Play in-app update (immediate for forced, flexible for optional), optional prompt, re-check on resume / every 30 min (2026-12-10) | main session | DONE in code (iOS: native alert + App Store lookup, 2026-12-19); user tests on a Play-installed phone and on iPhone via the App Store/TestFlight; release process in release-checklist.md "Update rollout" |
| B1 | Suspected bugs found by T1 (pinned as `// BUG?:` in tests, not fixed) — user to decide: (a) `weightStatus` limit 9000 kg vs doc 5000 kg, and "NaN" → OK (used in driver weight row); (b) `isUrlPDF(null)` throws and matches ".pdf" anywhere in URL (used in IAME upload document); (c) `calculateAge` gives negative age for future DOB; (d) `getEntryNumbers` always [] and (e) `formatRacePosition` special codes dead — both unused | user decides → flutter-dev | DONE in code 2026-12-07 (a NaN→INVALID, 9000 kept; b isUrlPDF null-safe + extension; c no fix; d getEntryNumbers deleted; e formatRacePosition left) — QA PASS with notes 2026-12-07 |
| T1b | Component tests: shared components in `lib/components/`, custom widgets | qa-reviewer | TODO |
| T1c | Route guard tests: `role_guard_test.dart`, `nav_route_table_test.dart` (pins every route's requireAuth/allowedRoles), `nav_guard_router_test.dart` (go_router + fake auth) — 40 tests | qa-reviewer | DONE (2026-11-27) |
| T1d | Widget/integration tests for DB-heavy screens (registration, scrutiny, sealing) | qa-reviewer | TODO (after S2) |
| T2 | CI on push: `flutter analyze` + `flutter test` (+ `flutter build web`) | release-platform | TODO |

## Routing (go_router 12.1.3, 43 routes in `lib/flutter_flow/nav/nav.dart`)
| ID | Task | Owner | Status |
|---|---|---|---|
| R1 | Guards: every route requires login except login, create account, forgot password, terms (D1). Plus one central role redirect (Driver can't open Scrutineer routes and vice versa). Check the post-signup create-profile step and logout still work. Role check runs in the page (role-gate in FFRoute pageBuilder), not in go_router redirect, because the role loads after login | flutter-dev | DONE (2026-11-27), QA PASS; awaiting user manual check M1 |
| R2 | Turn off `debugLogDiagnostics` outside debug builds | flutter-dev | DONE (2026-11-27) |
| M1 | User manual check of R1/R6/R7 in Chrome with test logins: login as Driver & Scrutineer (also Google sign-in — watch for getting stuck on Login), logged-out deep link → login → back to page, browser refresh on restricted pages, wrong role by URL bounces home, scrutiny forms opened by Scrutineer still work, signup → create-profile → profile, logged-out public pages. Plus (R6/R7): Scrutineer Profile → Edit Profile → save → back arrow lands on Scrutineer home and role is still Scruitneer; Driver same path → events list; Scrutineer typing `/#/user-events-list` bounces home; new signup has role Driver in Firestore + Supabase | user | TODO |
| O1 | Ask/check: does the organiser web app assume every `app_users.role` is `Driver`? After R7 it can hold `Scruitneer`/`Sporting` when such a user saves Create Profile (rare path) | user | TODO |
| R6 | Fix (approved 2026-11-27): Auth2EditProfile back arrow (`auth2_edit_profile_widget.dart:185`) always goes to the Driver events list, also for Scrutineers. Scrutineer → ScruitneerLanding; Driver unchanged. Then tighten `/user-events-list` to `{Driver}` | flutter-dev → qa-reviewer | DONE (2026-11-27), QA PASS; awaiting M1 |
| R7 | Profile save keeps role (approved 2026-11-27): in `edit_profile_auth2_widget.dart` (~L1449 Supabase `app_users.role`, ~L1478 Firestore `role`) write the existing role (`currentUserDocument?.role`), falling back to Driver only when none. Edit Profile page already doesn't write role — leave it | flutter-dev → qa-reviewer | DONE (2026-11-27), QA PASS; awaiting M1 |
| W1 | Delete weight check (approved 2026-11-27, not used): `lib/weight_check/`, its route in nav.dart, export in `lib/index.dart`, and `lib/components/driver_weight_row_*` (only used by weight check). `functions.weightStatus` becomes unused (bug B1a then moot) | flutter-dev → qa-reviewer | DONE (2026-11-27), QA PASS; awaiting M1 |
| R3 | Split the route table into auth / driver / scrutineer route lists; route names as constants | flutter-dev | TODO (after T1) |
| R4 | Upgrade go_router to current major (together with other dependency upgrades) | release-platform | TODO (after T1, T2) |
| R5 | Dependency upgrade plan: 89 packages have newer incompatible majors (2026-11-27: go_router 12→18, firebase_* majors, supabase_flutter 2.12→2.18, google_sign_in 6→7, file_picker 10→13…) and pubspec has `dependency_overrides` (device_info_plus, http, intl, uuid, rxdart, webview_flutter*, font_awesome_flutter, page_transition). Upgrade in small groups with analyze + build + user app test; no upgrades before T1 | release-platform | TODO (after T1, T2) |
| Q1 | Clean up the 72 analyzer warnings (dead code, unused variables, unnecessary null checks) — behaviour-neutral | flutter-dev | TODO (low priority) |

## Restructure (step by step — never big-bang; follow "Consolidation rules" in CLAUDE.md)
| ID | Task | Owner | Status |
|---|---|---|---|
| S0 | Field matrix for each consolidation target: per variant, list every field, validation, default, Supabase write and PDF/Excel output — user signs off before S3–S5. Registration matrices kept by the championship agents (`.claude/agent-memory/<family>-championship/field-matrix.md`), scrutiny by `scrutineer` | meco/iame/jk-championship + scrutineer (supabase-data helps) | Registration matrices DRAFTED (2026-11-27, from 0b4ee9a: MECO 39 rows, IAME 43, JK 58) — awaiting user sign-off + answers to each §9; scrutiny matrix TODO |
| B2 | Remaining S0 quirks: all checked; items 1, 3, 4 fixed; number-rule check done 2026-12-07 (decisions.md 2026-12-07). Only leftover: JK round-1 should show the full range (RPC `get_available_entry_numbers_string` hides other drivers' numbers) — SQL proposal before next season's JK round 1, check organiser-app impact | supabase-data → user applies | DEFERRED (next JK season) |
| EC1 | **Auto "event completed" job in Supabase (user 2026-12-11).** After an event ends, set `event_registrations."isEventCompleted" = true` for its registrations (driver home lists `isEventCompleted=false`; stale rows kept finished events on the home page → FF-build crash 2026-12-11, see decisions.md). Plan: SQL proposal in `supabase/proposed/` (forward + rollback), applied by the user — enable `pg_cron` (available, not installed on 2026-12-11) + a daily job, e.g. after `"eventEndDate" < current_date` (IST) and/or `event_status='Completed'`; decide whether to also set `events.event_status='Completed'` and `event_categories."isEventCompleted"` (67 stale category rows on 2026-12-11). Check organiser-app impact first (it may set these itself / rely on them). Only touch rows still `false`; idempotent | supabase-data → user applies | PROPOSED 2026-12-12: `supabase/proposed/2026-12-12_ec1_event_completed_job.sql` (+ rollback). Findings: 0 stale registration rows today (already backfilled by someone), no DB trigger sets the flag, only app reader `driver_entries.dart:36`; setting `event_status='Completed'` locks race_logs/incidents/cases (trigger `block_when_event_completed`) — not recommended. User decided 2026-12-12: registrations only, day after end date, no status/category update. SQL FINAL — ON HOLD (user 2026-12-12: will run later). NEXT: user runs preview, applies in SQL editor, checks cron.job_run_details next morning; optional organiser-app check |
| EV1 | **Event access codes (user idea 2026-12-12, future).** Some organisers (sponsor conflicts, e.g. MRF vs JK Tyre) don't want their events listed next to others. Organiser marks an event "code only" + sets a code (e.g. `INKCR12026`); driver enters the code in the app → event card unlocked for that driver → registers as today. User clarified 2026-12-12: `is_public` keeps its meaning unchanged (event open/published); the code is an EXTRA filter on public events — EVERY public event has a code; driver list = public AND driver unlocked its code (no code entered → no events listed). Purpose: keep organisers' sponsors happy. Rollout: all live public events need codes before release; drivers' existing registrations must stay visible. Proposed design (2026-12-12, not yet confirmed): code on `race_championship` (per championship season; events link via `events.event_championship`), unlock saved LOCALLY on the device as a LIST of codes — a driver can enter several (JK + IAME → sees both) (user 2026-12-12: no new table; simple codes, re-entering is fine; re-enter the code on a new device / reinstall / cleared browser; registrations already keep registered events visible) — only DB change = code column on `race_championship`; events list shows public events of unlocked championships + events the driver is registered in; box "Enter the event code provided by your organiser". One code per organiser championship season (JK gives one code, IAME gives "IAME 2026"). Notes: don't reuse `is_public` (scrutineer list `scrutineer_access.dart:40` and tester demo `review_demo.dart` depend on it) — new column(s); it hides events from the list, it is not confidentiality while RLS is open (X1); organiser web app sets the code (shared DB, coordinate). Open: code per event or per championship, unlock kept after event, invite link/QR | user decides → supabase-data + flutter-dev + reps | DONE — user tested org codes in the app 2026-12-23 (working). App code committed in aeb9011 (`event_codes.dart`, `event_code_card.dart`); next: user tests in the app. User 2026-12-22: will set an org_code on EVERY championship (then a driver without a code sees only events they are registered for). **Final design (user 2026-12-22): the code is the existing `race_championship.org_code`; no Supabase change.** Championship without org_code = shown to every driver (on 2026-12-22: IAME SERIES, MECO MERITUS CUP). Guest page lists ALL public events, no code. Organisers must give drivers their code (Winter Cup: `IAMEWIN`) |
| HI1 | **Driver race history (user idea 2026-12-12).** Finished events leave Registered Events + Race Day (flag `isEventCompleted`, EC1) → driver needs a history. Plan proposed 2026-12-12 (chat): one "My Race History" page (Driver-only route), opened from the Race tab (link + "No race yet" empty state) and a Profile row; list by season, newest first; "past" = event end date < today (IST) OR isEventCompleted=true; tap → read-only past event (results, entry list, notice board, regulations, schedule, track info; no live timing/stream); phase 2: own result per race via `race_results.registration_id`; no DB change. **User decided 2026-12-13:** Race tab ONLY (no Profile row); only events whose end date has passed AND registration `approved`; past event view read-only, never opens the registration form; try to show the driver's own result on the card (race_results via registration_id) in this build | flutter-dev + ui-designer + reps + QA | DONE in code 2026-12-13 (QA PASS with notes, MECO/IAME OK w/ notes, JK OK; 956 tests, analyze 0/39/6) — user checks in app; approve 48dp past-event tiles + icon-only link on narrow phones (project-log 2026-12-13) |
| RR1 | **Race Requests (user spec 2026-12-14, NOT STARTED — don't build until user says).** Driver sends officials a request per session after the provisional result: 1 image (required) + optional note; sees own requests + status. Officials review in Race Manage PRO (out of scope). Backend exists: `race_requests` (all ids TEXT; driver inserts + reads only, never update/delete), BEFORE INSERT trigger `race_requests_check_window` (window from earliest provisional `result_publications` row, default 30 min; sets submitted_at/window_closes_at — don't send them; show its exception text verbatim). RLS wide open → always filter by driver. Fields from the driver's approved `event_registrations` row. IST times; web/Android/iOS; double-tap guard. No DB/data change without user OK (incl. test result_publications row). Schema checked 2026-12-14: result_publications.race_id is uuid (trigger casts to text); no bucket for requests; Firebase Storage rules allow only `users/{uid}/…`. **User decided 2026-12-14:** (1) Race tab gets a **"Driver Request"** button (with Driver/Vehicle Scrutiny) → new page; category already known → driver **chooses the race** (session) → raises request; live countdown top-right while open. (2) Status flow: **Raised → Submitted → Accepted / Rejected**; any other value = neutral chip. (3) **Unlimited requests** per session while the window is open. (4) Window not open → message "Provisional results are not yet released" + "Not opened yet". (5) Image: resize OK but must not spoil it (keep aspect, no upscaling, high quality — e.g. long edge ~2048, JPEG ~85-90; tune on device). **OPEN:** D1 storage — user decides (recommended: Firebase Storage `users/<uid>/race_requests/<event>/<race>/<reg>_<ts>.jpg`, no rule change; Supabase bucket needs SQL + adds an anon-writable bucket) · D5 re-opening the window after a revised provisional (trigger uses earliest publication) — user consults, keep open · D6 DB default status is 'received' but flow starts at 'Raised': either show 'received' as Raised in the app, or user changes the column default (DB change, user applies; check Race Manage PRO uses the same values + case) | flutter-dev + ui-designer + supabase-data + reps (meco/iame/jk) + QA | ON HOLD (user 2026-12-23): in discussion with organisers (they don't want easy complaint filing) — don't build |
| B3 | **Submit time stored 5h30 late.** Insert is stamped by trigger `event_registrations_stamp_times` (`now()`, correct), but Submit then writes `registered_at` from the app via `supaSerialize<DateTime>` (`lib/backend/supabase/database/row.dart:48`), which sends local time with no offset; Postgres (UTC session) reads 14:30 IST as 14:30 UTC (= 20:00 IST). Same pattern for every DateTime the app writes. Don't change `supaSerialize` globally without an audit: date-only columns (DOB, payment date) could shift a day if sent as UTC. Plan: audit DateTime columns → fix per column type → test. **Existing rows are never corrected** (user 2026-11-27: past data stays as is; Winter Cup is managed manually) | flutter-dev + supabase-data → qa-reviewer | DONE in code 2026-12-07 — QA PASS with notes 2026-12-07; payment dates = UTC day (option 1, 2026-12-07) — QA PASS 2026-12-07; record release date |
| PG | Page-by-page review + fix (user 2026-11-27): for each page list problems (bugs, UX, consistency) → user picks → fix → user checks via hot reload. Order and status tracked in project-log | orchestrator | DOING |
| OA1 | Scrutineer home shows only public events of organisers the user is linked to in `organiser_users` with role `scrutiny` (`lib/backend/supabase/scrutineer_access.dart`). Final design 2026-11-27 — Firebase role alone decides who is a scrutineer; no temporary scrutineers, no date window. **Before deploying:** organisers must link the 6 of 7 current scrutineers (+ test Scrutineer login) as `scrutiny`, and their `app_users.firebase_uid` must be set | flutter-dev → qa-reviewer | DONE (2026-11-27, QA PASS); awaiting user check + data links |
| SH2 | Scrutiny hub + weighment (user picks 2026-11-29): H1 list by `status='approved'`; H2 unknown category_type → message, no form; H3 refresh after returning from a form; H8 fewer per-card queries (same output); H6 PDF/Xls double-tap guard + message on failure; WS1 Cancel closes; WS2 Print guard + messages; hub/weighment messages → showAppMessage | flutter-dev → scrutineer verifies → qa-reviewer | DONE (2026-11-29; scrutineer OK, QA PASS) — user checks in app |
| PR1 | Profile (user picks 2026-11-29): E1 title loads saved value; E2 DOB picker cancel keeps DOB, opens at saved DOB; E3 form waits for the Firestore profile before filling; C1 Create Profile keeps saved DOB; support address admin@ranbolt.com; P1 delete: "Account deleted" + logout only after Firebase confirms, else error message and stay logged in | flutter-dev → qa-reviewer | DONE (2026-11-29, QA PASS; + Create Profile title/wait-for-doc) — user checks in app |
| VC1 | Vehicle scrutiny column misuse (user 2026-11-29): F4/touring/Levitas/2W/kart save fields into columns meant for other data (CC→exhaust_Rotax_No, min weight→exhaust_org_seal, turbo→spare_engine_shared, …). Step 1 full field→column list + readers + plan; step 2 user approves; code + SQL proposal (supabase/proposed/, user applies) | supabase-data → flutter-dev → qa-reviewer | DEFERRED (user 2026-11-29): after the next events (1 IAME + 2 JK); analysis in `.claude/memory/vc1-column-map.md`; then also PDF/Excel |
| SL1 | Sealing pages review items (parked by user 2026-11-29): SS1–SS11, KS1–KS14, ES1–ES9, SM1–SM6 — see project-log 2026-11-29 + scrutineer MEMORY.md | — | DEFERRED |
| SH1 | Scrutineer home: middle nav tab becomes the history page; its current content moves to another icon | ui-designer + flutter-dev | TODO (later, user) |
| B4 | IAME `payment_amount` hard-coded `'29200'`: must be entry fee (or late entry fee after `evenLateFeeDate`) + tyre fee + fuel fee, per category. Organiser web app reads it | flutter-dev → iame-championship verifies → qa-reviewer | DONE (2026-11-28, PG4: `iame_form_helpers.dart` entry/late fee + tyre + fuel) |
| B5 | Picker cancel wipes an already-uploaded file (JK ID proof + insurance PDF; check IAME payment proof). Approved 2026-11-27: cancelling keeps the previous file. Build it into UP1 | flutter-dev → qa-reviewer | DONE in code 2026-12-07 — QA PASS 2026-12-07 (only engine seal signatures wiped; project-log) |
| PG2 | Auth pages visual follow-up (user, 2026-11-28): I — gold-on-white link text, focus outline and checkbox tick are low contrast → links in `tertiary` blue, tick dark; J — "Welcome!!" alignment, typo "recieve", "Attention !!"/"e-mail ID ."/ALL-CAPS spam note wording, leftover FF comment, Forgot-password button style. Terms link stays the external privacy-policy URL (H) | flutter-dev | DONE (2026-11-28), on trial — user reviews in the app and may revert (patch kept outside repo) |
| IA1 | IAME form view-only once submitted: lock every field on all six pages when status != pending_submission (approved never opens the form; rejected already can't Save/Submit). Optional polish: locked checkbox keeps brand blue instead of disabled grey | flutter-dev → iame-championship verifies → qa-reviewer | DONE (2026-11-29; iame OK, QA PASS) — user checks in app |
| B6 | Rejected entries must not be resubmittable (user 2026-11-27). IAME shows Submit on a `rejected` entry (sets it back to `submitted`); MECO reachable by direct URL; check JK. Block Submit/edit when status is `rejected` | flutter-dev → championship agents verify → qa-reviewer | IAME + JK DONE; events list never opens rejected entries. MECO DONE in code 2026-12-05 (PG 10 M1): form refuses approved/rejected, Submit only for pending_submission, rejected red chip — meco OK, QA PASS; user checks in app |
| UP1 | One shared upload component for image + PDF, used across the whole app (uniform look and behaviour: pick, preview, replace, remove, cancel keeps previous file). Storage targets stay as today per form (JK ID proof → Firebase Storage) | ui-designer + flutter-dev → qa-reviewer | DOING (user 2026-12-23: go ahead) — step 1 inventory DONE 2026-12-23: `.claude/memory/up1-upload-inventory.md` (6 live spots: profile ×2, JK ID proof + insurance PDF, IAME payment proof, engine seal photo; no MECO). User 2026-12-23: build it with NO functional and NO Supabase changes (decisions.md). Step 0 (component + presets + tests) BUILT 2026-12-23 (1,177 tests), QA PASS with notes (double-decode crash fixed + test). Before later switches: source sheet uses ListTile rows → slim buttons (decision 2026-12-22, ui-designer); at J2 mention Remove ignored during upload, '-' when locked+empty, failure line stays, J2 file tile + View. Approved changes for the switch (decisions.md 2026-12-23): IAME one picture, replace warning, Remove until Submit on JK ID proof / JK insurance / IAME payment proof (replace only, no storage delete). P1 Edit Profile + P2 Create Profile SWITCHED 2026-12-23 (QA PASS, 1,199 tests; user checks in app incl. iOS Photos/HEIC). J1 JK ID proof + J2 JK insurance SWITCHED 2026-12-23 (jk OK with notes → J1 Remove busy guard added; QA PASS, 1,246 tests); source sheet now slim buttons; replace notice opt-in. Component fix: a finished upload reaches the parent even if the block was disposed (PageView page closed on Back) — found by iame rep. I1 IAME payment proof SWITCHED 2026-12-23 (iame OK with notes, QA PASS, 1,275 tests, analyze 41): one picture, Remove (Submit gate needs new file; Save write fallback unchanged), replace notice; 'Transcation' misspelling kept. All uncommitted. NEXT: user tests P1/P2/J1/J2/I1 in app; S1 engine seal ON HOLD (user 2026-12-23: don't work on the seal page until asked) |
| F1 | Next year: category age/weight limit checks; OK-Junior tyre text; store IAME medical answer (new column — SQL proposal); migrate JK ID proof from Firebase Storage | — | DEFERRED (user, 2026-11-27) |
| SC2 | Scrutiny PDF/Excel per JK category (user 2026-11-30): today one Touring-Car template prints for every category. Touring stays as is; F4, Levitas (onemake_4w), RE 2W get a sheet that mirrors their form (labels = what the form records, check list = the form's own items). Spec by scrutineer in `printable-sheets.md` | scrutineer → flutter-dev → jk-championship + scrutineer verify → qa-reviewer | DONE in code 2026-12-03 (F4 + Touring templates from the user, Levitas = Touring); user prints a test entry; 2W + karting templates to come (SC3) |
| SC3 | **WORK POINT (user 2026-11-30): Karting scrutiny sheet (MECO/IAME)** — kart entries still print the touring template (wrong labels, 22 touring item names against 17 kart checks). User will share the official karting sheet later; then spec + build like SC2 | user → scrutineer → flutter-dev | TODO (waiting for the karting sheet) |
| SC1 | Printable scrutiny sheets: record required content per sheet / championship in `.claude/agent-memory/scrutineer/printable-sheets.md`, then gap list vs. current PDF/Excel/weighment output → code tasks | user supplies details → scrutineer → flutter-dev | TODO (waiting for user's details) |
| S1 | Target layout: `lib/core/` (router, theme, auth, supabase client), `lib/features/<feature>/{data,ui}`, `lib/shared/widgets/`; move files without logic changes, one feature per step | flutter-dev | TODO (after T1) |
| S2 | Repository per domain (registration, scrutiny, sealing, weighment, events/results) replacing the 163 direct `XxxTable()` calls in 44 widget files | supabase-data + flutter-dev | TODO (after S1) |
| S3 | Registration: **keep one form per championship (IAME, JK, MECO, …)** — their data needs differ (racing collects much more than karting). Extract the shared sections (driver details, licence, gear serials, documents, payment, submit/validation) into reusable widgets; each championship form is composed of shared sections + its own sections. Adding a championship = composing sections, not copying a 10k-line page | flutter-dev → ui-designer | TODO (after S0, S2) |
| S4 | Vehicle scrutiny (kart / touring / open-wheel / two-wheeler / one-make 4W, ~34k lines, ~80% identical): same approach — shared sections + per-vehicle-type sections; merge into one config-driven form only where S0 proves the variants are truly identical | flutter-dev → ui-designer | TODO (after S0) |
| S5 | Driver scrutiny (adult / kart / two-wheel, ~11.6k lines): same approach as S4 | flutter-dev → ui-designer | TODO (after S0) |
| S6 | Split `karting_sealing_widget.dart` (14.8k lines) into components | flutter-dev | TODO (after T1) |
| S7 | Remove FlutterFlow runtime pieces (`flutter_flow/` helpers, FF serialization) once nothing uses them | flutter-dev | TODO (last) |

## UI
| ID | Task | Owner | Status |
|---|---|---|---|
| U1 | Define spacing, radii and shared components in `design-system.md` (proposal → user approval) | ui-designer | TODO |
| U3 | **Page template = reference UI (user 2026-12-22).** `lib/components/app_page.dart` (`AppPage`, header, cards, stat tiles); every restyled page uses it. First page: Track Info (new look + better layout, same data). Next pages: move other driver info pages (notice board, results, entry list, schedule, regulations…) onto `AppPage` one at a time | ui-designer → qa-reviewer | Template + Track Info DONE in code 2026-12-22 (QA PASS with notes; "No track image" card added). 2026-12-23: Schedule, Race Results, Regulations, Live Streaming also DONE in code (QA PASS with notes, 1,095 tests), uncommitted — user checks in app; podium top 3 gold APPROVED 2026-12-23. 2026-12-23: Notice Board + Entry List DONE in code (QA PASS after a11y fix, 1,116 tests). 2026-12-23: Live Timing DONE in code on new `AppPage.fill` (full-height web view, no scroll/fade/width cap; QA PASS with notes, 1,128 tests). All driver info pages done. Unused `schedule/race_card/` deleted 2026-12-23 (never referenced). Waiting: user checks in app + commits |
| U2 | Replace ~510 hard-coded colours with theme tokens, screen by screen (prefer screens being restructured anyway) | ui-designer | TODO (after U1) |

## Platform / release
| ID | Task | Owner | Status |
|---|---|---|---|
| P2 | After the first `pod install` on the Mac, commit `ios/Podfile.lock` | user | TODO |
| P3 | Set up web hosting | release-platform | DECIDE (D3) |
| P4 | **iOS next submission plan (user 2026-12-20).** iOS 1.0.3 (13) waited for App Review since 2026-12-05 (expedite requested 2026-12-20). **REJECTED 2026-12-20: guideline 5.1.1(v), login required before content → fix = G1 guest mode (2026-12-21); the REJECTED branch below applies.** **If that review is REJECTED:** fix the rejection reason AND ship all newer work in the same new build — everything on `migration_to_flutter` after 20c0a08 (pulled 2026-12-20 up to 78df79e: scrutiny hub counts/search + In Progress status, driver scrutiny status on Race Day, 2W/JK/kart scrutiny fixes, "No internet" bar (`connectivity_plus`), Supabase publishable key, registration deadline fix, race history, NSLocationWhenInUseUsageDescription for ITMS-90683). Steps: `flutter pub get` → `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 pod install` → build number above 13 → full app test (demo accounts) → upload → reply in Resolution Center → resubmit. **If APPROVED:** release 1.0.3, then ship the same changes as the next version. Never remove 1.0.3 from review just to add these | release-platform + user | SUBMITTED 2026-12-21 as 1.0.4 (14) → WAITING (on App Review) |

## Deferred
| ID | Task | Status |
|---|---|---|
| X1 | Supabase table security: Firebase→Supabase auth bridge, real RLS, SECURITY DEFINER fixes | DEFERRED (user, 2026-11-27) |
| L1 | Delete legacy organiser pages (`s_o_m_pages`, `admin_pages`, `UserRole.Sporting` flows) | DEFERRED (user schedules) |

## Done
| ID | Task | Date |
|---|---|---|
| — | Claude Code setup: CLAUDE.md, agents, /orchestrate, memory, settings, .gitignore | 2026-11-27 |
| D4 | Dark mode not needed. No code change: `main.dart` defines no `darkTheme`, so the app already always renders the light theme | 2026-11-27 |
