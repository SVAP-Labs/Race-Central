# Project log

Newest first. Each entry: date, what changed, why, files, follow-ups.

## 2026-12-23 — UP1 shared upload component; profile photos switched (uncommitted)
- Inventory `.claude/memory/up1-upload-inventory.md`: 6 live upload spots (P1/P2 profile, J1 JK ID proof, J2 JK insurance PDF, I1 IAME payment proof, S1 engine seal photo).
- Built `lib/backend/app_upload.dart`, `lib/components/app_file_upload.dart`, `app_file_upload_presets.dart` (per-spot presets = today's exact rules; user: no functional / no Supabase changes). QA PASS with notes; double-decode crash in `appUploadFileName` fixed. Dead IAME `upload_document/` deleted.
- P1 Edit Profile + P2 Create Profile switched (look only; Save/role/required check unchanged). QA PASS. Tests 1,199; analyze 41.
- JK J1 ID proof + J2 insurance switched (jk OK; J1 Remove ignored while page busy, else '' could reach app_users.idproof_imageurl). IAME I1 payment proof switched (iame OK, QA PASS). Component: source sheet slim buttons; opt-in replace notice; a finished upload reaches the parent even if the block was disposed (PageView page closed on Back). Tests 1,275; analyze 41.
- Approved for later switches: IAME one picture, replace warning (replace only, no storage delete), Remove until Submit on registration forms; JK ID proof Remove clears only the form.

## 2026-12-23 — Live Timing button hidden on View Details
- User: no permission to show the timing site there. `kShowLiveTimingInEventDetails = false` in
  `event_info_helpers.dart`; `event_details_widget.dart` checks it. Race Day button unchanged (user asked to keep it).
- Tests: `driver_home_test.dart` (button gone with a link; Race Day still has it); 1,130 passing.

## 2026-12-23 — Live Timing on the page template (U3)
- `AppPage.fill(title, child)` added to `lib/components/app_page.dart`: header + child filling the remaining height, no scroll, no entrance fade, no width cap — for pages that hold a self-scrolling web view.
- Live Timing (`livetiming/live_timing_view/live_timing_view_widget.dart`) rebuilt on it: web view in a rounded card (no ClipRRect over the platform view); message/loading/error/missing states via AppPage.message/loading. Query, guard, Retry and web view args unchanged.
- Tests: 2 in `app_page_test.dart`, 10 QA in `live_timing_restyle_qa_test.dart`; 1,128 passing; analyze 41 (baseline).
- QA notes (not blocking, pre-existing or cosmetic): web view reloads on resize/rotation (key includes size); no left/right SafeArea in landscape; extra bottom gap with keyboard open.
- Deleted unused `schedule/race_card/` (FlutterFlow component from e0938d9, never referenced in lib/test or history).
- Follow-up: user checks in app.

## 2026-12-23 — Notice Board + Entry List on AppPage; screen-reader taps; stream preview (uncommitted)
- Notice Board: navy header, event name as subtitle, notice cards (`_NoticeTile`, tokens instead of orange
  `0xFFE57F15`); same `event_noticeboard` query, date format, PDF sheet. Entry List: event-name subtitle,
  category info card, one card of entry rows (EntryCard restyled); same approved-only query and order; dead
  `if (false)` dropdown removed. QA: Entry List PASS, Notice Board PASS after the fix below. +19 QA tests.
- Fix: `Semantics(excludeSemantics: true)` hid the tap action from TalkBack/VoiceOver. Added `onTap` on
  `AppBackButton` (every AppPage), notice tile, regulation tile, schedule missing-doc tile; test in `app_page_test`.
- Live Streaming: user saw no YouTube preview. Removed the ClipRRect around the player and the entrance fade
  (`AppPage(animateEntrance: false)`); the old page had neither. Waiting for the user to retest.
- Mistake fixed: a `dart format lib test` run reformatted ~90 untouched files (format only) and broke their
  source-pin tests; the user approved restoring 89 of them to HEAD. `lib/flutter_flow/permissions_util.dart`
  still has a one-line format-only change (harmless). Only format the files you changed.
- Checks: 1,116 tests pass; analyze 41 issues (0 in changed files).

## 2026-12-23 — Schedule, Race Results, Regulations, Live Streaming on AppPage (uncommitted)
- All four driver pages moved onto `lib/components/app_page.dart` (navy header + back, cards, styled loading /
  empty / error). Same queries, filters, ordering, messages, PDF sheet, player settings, routes (QA pinned each
  against HEAD).
- Schedule: event name card; each published row a card with date badge + PDF (card width, 60% height).
- Race Results: stacked full-width dropdowns, gold "View Results" button (same `_searchResults`), results card.
  **Pending user approval:** only positions 1–3 are gold (`isPodiumPosition`); before, every row was gold.
- Regulations: document cards open the same PDF sheet. Live Streaming: 16:9 player card; channel button `theme.error`.
- Removed dead `if (false)` blocks (Schedule Share/Print, Stream LIVE badge). `schedule/race_card/` is unused (delete later).
- Checks: QA PASS with notes; analyze 42 issues (was 44), changed files clean; 1,095 tests
  (+23 `event_info_pages_restyle_qa_test`, +1 podium rule). Not yet seen on a device.

## 2026-12-22 — Page template (reference UI) + Track Info redesign (uncommitted)
- New `lib/components/app_page.dart`: `AppPage` (+ `.message` / `.loading`), `AppPageHeader` (navy, italic title,
  optional banner), `AppBackButton`, `AppSectionHeading`, `AppCard`, `AppInfoCard`, `AppStatTile`, `AppStatGrid`;
  720 max width, light status bar. User decision: every restyled page uses it (design-system.md "Page template").
- Track Info (`trackdetails_widget.dart`) rebuilt on it: name/location card, track image below it (only when set,
  uncropped), stat tiles (Total Length, Start Pole, Corners). Same query, id guard, retry, route; skeleton loading.
  `track_info/track_stat/` deleted (only used here). Home/Events untouched.
- Checks: QA PASS with notes; analyze 44 issues (was 45), changed files clean; 1,070 tests (+4 `app_page_test`,
  +9 `track_info_qa_test`). Not yet seen on a device.
- User 2026-12-22: title stays "Track Info"; track image is a photo but stays its own card below the name
  (never the header banner); no image or broken link -> "No track image" card. 1,071 tests pass.

## 2026-12-22 — Register sheets in the new look + lighter text (uncommitted)
- IAME, JK and MECO Register sheets use shared `lib/components/register_sheet.dart` (surface, field, dropdown,
  gold Register / outlined Cancel, 44 dp). Each keeps its own fields, checks and saving: the Register handlers
  were moved unchanged into `_register()` (compared with the old code). Event colour no longer tints Register here.
- New driver screens: titles/buttons w600, other text w500 (were w700–w800).

## 2026-12-22 — "View Event" sheet in the new look (uncommitted)
- `event_details_widget.dart` restyled (825 → ~230 lines): cover, name, dates, then two columns of slim buttons
  (user rejected tiles here); same six links and data; as tall as its content, Close button added. Never-shown Championship button removed.
- `ShortcutGrid` / `ShortcutTile` moved to `event_visuals.dart` (Home's Race Day tiles only).

## 2026-12-22 — Registration opening date + code button on Home (uncommitted)
- Register / Continue Registration only from `eventRegStartDate` (00:00 IST) to `eventRegEndDate`
  (`eventRegistrationOpen`); before it the label is "Registration Opens <date>". No opening date = as before.
- Home: gold "Event Code" button beside the logo opens the code box as a sheet; without events the banner is
  shorter and the box is right below it.

## 2026-12-22 — EV1 event codes + Events tab order + guest page look (uncommitted)
- Home "Have an Event Code?" box. Code = existing `race_championship.org_code` (case-insensitive); **no Supabase
  change**. Codes kept on the device (`FFAppState.eventCodes`), several allowed. Drivers see events of championships
  without an org_code, with an entered code, or they are registered for. Tester demo events need no code.
- Events page: Registered is the first tab; Home "See All" opens Upcoming (`?upcoming=true`). Race Day empty text:
  "Your approved races will be listed here …".
- Guest page ("Skip"): new look only; still lists ALL public events, no code, only "Log in" / "Log in to Register".
  `guest_events_helpers.dart` + its test removed (replaced by `eventDateRange` in `event_display.dart`).
- A lost live connection no longer replaces a loaded events list with an error.
- Checks (before the entry above): 1,040 tests pass, analyze 45 issues (unchanged). Not yet tried on a phone or against live data.

## 2026-12-21 — UI2: new driver Home, Events page redesign (uncommitted)
- New route `/driver-home` (`driver_home_page/`, Driver only): swipeable banner of current events, sideways row
  of all events, Race Day shortcuts (only with an approved entry). Splash sends every Driver with a DOB there.
  Bottom bar: Home / Events / Race / Profile.
- Events page rewritten (1,685 → ~290 lines + `event_cards.dart`): header with sliding Upcoming / Registered switch.
- Shared: `event_actions.dart` (sheets, entry forms, Race Day links; same data as before, pinned in
  `driver_home_test.dart`), `event_display.dart` (dates, status, order), `driver_events.dart` (events stream),
  `components/event_visuals.dart`.
- Small behaviour changes: finished events are listed last and say "Completed"; an unknown event type now
  shows a message on Register / View Registration (did nothing); a failed first load shows Retry (was an
  endless spinner). "View Registration" no longer re-reads the event (same row).
- Tests: source pins of the old page moved to the new files. Run ONE `flutter test` at a time: parallel
  processes clash in `build/test_cache` and hang.

## 2026-12-21 — iOS 1.0.4 (14) uploaded and submitted for App Review
- Mac: pulled up to 4557033, `flutter pub get` + `pod install`, 1009 tests pass, `flutter build ios --release
  --no-codesign` OK (1.0.4 / 14, no UIBackgroundModes, empty Runner.entitlements: push NOT in this build).
- Uploaded with the CLI flow (archive CODE_SIGNING_ALLOWED=NO → strip framework signatures → exportArchive
  upload); "Upload succeeded" 00:45. Usual dSYM "Upload Symbols Failed" warnings only.
- App Store Connect (user): Age Rating "Age Assurance" (In-App Controls) = No (rejection 2.3.6); rejected
  version renamed 1.0.3 → 1.0.4; build 14 attached; review notes mention Skip; submitted → "Waiting for Review".
- Mac-local: iOS push capability edits (Info.plist UIBackgroundModes, Runner.entitlements aps-environment) are
  parked in `git stash` "iOS push capabilities (for later)" for the push release (N1 step 7).

## 2026-12-21 — iOS resubmission prep: iOS push off, Upcoming Events "Registration Closed", Mac doc
- A "Registration Closed" chip on guest cards was tried and removed by the user: the guest page always shows
  "Log in to register" (keep the open page simple).
- Logged-in Upcoming Events card: when `registrationOpen(eventRegEndDate)` is false (Register button hidden),
  a "Registration Closed" StatusChip now fills that spot (`kUpcomingRegistrationClosedLabel` in
  event_registration_guard.dart). Display only; the register rule is unchanged.
- User chose to resubmit iOS without push: `kIosPushEnabled = false` gates `pushSupported` on iOS (every push
  entry point checks it). Test pins the flag. Expect a harmless ITMS-90078 warning email on upload.
- New `docs/ios-resubmission-1.0.4.md` (Mac steps, test list, App Store Connect + Resolution Center text).
- User: no Android release now; iPhone resubmission only.

## 2026-12-21 — Guest mode (G1) for App Review 5.1.1(v)
- iOS 1.0.3 (13) rejected: login was required before any content. First version (0c1b49d) opened logged-out
  users straight on a guest events list; user changed it so Login stays the start screen with a **Skip**
  (top-right, transparent) on Login and Create Account → public `/guest-events`.
- Guest page: same banner as the logged-in events list, heading "List of events open", cards without event
  type, metallic "Log in to register" (silver gradient + gold edge from theme tokens). Schedule/Track Info
  for guests tried and removed by the user (routes stay login-only).
- Fix: the login button no longer awaits `pushNamed` (FFButtonWidget kept spinning until login closed).
- Files: `lib/components/guest_skip_button.dart`, `lib/pages/guest_pages/`, `auth2_login_widget.dart`,
  `auth2_create_widget.dart` (wrapped in a Stack → large whitespace diff), `nav.dart` (+ route, 45 routes),
  route table test, CLAUDE.md routing note. 1008 unit tests pass.

## 2026-12-20 — Push notifications moved to Supabase (N1 phase 2) — written, nothing deployed/applied
- User: the next store release ships WITH notifications; user chose the Supabase design (Firebase untouched).
- Removed the Firebase Cloud Function version and the Firestore token rule/index. `firebase/firestore.rules`
  now mirrors the LIVE console rules (FlutterFlow catch-all + deny-all) — the old repo copy would have dropped
  the FlutterFlow rule if deployed.
- `supabase/functions/register-device` (verifies Firebase ID token via Google JWKS, `app_users.firebase_uid` →
  upsert/delete `device_tokens`), `supabase/functions/send-push` (secret header, FCM HTTP v1 via service-account
  OAuth, 20 parallel, deletes 404/UNREGISTERED tokens, logs counts), shared wording
  `supabase/functions/_shared/push_core.ts` (9 `node --test` tests). Both deploy with `--no-verify-jwt`.
- `supabase/proposed/2026-12-20_n1_push_notifications.sql` (+ rollback): pg_net, locked `device_tokens`,
  `race_notify` trigger functions (N-01 notice insert, N-02 → approved, N-03/N-04 on scrutiny rows, UPDATE OF
  scrutinised_at). Types measured read-only 2026-12-20 (no notice drafts; firebase_uid unique + indexed).
- App: `PushNotifications` registers via `functions.invoke('register-device')` with header `x-firebase-token`;
  `setUpForDriver(context)` no longer needs supaBaseUID. README: Mermaid workflow diagrams.

## 2026-12-20 — Push notifications phase 1 (app side, N1)
- `firebase_messaging` 16.7.1 (Android adds POST_NOTIFICATIONS). New `lib/backend/push/push_notifications.dart`:
  drivers only, set-up from Race Day + Events pages once per app start; explanation dialog then system prompt,
  asked once (`push_prompt_shown_v1`); token saved to Firestore `users/{uid}/fcm_tokens/{token}`
  {fcm_token, device_type, supabase_uid, updated_at} (superseded same day: Supabase `device_tokens`); app open → styled info message; tap → Race Day
  (`screen: race_day`) or Noticeboard (`screen: noticeboard`, `event_id`, `event_name`). Web = no-op.
- Sign-out (`FirebaseAuthManager.signOut`) and account delete remove this device's token first (5 s max).
- Android: status-bar icon `drawable/ic_notification` (flag) + brand-blue tint via manifest meta-data.
- `firebase/firestore.rules`: owner-only rule for `fcm_tokens`; `firestore.indexes.json`: collection-group
  field override on `fcm_tokens.supabase_uid` (for phase 2). **Not deployed** — user deploys after confirming.
- iOS on the Mac: Xcode → Signing & Capabilities → + Push Notifications, + Background Modes (Remote
  notifications); APNs key uploaded in Firebase console. Unverified until a TestFlight build.
- 1004 tests pass; debug APK + web build OK.

## 2026-12-20 — Hub counts + search; driver sees scrutiny status on Race Day
- Scrutiny hub (`with_a_drop_page`): counts line "OK n · In Progress n · Pending n" for the chosen team/category
  (counted before the status filter; status filter now applied in the app, OK included, so one query serves
  both). Search box under the filters: digits / `#12` match the entry number, else part of the driver name
  (loaded list only, no query). Empty list → `AppEmptyState` (no entries / no match).
- New shared `ScrutinyStatusBadge` (`lib/components/scrutiny_status_badge.dart`) used by hub + Race Day.
- Race Day (`user_home_page`): `loadDriverEntries(approvedOnly: true)` also loads `driver_scrutiny` +
  `kart_scrutiny_check` rows for the driver's registrations (2 parallel queries, errors → no panel).
  `RaceDayScrutinyPanel` shows Vehicle (kartOK / vehicle scrutinised_at) and Driver (driverOK / driver
  scrutinised_at) badges + non-empty scrutineer remarks. Registered Events tab unchanged.
- Tests: hub helper tests updated, new `test/unit/pages/race_day_scrutiny_test.dart`; 994 tests pass.

## 2026-12-20 — Two-wheeler driver scrutiny: Scrutineer Name read-only
- `two_wheel_driver_scrutinycheck`: Scrutineer Name not typable (Save already stores the logged-in scrutineer), same as
  kart + JK. Rest of the 2W form left as is (user 2026-12-20; no helmet check on Submit). 986 tests pass.

## 2026-12-19 — App-wide "No internet" bar
- New `lib/components/network_status_banner.dart` (NetworkStatus + NetworkStatusBanner), started in `main.dart`
  initState and mounted via MaterialApp.router `builder`. No network → bar at once; network back → bar hides only
  after the Supabase server answers (HEAD to the REST URL, 8 s; web trusts the browser flag); offline rechecks
  every 10 s. Screens keep their state (tree shape fixed).
- Dependency `connectivity_plus: ^7.3.1` (+ connectivity_plus_platform_interface, nm). Checked: Android adds only
  ACCESS_NETWORK_STATE; iOS PrivacyInfo empty, iOS min 12 (app 15). **Mac: run `pod install` before the next iOS build.**
- 9 tests (`test/unit/components/network_status_banner_test.dart`); 986 pass.

## 2026-12-19 — Supabase publishable key (uncommitted)
- `lib/backend/supabase/supabase.dart`: legacy JWT `anon` key replaced by the project's publishable key
  (`sb_publishable_...`, same key FlutterFlow now requires). Supabase deprecates legacy anon/service_role keys by end
  of 2026. Same `anonKey:` param, supabase_flutter 2.12.2. No other app code holds a Supabase key.
- User tested a local run 2026-12-19: data loads fine.
- Follow-ups: keep legacy keys enabled in the dashboard until installed APKs and the organiser
  web app are on the new key. `firebase/custom_cloud_functions/mint_supabase_token.js` (unused by the app) signs with
  the legacy JWT secret — breaks if the project moves to asymmetric JWT signing keys.

## 2026-12-19 — Scrutiny hub: In Progress status
- Scrutineers asked to see half-done scrutinies. Hub (`with_a_drop_page`) status filter is now ALL / OK / In Progress /
  Pending, card badge the same. In Progress = not OK and `scrutinised_at` set on the entry's kart_scrutiny_check or
  driver_scrutiny row (only scrutineer saves write it, no column default; checked all 7 scrutiny forms 2026-12-19).
  OK filter still `isScrutineerOK = true` on the server; In Progress / Pending = `false` then split in the app.
- Files: `scrutiny_hub_helpers.dart` (HubScrutinyStatus, hubCardStatus, hubStatusKeeps, …), `scrutiny_hub_data.dart`
  (one query per table now returns rows: remarks + save time), widget/model. 977 tests pass.
- Unknown: whether the organiser web app writes `scrutinised_at` (would mark entries In Progress).

## 2026-12-19 — JK driver scrutiny review
- `adult_driver_scrutinycheck`: Scrutineer Name read-only (Save already stores the logged-in scrutineer, as on the
  kart form). Protective Clothing serial: hint "Enter protective clothing serial number", error "Protective Clothing
  Serial Number is Required" (was "Body Protection"). Rest left as is (user asked only for these two fixes): all 8
  standards + 3 serials required on Submit; balaclava/undergarments/socks still have no scrutineer checkbox.
- 973 tests pass; analyze clean.

## 2026-12-19 — Kart driver scrutiny review fixes + signature upload
- Kart form (`kart_driver_scrutinycheck_widget.dart`): Competition Number + Scrutineer Name read-only (grey like
  Check Date); Submit requires the helmet standard from the age list (`kartHelmetStandardMissing`,
  `kKartHelmetU15Options` / `kKartHelmetOptions` in `driver_scrutiny_helpers.dart`), shakes the helmet field.
- Signature pad (shared by 9 screens): `uploadDataOrNull` in `lib/backend/firebase_storage/storage.dart`
  (30 s timeout, cancels, never throws); failure keeps the drawing, message asks to retry; double-tap guard.
- Found: trigger `prefill_driver_gear` (BEFORE INSERT on driver_scrutiny) copies helmet/overalls/gloves/shoes/
  body protection + serials from the driver's latest earlier row of ANY event type; no socks/undergarments/
  balaclava. 24/298 drivers have more than one event type. User 2026-12-19: keep the trigger as it is (copies from ANY previous entry; socks/undergarments/balaclava not copied is accepted). No SQL change.
- Tests: 973 pass (+4 helmet rule tests).

## 2026-12-19 — iOS app-update prompt follows usual iOS practice
- User asked for iOS to work "as normally followed". Apple has no in-app update API, so iOS now shows a
  native Cupertino alert ("Not Now" / "Update"; forced = "Update" only) that opens the App Store.
- The app reads the live App Store version + link from `itunes.apple.com/lookup?bundleId=<runtime>&country=in`.
  `decideIosUpdateLevel` only prompts for a version the store already offers; offline/not listed = none
  (fails open).
- Forced update on Android (user 2026-12-19: half sheet like other apps, not full screen): blocking dialog
  opens Play's flexible sheet itself -> "Downloading update" (progress, no button) -> "Update ready" with only
  "Restart now" (completeFlexibleUpdate). Closing the sheet keeps the dialog; fallbacks: Play immediate, then
  Play Store page. Optional flow unchanged.
- Files: `lib/custom_code/app_update/app_update_policy.dart` (AppStoreListing, decideIosUpdateLevel),
  `app_update_flow.dart`; tests in `test/unit/custom_code/app_update/app_update_policy_test.dart`.
  Unit suite 969 pass. Verify on an iPhone (only possible once the app is on the App Store / TestFlight).

## 2026-12-19 — Registration deadline: last day inclusive + closed chip
- User decisions in decisions.md 2026-12-19. New `registrationOpen(regEndDate, {now})` in
  `lib/pages/user_pages/event_registration_guard.dart` (calendar day of the DATE column vs `istToday`; null = closed)
  + `kRegistrationClosedLabel`.
- Driver events list: Register button and "Continue Registration" both use it; an unfinished entry after the
  deadline shows a red StatusChip "Registration Closed - Contact Organiser" (before: no button, no reason).
  Approved / submitted / rejected branches unchanged. Forms (IAME/JK/MECO) untouched.
- Tests: group in `test/unit/pages/event_registration_guard_test.dart`; analyze clean on changed files; 962 tests pass. QA PASS with notes 2026-12-19 (+3 QA tests: DATE parse keeps the day on any device timezone; chip after approved/submitted/rejected).
- Note for organisers: enter the real last day from now on; live events entered with "next day" stay open one day longer.

## 2026-12-14 — Zoom / large-text overflow fixes (uncommitted)
- "Vehicle Checks Passed" (4W one-make, open-wheel, touring, 2W) and "Driver Check Passed" (adult, kart,
  2W): fixed `height` → `BoxConstraints(minHeight: same)` + small vertical padding + centred text, so the
  banner grows with large text instead of overflowing (Kart Checks Passed already had this). Same for the
  "Competition Number #" chip at the top of the 4 vehicle forms (minHeight 30).
- Scrutiny Summary card: category line ends in "…" (Expanded + Flexible, maxLines 1); #number badge and
  OK/Pending chip keep their size, text scales down (FittedBox scaleDown) at large zoom.
- No change at normal text size. analyze clean on changed files; 956 tests pass.
- WS4 Min Weight column is in code since a08ee67 (2026-12-06), one code path only; user saw it missing
  2026-12-14 → likely an older build/web URL; to confirm with user.

## 2026-12-13 — HI1 driver race history (uncommitted)
- User decisions 2026-12-13 (decisions.md): Race tab only; approved registrations of events with eventEndDate < today IST;
  read-only past event, never the registration form; own result on the card.
- New: `lib/backend/supabase/driver_race_history.dart` (pure rules istToday/isPastEventEnd/result summary/season
  grouping + loaders loadDriverRaceHistory, loadPastRaceEntry (own + approved + past), RaceHistoryLoader; 5 plain
  reads, no writes, never reads isEventCompleted); `lib/pages/user_pages/race_history/` (race_history_widgets.dart:
  RaceHistoryCard, PastEventTile, PastRacesLink, SeePastRacesButton; race_history_page `/race-history`;
  past_event_page `/past-event?registrationId=`). Routes Driver-only, pinned (44 routes).
- Race Day: only a "Past races" AppBar link (icon-only < 400px / large text) + "See your past races" under "No race
  yet". loadDriverEntries untouched (Race Day + Registered Events unchanged).
- Card result: race_results linked by registration_id only; race_type finals / race_1..3 (not pre_finals, heats,
  practice, qualifying); chips "R1 P3 · 15 pts", DNF/DNS/DSQ, never P0, no points total; none → "Results not published".
- Past event tiles: Schedule, Entry List (card category), Race Results, Track Info, Notice Board, Regulations — same
  navigation as Race Day; no scrutiny/tyres/live/payment. Tiles 48dp (Race Day's are 30dp).
- Verdicts: MECO OK w/ notes (Meritus R1/R2 have no results → "not published", correct), IAME OK w/ notes (0 results
  yet; depends on organiser app filling registration_id), JK OK (277/278 show results); QA PASS with notes.
  analyze 0/39/6, 956 tests (+28 QA in test/unit/pages/race_history_qa_test.dart).
- Follow-ups (non-blocking): refresh catches only `on Exception` (race_history_page_widget.dart:73,
  past_event_page_widget.dart:86); heats/qualifying could be added to kHistoryRaceTypes later if wanted.
- User checks on web/APK with the test login (check-list in the chat report 2026-12-13).

## 2026-12-10 — App updates: Play in-app update, optional prompt, foreground re-check (AU1, uncommitted)
- User asked (2026-12-10) for careful, fast user updates: A optional prompt, B re-check on resume, C native
  Play in-app update. New dep `in_app_update: 5.0.0` (Android only; no iOS/web code paths call it).
- `lib/custom_code/app_update/app_update_policy.dart` (pure: isVersionOlder, decideUpdateLevel,
  AppUpdateConfig.fromData, throttles) + `app_update_flow.dart` (runAppUpdateCheck, Play immediate/flexible,
  themed dialogs, `AppUpdateWatcher`). `forceUpdateCheck` now delegates; same signature + return values.
- Firestore `app_version` still decides WHETHER (min = forced, latest = optional); Play decides HOW on Android.
  Forced: Play immediate update first, else the same blocking "Update Required" dialog (now theme-styled; its
  button retries Play, else store URL). Empty store URL still fails open. Optional: Android Play flexible
  (download in background → "Restart now" prompt), iOS dialog with store link; never on web; once per 12 h per
  version. Watcher (mobile only): on resume + every 30 min in foreground, max one check per 5 min.
- Tests: test/unit/custom_code/app_update/app_update_policy_test.dart. analyze clean, 904+ tests pass.
- Not testable without a Play install: user tests with Internal testing / internal app sharing on a phone.
- Known (unchanged, pre-existing): on web a forced update shows the Android store link — web cache handling
  belongs with web hosting (P3).

## 2026-12-09 — Form feedback: save tick, shake + scroll, messages (committed by user 2070f0b)
- User-approved 2026-12-08 (decisions.md). Shared: `lib/flutter_flow/app_form_feedback.dart` (AppSuccessTick,
  AppShakeTarget, revealFirstProblem/revealProblems) + FFButtonWidget `successTick:` (ui-designer).
- Wired (flutter-dev, per group): 3 driver + 5 vehicle scrutiny forms (Save Draft / Save Approvals / Save
  Scrutiny Check ticks; signature + Submit refusals reveal); karting_sealing 7 section ticks; create_karting,
  engine_seal, tyre lots refusals + lot-save tick; MECO p6 Save, IAME p6 Save, JK Insurance Save ticks + every
  refusal in the reps' briefs. System errors (missing id, save failed) stay message-only. Submit/Save & Next
  never tick. Step A: 13 literal SnackBars → showAppMessage, same text + duration (karting sealing, create
  karting, scrutineer landing, both edit-profile pages). showUploadMessage / upload_data.dart untouched.
- Helpers: meco_form_feedback.dart, jk_form_feedback.dart, iame_form_helpers (IamePaymentInput), vehicle/driver
  scrutiny helpers, engine_seal_helpers.dart. Orchestrator: `if (mounted)` before Submit reveals in 5 vehicle forms.
- Verdicts: scrutineer OK with notes (scrutiny + sealing), MECO OK, IAME OK, JK OK; QA PASS with notes.
  analyze 0/39/6, 892 tests (QA added app_shake_target_layout_test: no layout shift, PageView never scrolled).
- Notes/follow-ups: touring Submit message says 'Choose FMSCI Homologation Number' but checks Make/Model
  (pre-existing, user to decide); some silent refusals now shake without a message (MECO tyre mode null,
  create_karting event/round/year/category); showAppMessage replaces instead of queues; JK/vehicle field-fail
  helpers could be shared later. User tests on the test event (web + APK).

## 2026-12-08 — Light motion system (uncommitted; ui-designer, QA PASS with notes)
- User-approved 2026-12-08: light, purposeful motion only (no heavy animation, no new deps/assets;
  Speedometer.json untouched). Tokens + helpers in new `lib/flutter_flow/app_motion.dart` (120/200/280 ms,
  reduceMotion, page transitions theme, listEntrance/successPop/errorShake); skeleton loader
  `lib/components/app_skeleton.dart`. Applied: default page transition via `pageTransitionsTheme` in
  `main.dart` (iOS keeps Cupertino; per-route TransitionInfo kept); FFButtonWidget press scale
  (`flutter_flow_widgets.dart`); showAppMessage icon pop/shake; skeleton + once-only entrance on entry list,
  notice board, results (`function_pages/`, `EventInfoLoading` skeleton default, event details opts out).
  Routing/data logic unchanged. Design-system.md "Motion (2026-12-08)".
- QA: PASS with notes; orchestrator applied the hover fix (button wrapper always present). analyze 0/39/6,
  784 tests pass (new: app_motion_test, ff_button_press_motion_test). Not run on device/web/iOS yet.
- Same day (user OK): Profile page back fix — driver's AppBar arrow (safePop) re-entered BackButtonOverrider
  onBack → second pop during pop (debug assert `!_debugLocked`, seen in Chrome). `user_profile_page_widget.dart`
  overrider now `canPop: role == Driver && hasPageBelow(context)` (pattern from with_a_drop_page). Scrutineer
  and no-page-below paths unchanged. analyze clean, 784 pass. User checked on Chrome 2026-12-08: back works, animations look good.
- Follow-ups: user checks feel on web + APK; later rounds may wire successPop/errorShake into forms (needs
  scrutineer/championship check) and skeletons on more pages.

## 2026-12-07 — B3 times saved with offset (uncommitted; flutter-dev)
- User-approved option A (decisions.md 2026-12-07, plan `b3-timestamp-plan.md`). New helper
  `supaSerializeInstant(DateTime?)` = `toUtc().toIso8601String()` (null-safe) in
  `lib/backend/supabase/database/row.dart`, for timestamptz columns only. `supaSerialize<DateTime>`
  unchanged (dob, sealDate, date columns stay wall clock).
- Sites switched (12): MECO `meco_form_helpers.dart` — `mecoEntryFeeData` paid_at,
  `mecoTyreSaveData` tyre_PaymentTime, `mecoSubmitData` tyre_PaymentTime + registered_at; IAME
  `iame_registration_widget.dart` Save (tyre_PaymentTime, paid_at) and Submit (tyre_PaymentTime,
  paid_at); signup `lib/backend/user_setup.dart` app_users.created_at; sealing.created_at in
  `create_karting_component_widget.dart` (1) and `re_seal_karting_component_widget.dart` (2).
  Not changed: INSERT-time registered_at (MECO `mecoNewEntryData`, IAME event registration —
  trigger stamps it), already-correct sites (scrutinised_at, tyre lots assigned_at, IAME/JK
  Submit registered_at). Same columns and values, only the instant now carries the offset; re-saving
  a stored paid_at / tyre_PaymentTime no longer drifts +5h30.
- Tests: new `test/unit/backend/supa_serialize_instant_test.dart` (helper, supaSerialize guard,
  MECO + signup builders, source pins for IAME / sealing / dob / sealDate); MECO expectations in
  `meco_form_helpers_test.dart` updated to the UTC form. analyze 0 errors / 39 warnings / 6 infos;
  765 tests pass.
- Release date of this fix to be recorded when deployed — rows saved before it are 5h30 late
  (organiser team).
- QA (qa-reviewer, 2026-12-07): PASS with notes. 12 sites all timestamptz; sealDate/dob/INSERT
  registered_at untouched; null stays null; IAME expressions unchanged except the serializer; in-app
  readers use supaDeserialize→toLocal (no string/day extraction). analyze 0/39/6, 765 pass. Notes:
  IAME/MECO payment dates are picked date-only (local midnight) → now stored as previous day 18:30Z;
  any consumer taking the UTC date (organiser web string slice, SQL `::date` in UTC) shows a day early —
  tell the organiser team to render in Asia/Kolkata. Sealing search `.order('created_at')` mixes old
  (+5h30) and new rows around the release.
- Follow-up (option 1, user 2026-12-07, flutter-dev): payment dates are date-only picks → new
  `supaSerializeDay(DateTime?)` in row.dart = UTC midnight of `toLocal()`'s calendar day (picked
  1 Dec → '2026-12-01T00:00:00.000Z'; re-save of a read-back value or old no-offset row keeps the day
  for zones >= UTC). Switched 7 sites: MECO `mecoEntryFeeData` paid_at, `mecoTyreSaveData` +
  `mecoSubmitData` tyre_PaymentTime; IAME Save + Submit paid_at and tyre_PaymentTime. registered_at /
  created_at stay on `supaSerializeInstant`. Tests: +6 in supa_serialize_instant_test (day mapping,
  round trip via EventRegistrationsRow), MECO expectations + IAME source pins updated. analyze
  0/39/6, 771 pass. QA: see below.
- QA follow-up (qa-reviewer, 2026-12-07): PASS. Only the 7 keys switched (no other paid_at / tyre_PaymentTime writes outside legacy s_o_m pages); inputs are date-only picks (IAME DateTime(y,m,d), MECO `mecoDateAfterPicker`) or the stored row value; IST round trip stable (read-back 05:30 IST → same string) and old rows keep their day; display unchanged (yMMMd of toLocal). analyze 0/39/6, 771 pass. Note: IAME paid_at = tyre date (datePicked ?? psTyreTransDate; psFeeTransDate loaded but never used) — consistent with IAME's single payment section (payment_mode/reference also mirror the tyre fields); only effect: a paid_at set differently by another writer is overwritten on Save/Submit. Not a bug fix target unless IAME has separate fee/tyre payments.

## 2026-12-07 — B1 custom-function fixes (uncommitted; flutter-dev)
- User-approved (decisions.md 2026-12-07). `weightStatus`: "NaN" → INVALID (was OK); 9000 kg limit
  kept, doc comment corrected from 5000 to 9000. `isUrlPDF`: null/empty → false (was a throw); true
  only when the URL path (query `?` and fragment `#` stripped, `Uri.tryParse(...).path` with manual
  fallback) ends in `.pdf`, any case — `.pdf` in host/folder/query no longer counts. Caller
  (IAME `upload_document_widget.dart`) unchanged. `getEntryNumbers` deleted (no references in lib/
  or test/ or any registry). `calculateAge` (c) and `formatRacePosition` (e) untouched by decision.
- Files: `lib/flutter_flow/custom_functions.dart`, `test/unit/flutter_flow/custom_functions_test.dart`
  (BUG? notes for a/b/d removed, tests now pin the new behaviour).
- Checks: analyze 0 errors / 39 warnings; flutter test 752 pass.
- QA 2026-12-07: PASS with notes — no `getEntryNumbers` refs left; Firebase (`o/a%2Fdoc.pdf?alt=media&token=`)
  and Supabase public/signed URLs still PDF; only a trailing-space URL changes (true → false). Analyze 0/39/6, 752 pass.

## 2026-12-07 — B5 picker cancel keeps the previous file (uncommitted; flutter-dev)
- User 2026-12-07: fix now, don't wait for UP1. The FF pickers (`upload_data.dart` selectMedia /
  selectMediaWithSourceBottomSheet / selectFiles) return null on cancel; every picker site below only
  replaces its file inside `if (selected != null ...)` after a complete upload, so cancel was already safe
  there. The only wipe found: engine seal page signature sheets (dismiss / "Clear" set the signature to null).

  | Form | Picker | Wiped on cancel? | Fixed? |
  |---|---|---|---|
  | Edit Profile (`auth2_edit_profile`) | profile photo, selectMedia | no (save uses old photo when URL '') | n/a |
  | Create Profile (`edit_profile_auth2`) | profile photo, selectMedia | no | n/a |
  | IAME form | payment proof, selectMedia | no (save falls back to row.attachmentLink) | n/a |
  | JK form | ID proof image + insurance PDF | no (J8, 2026-11-29) | earlier |
  | MECO form | none (no file picker; date pickers M5) | — | — |
  | 5 vehicle + 3 driver scrutiny forms | signature sheet | no (signatureAfterSheet, PG 8/9) | earlier |
  | Engine seal page (scrutineer) | engine photo, selectMediaWithSourceBottomSheet | no | n/a |
  | Engine seal page | team-rep + scrutineer signature sheets | **yes** (null) | **yes** — `signatureAfterSheet` |
  | Tyre lots | lot picker dialog (not a file) | no | n/a |
  | Excluded | IAME `upload_document` (unreferenced), s_o_m/admin pages, `flutter_flow_web_view` file chooser | — | — |
- Files: `engine_seal_page_widget.dart` (2 assignments + import); test
  `test/unit/pages/picker_cancel_keeps_file_test.dart` (10 tests: helper + source pins on every picker site).
- Proof: analyze 0 errors / 45 warnings (baseline); `flutter test` 752 passed.
- QA 2026-12-07: PASS — diff is only the import + 2 assignments; Seal validation/SealingTable write untouched;
  picker inventory spot-checked (IAME, JK, profile, engine photo: assign only after `!= null` + length check).
- User check: engine seal page → draw + save team-rep signature, reopen the sheet and close it (tap outside
  or "Clear") → signature still shown and Seal still works; same for scrutineer signature. Re-pick a
  profile photo / IAME payment proof / JK ID proof + PDF and cancel → previous file still shown and saved.
- Note: on the engine seal page "Clear" now keeps the old signature (same as the scrutiny forms); there is
  no way to remove a saved signature there except drawing a new one.

## 2026-12-06 — WS4 weighment sheet: Min Weight column (uncommitted; flutter-dev)
- decisions.md 2026-12-06. Table now S.No 33 | Comp No 60 | Name flex 3 | Min Weight (kgs) 72 |
  Meas Weight (kgs) 84 | Signature flex 2 (A4 portrait, 539pt; Name ~174pt). Header labels in a
  scaleDown FittedBox (one line). Measured weight still blank / paper only; no DB write.
- Value per entry: `event_categories.min_weight` (> 0) of the entry's category (matched by name,
  trim + lower case, as the sheet groups entries) → else, only for `category_type` f4/touring/
  onemake_4w (`kMinWeightOnScrutinyFormTypes`), `kart_scrutiny_check.exhaust_org_seal` of that
  registration (VC1 misuse) → else blank. Karting/2W/no type never read exhaust_org_seal.
- Header "Minimum Weight: <v> kgs" only when every row on the page has the same non-blank value; else
  the label is left out ("Date & Time" kept).
- Queries: categories select + `min_weight, category_type`; registrations select + `id`; NEW one
  `kart_scrutiny_check` SELECT (`registration_id, exhaust_org_seal`, inFilter registration_id) only
  for the registrations that need it (skipped when none).
- Files: `lib/custom_code/actions/generate_weighment_sheet.dart`, new
  `lib/custom_code/weighment_sheet_helpers.dart`, new `test/unit/custom_code/weighment_sheet_helpers_test.dart`.
- Follow-ups: when VC1 moves the min weight to `minVehicleWeight`, change the column read in the action.
- QA (qa-reviewer, 2026-12-06): PASS with notes. analyze 45 issues (0 errors, none in changed files);
  704 tests pass. Verified vs HEAD: approved-only, grouping/sort, page per race, logo, signatures,
  returns/throws, row-height math unchanged; all queries SELECT; scrutiny query only for
  f4/touring/onemake_4w entries without a category min, skipped when empty; category lookup uses the
  same `_norm` key; widths 33+60+72+84 = 249 fixed + 290 flex = 539pt; pw.FittedBox is pure Dart.
  Notes: header "Minimum Weight:" label now hidden unless all rows agree (was always printed blank for
  hand-writing; in log, not in decisions.md — user to confirm); several kart_scrutiny_check rows per
  registration → last row returned wins (unordered).

## 2026-12-06 — PG (11) event info pages: round 1 (uncommitted; flutter-dev)
- User picks (decisions.md 2026-12-06). Routes unchanged (open to all logged-in roles). Shared rules +
  texts + small widgets: `function_pages/event_info_helpers.dart`; new `lib/components/app_error_state.dart`
  (AppEmptyState look + Retry; for ui-designer to add to design-system.md).
- E1: no query with a missing id: event details, schedule, regulations (championship), notices, entry list
  (event AND category), results, track, live timing, streaming → `AppEmptyState`; track with no
  id / not found → "No Track Details". Id filters are now `.eq` (never `eqOrNull`).
- E2/E3 results: event row loaded first; shown only when `events.results_published == true` (only flag
  used; no per-race flag exists), else "Results are yet to be published." and no search UI. No
  'Formula 1' default; Race dropdown after a category (new dropdown per category); category change
  clears race + results; search refuses without category/race (message), no race match → message
  (no query); try/catch → styled error. Empty text: choose vs. "No results ... yet".
- E4 entry card `valueOrDash(teamName)`; E5 schedule date '-' / no link → "Document not available yet."
  row, tap → info message. E6 every page: `snapshot.hasError` → `AppErrorState` + Retry (single-row
  reads use `queryRows(limit: 1)` so errors surface); PDF viewer download/open failure → message
  (`kPdfLoadFailedMessage`, also `errorBuilder`); AsAPdf with no URL → same message.
- E7 futures cached in initState (Retry replaces them); entry list names in ONE `app_users` query
  (`inFilter('id', ids)`), same names. E15 entry list `status = 'approved'` (+ client filter), sorted by
  entry_number (int), no number last.
- E8 placeholders → '-': EntryCard ('44', 'Lewis Hamilton'), ResultRow ('Max Verstappen', 'Red Bull
  Racing', rank 'NA', empty compNo), TrackStat ('Total Length', '7.004 km'), SessionTile ('Free Practice
  1', 'LIVE', 'Remaining: 14:02'), RaceCard (unused; '09:00', '10:30', 'Formula 1', 'Free Practice 1'),
  regulations tile ('SCHEDULED', 'Starts in 2h 15m' removed), event name / track 'Loading...' defaults,
  streaming dead `if (false)` 'LIVE' / 'Streaming now'. App-wide sweep: stock unsplash photo as default
  avatar in `auth2_edit_profile_widget.dart` + `edit_profile_auth2_widget.dart` → person icon when no
  photo. Legacy s_o_m/admin + test/: none found.
- E9 streaming: link missing/'NA'/not a YouTube URL → "Live stream not available yet." (button stays);
  channel via `launchEventInfoLink` (no 'NA' launch, try/catch). `youtubeVideoIdFromUrl` (public) +
  `_convertUrlToId` accepts http:// and youtube.com/live/<id> (additive). E12 event details sheet
  scrolls; header box minHeight 0.37 h (was fixed). E13 Allocated Tyres (user_home_page) → info message
  "Tyre allocation is not available yet." (no tyre page exists). E16/E17 empty states + wording,
  "Live Streaming", "Comp. No".
- Tests: test/unit/pages/event_info_helpers_test.dart (+18). 691 tests pass, analyze 0 errors / 45.
  Not run in the app; qa-reviewer + user (test event: published/unpublished results, entry list order,
  no-team entry, schedule without link, stream link formats) to check.
- QA (qa-reviewer, 2026-12-06): PASS with notes. analyze 0 err / 39 warn / 6 info (=45, dead_code only
  pre-existing); 691 tests pass. Verified: no widget-id `eqOrNull` left (source regex fails on HEAD for
  9 files, so the test is meaningful); results gate/search, entry list approved+numeric sort + one
  `inFilter` name lookup (missing user -> '-'), Retry recreates futures, back arrow on every status
  scaffold, legacy sporting callers pass ids. Placeholder grep (F1 names/teams/tracks, Formula 1,
  Lorem, unsplash/picsum) clean in lib/. No new hard-coded colours. Notes: entry list category
  dropdown (dead `if (false)`) still builds a future in build; event details header grows with content
  (verify short screens in app).

## 2026-12-06 — PG (11) event info pages: review list (no code changed)
- flutter-dev reviewed event_details + function_pages (schedule, regulations, notice board, PDF viewer,
  entry list, results/track info, live timing, streaming). analyze: 0 errors / 5 dead_code warnings.
  Routes have no allowedRoles; legacy sporting_landing_page also opens Schedule/Regulations/Notice/Track.
- A: E1 null ids drop filters -> other events' schedule/notices/regulations/entries/track shown; E2
  results search defaults 'Formula 1', no race -> first race, no match -> ALL race_results rows; E3
  results ignore `results_published`/status (seeded rows show before results are entered); E4 entry card
  `teamName!` crash (no-team entries); E5 schedule `eventDate!`/`scheduleLink!`; E6 endless spinners on
  errors (incl. PDF download fail); E7 futures in build, one app_users query per entry card; E8 FF
  placeholder data shown ('Max Verstappen', 'Lewis Hamilton', '7.004 km', 'LIVE'); E9 streaming black
  box / launchURL('NA') crash / youtube.com/live not parsed; E10 live timing iframe blank on web, no
  open-in-browser; E11 notices ignore file_type; E12 event details sheet overflow on short screens; E13
  Race Day "Allocated Tyres" opens Live Streaming.
- B/C/D: E14 no pull-to-refresh; E15 entry list uses `somOK` not status='approved', unsorted; E16 old
  empty states; E17 wording; E18 PDF sheet dismiss / open-in-browser; E19 dead code (RaceCard unused);
  E20 ~13 hard-coded colours; E21 page titles inconsistent; E22 no event accent, 30 dp buttons; E23-E25
  data sources (anon reads; view_pdf_entry_lists not used here). No 5h30 display issue on these pages.
- Waiting: user picks.

## 2026-12-06 — PG (10) MECO: round 2 + visual pass verified (uncommitted)
- meco OK with notes (no current Karting category has an empty/"0" fee, so M9 changes nothing on today's
  data; an empty fee now = free); QA PASS with notes (673 tests, analyze 0/45; font removals and handlers
  verified unchanged). Orchestrator fix: locked page-4 Next arrow iconColor → `onAccent` (was white on
  yellow accent).
- User check-list round 2: free fee not testable on current data (needs a test category with fee 0);
  remarks typed then Submit (no Save) → saved; Next on Racing number page without Option 1 → message;
  phone: lower-case city/address → saved upper/title case; SeniorMAX/JuniorMAX tyre note; status pills;
  "Save & Next" labels; event colours yellow / dark / missing → readable buttons and app bar.

## 2026-12-05 — PG (10) MECO entry form: visual pass D, M24–M28 (uncommitted; ui-designer)
- Same rules as the JK D pass; behaviour, validators, writes and `meco_form_helpers.dart` untouched.
- M24: hard-coded colours in `meco_registration_widget.dart` 56 → 0 (14 F0F0F0 → `secondaryBackground`,
  14 E0E0E0 → `alternate`, 23 `Colors.black` + 1 `Colors.white` gone with M25); sheet 1 → 0 (shadow
  `tertiary` alpha 0.14). 40 `Color(0x00000000)` → `Colors.transparent` (same value).
- M25: 39 `colorFromCssString(eventpColour/eventpText)` → `eventAccent()` / `onAccent(eventAccent())` (app bar,
  buttons, icons). Submitted/approved big green buttons → `StatusChip` (info hourglass "Submitted — under
  review", success "Registration approved", as IAME). Submit = filled accent; Save (page 6) = white fill,
  `primaryText`, accent 1.5 border (as JK). Locked-form "Next" was grey `secondaryText` → accent fill.
- M26: all 18 form buttons 48 high; sheet like JK D9 (handle, 20 top radius, Expanded 2:3, Cancel outlined
  look, Register filled accent). Back/Cancel stay accent-filled (JK/IAME convention, not changed). The 5
  Next buttons that save read "Save & Next" (pages 1–5); "Next " trailing space removed.
- M27: 198 + 8 `font: GoogleFonts...` → 137 + 6 removed; KEPT 61 (33 bodyMedium bold, 26 titleMedium bold, 2
  bodyMedium w600 = weight differs from base) + 2 sheet labels (w500). Rule applied by script: removed only
  when family, weight and style equal the base style and the outer override weight.
- M28: cards 16 page margin / 12 gap (14 card wrappers, 15 headings left 16, page-1 outer margin 10 → 0);
  5 dropdowns `alternate` 1dp border (the one dark `focusBorderColor` removed). Fractional widths left alone.
- M21: fee card '....' → '-'. M23 UI text: Transcation → Transaction, "Loading .."/"Loading.." → "Loading...", trailing
  spaces (8 labels), "Door No , Address", sheet "to  Register"; validator typos "vaild", "Enterant" in
  `meco_registration_model.dart` (strings only). "Remarks to SOM" kept (not in design-system).
- Proof: analyze 0 errors / 45, 672 tests pass. Not seen on a device; user to check a real event colour
  (yellow, dark, missing) on phone + web.
- QA (qa-reviewer, 2026-12-06) on follow-up + D: PASS with notes. D vs the pre-pass snapshot: every
  onPressed/onChanged/validator/readOnly/enabled identical (only date-picker header font + 2 dead print buttons
  → StatusChip); 137+6 removed fonts all had base family+weight (safe); 0 hard-coded colours; onAccent >= 4.5:1.
  M9 precedence `free || (A && (B||C))` ok, non-zero path identical; M10 only driverRemarks changed vs HEAD;
  M20 modes = web formatters (new pin test). Notes: page-4 locked "Next" arrow keeps `iconColor: primaryBackground`
  (white) on the accent fill (~1:1 on a yellow event; use onAccent) — line ~8553; an EMPTY organiser fee shows
  "0" and now counts as free (no payment asked). analyze 0 errors / 45, 673 tests pass.

## 2026-12-05 — PG (10) MECO follow-up round: M9, M10, M18, M20, MD6 (uncommitted)
- User picks (decisions.md 2026-12-05, follow-up) done by flutter-dev. Kept: M11 Option 2 "0", M12
  registered_at (B3), MECO emergency phone split, every other write.
- M9: a free fee (category row loaded, shown fee numerically 0 after `mecoFeeOrZero`) skips the UTR
  validator, payment-mode, date and amount checks on the entry-fee page and on tyre Save/Submit
  (`mecoFreeEntryFee` / `mecoFreeTyreFee`). Same keys written: amount = the shown fee (e.g. "0"),
  payment mode / UTR / transaction date = what the fields hold (dropdown value, typed text, picked ??
  stored date). No category row (loading / not found) → payment still required. Non-zero fees unchanged.
- M10: Submit sends `driverRemarks` = remarks text box (was the stored row value). Rest of Submit identical.
- M18: Next on the numbers page without Option 1 shows a message (pick a number / none available, contact
  the organiser / still loading) via `mecoNumberChoiceMessage`. No data change.
- M20: `MecoRegistrationModel.normalizeTextCase()` (J10 approach: normalise at save, web formatters kept)
  called first in the 6 text-saving handlers; modes = each web formatter (`kMecoTextFieldCase`, incl.
  remarks = sentences, both UTRs = caps). Side effect: untouched prefilled fields are also cased at save
  (web before: only edited fields).
- MD6: `mecoShowsTwoTyreSets` (JuniorMAX/SeniorMAX, any case, no trim, no other names).
- Tests: meco_form_helpers_test (+13, Submit pin updated for M10), meco_form_rules_test (+5 source checks).
  672 tests pass, analyze 45 (0 errors). Not tried in the app; qa-reviewer + meco-championship to verify.

## 2026-12-05 — PG (10) MECO entry form: approved fixes (uncommitted)
- User picks (decisions.md 2026-12-05) done by flutter-dev: M1–M8, M13–M17, M19. Not changed: M9–M12, M18,
  M20, MD6, group D visuals, dead `if (false)` blocks.
- New `meco_pages/meco_form_helpers.dart`: exact write maps of the sheet insert and every page
  (event_registrations, app_users, Firestore users), pinned BEFORE the call sites were switched
  (`test/unit/pages/meco_form_helpers_test.dart`); same data for the same input.
- Form: id guards before every write and the row query (M2); every write in try/catch + styled error,
  button stays usable (M3); RPC lists via `jsonStringList` (M6); null-safe stored phone with the OLD split
  (`mecoStoredPhone`, not `splitStoredPhone` — differs for values with several '-') (M7); row / event /
  categories / category / Firestore support futures cached, row re-read after each save (M8);
  approved/rejected refused like IAME/JK, Submit only for pending_submission, rejected red chip (M1);
  date-picker cancel keeps the date (M5); IAME frame + `StepProgressHeader` (M15/M17, titles
  `kMecoFormSteps`); view-only lock when status != pending_submission (M16); SnackBars/dialogs →
  `showAppMessage`, Submit confirm kept as dialog with IAME text (M13/M19).
- Sheet: Category + Team required (inline StatusChip), ids guarded, insert in try/catch, categories cached
  with a tap-to-retry error chip (M4/M2/M3/M8/M19).
- Events list "Continue Registration": event type from the card's event row; MECO form only for
  `Karting`, other types → info message (`kEntryFormUnknownMessage` in event_registration_guard.dart) (M14).
- Tests: meco_form_helpers_test, meco_form_layout_test, meco_form_rules_test (source checks).
  648 tests pass, analyze 45 (baseline). Not tried in the app; qa-reviewer + meco-championship to verify.
- QA PASS with notes; follow-up fix (same day): the row re-read after a save used `querySingleRow` (errors →
  empty list → form silently view-only). Now `queryRows(limit: 1)` + `mecoRowAfterLoad`: a failed/empty
  re-read keeps the last row and shows "Couldn't refresh your entry…"; a failed first load shows a message
  instead of a silent locked form. Writes unchanged. Tests in meco_form_helpers_test. 654 tests pass,
  analyze 45 (0 errors).
- QA (qa-reviewer, 2026-12-05): PASS with notes. All 8 Supabase writes + 2 Firestore + sheet insert
  send the same keys/values/match ids as HEAD (M9–M12 kept); lock covers 19 text fields, 15 clear icons,
  5 dropdowns, 2 radios, 2 date buttons; Save/Submit only for pending_submission. Notes: a failed row
  re-read after a save leaves the form view-only with no message until reopened (querySingleRow
  swallows errors); Submit within one round trip of Save may still send the previous remarks (HEAD had the
  same window). Tests: +3 small-phone/keyboard frame cases, 2 whitespace-exact source checks made
  regex-based (the M14 one now fails on HEAD). analyze 0 errors / 45, 651 tests pass.

## 2026-12-05 — PG (10) MECO entry form: review list (no code changed)
- flutter-dev (M1–M28) + meco-championship (MD1–MD11) reviewed `meco_pages` (sheet + 6-page form).
  analyze meco_pages: 0 errors / 4 warnings.
- A bugs: M1 B6 NOT done for MECO — Submit shows for every status except submitted/approved (rejected →
  resubmitted; missing row → update with no id filter) · M2 null driverID/id drop filters (update all
  rows) · M3 no try/catch on 10 writes · M4 sheet doesn't require Category/Team (false "already
  registered" / silent NULL insert) · M5 date-picker cancel → now · M6 unguarded RPC casts · M7
  `currentUserDocument!` · M8 9 uncached futures · M9 fee "0" blocks page 5 · M10 Submit drops typed
  remarks · M11 Option 2 unchosen stored "0" (S0 says '-') · M12 registered_at local time · M13
  "Saved !!" red bg · M14 events list falls back to MECO form for unknown events.
- B missing vs IAME/JK: M15 old frame (bottom cut-off) · M16 no view-only lock · M17 no step header ·
  M18 silent returns (Option 1 empty, empty number list) · M19 bare SnackBars/AlertDialogs · M20 case
  normalised on web only.
- C/D: M21 fee card '....' · M22 dead `if (false)` blocks + Firestore racingControl doc hides card · M23
  typos/2026 hard-coded licence label · MD6 "2 Set Tyres" exact-case match (Meritus 'SeniorMax' misses) ·
  M24–M28 colours (28 hex + 24 Colors.*), accent fallback white-on-white, 40/32 px buttons, ~206 font
  overrides, spacing.
- No open MECO/RMC event for 2026-27 yet (RMC R6 reg closed 2026-11-18). Waiting: user picks.

- User check-list (test event, web + phone): Register sheet blocks without Category / Team and shows
  "already registered" for a taken category; 6-step header in event colour, steps move with Next/Back;
  page bottoms reachable (phone, iPhone, web, keyboard open); fill all pages → Save → Submit (green
  messages); reopen submitted entry → everything read-only, numbers shown; rejected entry by URL →
  refused; date picker: pick, reopen, Cancel → date kept; Continue Registration on IAME/JK/MECO events
  opens the right form.

## 2026-12-04 — iOS: ask for Photos access before the gallery opens (uncommitted)
- User tested on iPhone: picking a photo showed no permission prompt. Cause: image_picker on iOS 14+ uses
  the system photo picker (PHPicker), which needs no permission, so iOS never asks. Camera already asks (iOS).
- `requestPhotoAccessBeforeGalleryOnIOS()` in `lib/flutter_flow/permissions_util.dart`, called in
  `selectMedia` (`upload_data.dart`) before any gallery pick (single + multi image, so every photo upload:
  profile, IAME, JK, engine seal). iOS only; Android/web unchanged. Asks only while not yet answered; the
  gallery opens whatever the answer is (a "Don't Allow" never blocks an upload).
- `ios/Podfile` post_install: PERMISSION_CAMERA/PHOTOS now appended to existing preprocessor definitions
  (the old `||=` skipped them if the key was already set, making permission_handler report denied without asking).
- Test: `test/unit/flutter_flow/permissions_util_test.dart`. analyze clean, 599 tests pass.
- User on the Mac: `pod install`, rebuild, delete the app first (or Settings → reset) so the prompt shows,
  then pick a photo in profile / registration / engine seal. Only verified on the Mac.

## 2026-12-03 — Driver Register / Event details: no crash on events with empty fields (uncommitted)
- Driver event list passed `eventUid!`, `eventBanner!`, `evenLateFeeDate!`, colours, `paymentQR!` to the entry
  sheets: JK Racing Festival 2026 R2 (no `eventBanner`) crashed the JK Register button.
- New `lib/pages/user_pages/event_registration_guard.dart`: `eventReadyForRegistration` (needs event id +
  championship, else info message "isn't set up for registration yet"), `lateFeeApplies` (no late-fee date =
  normal entry fee, the rule `iameEntryFee` already used).
- IAME/MECO/JK registration pages: no banner -> empty band; missing colours -> the existing `defaultColor`;
  IAME fee label + MECO fee radios/payment_amount use `lateFeeApplies`. Same results whenever the fields are set.
- Test: `test/unit/pages/event_registration_guard_test.dart`. 585 tests pass, analyze 45.
- QA review PASS (2026-12-03). Follow-up done: Event details sheet shows "Event not available"
  (AppEmptyState) when the event lookup returns nothing, instead of a null crash. QA added
  `test/unit/components/event_cover_image_test.dart`. 591 tests pass, analyze 45.
- 2026-12-04: MECO fee step — entry / late / tyre fee radios use `mecoFeeOrZero` (user: empty fee = 0;
  shown and saved as "0"; a set fee is passed through unchanged). Missing category row also -> 0.
  Dead `if (false)` copy (~9073) left as is. 593 tests pass, analyze 45.
- 2026-12-04 (user): no late fee on a category = the normal entry fee in the late period; tyre and fuel
  fees have no late version. `lateOrEntryFee` (event_registration_guard.dart) used by MECO late radio and by
  `iameEntryFee` (IAME fee line + total + payment_amount). Before: empty late fee -> 0 (IAME) / crash (MECO).
  MECO "late fee" info text (~8478) still shows '....' when empty. 596 tests pass, analyze 45.

## 2026-12-03 — Event cover image: no crash when missing; scrutineer cards uncut + width cap (uncommitted)
- Cause of "Unexpected null value" on the scrutineer landing: JK Tyre Racing Festival 2026 R2 went public with
  `eventCoverImage` null and the card used `eventCoverImage!`. User set a Supabase default cover.
- New `lib/components/event_cover_image.dart`: empty URL / load error -> themed placeholder (alternate + primary
  flag icon). Without `height` it shows the whole image at its own proportions (fitWidth), placeholder 16:9.
- Scrutineer landing: card cover no longer fixed 200 px + cover-crop (top was cut); list capped at 600 px,
  centred, on tablet/desktop; `eventName ?? ''`. Event details: same widget, same 180 px fill as before.
- Still `!` on event fields passed to registration sheets in user_events_list_page (not changed).

## 2026-12-03 — SC2: scrutiny sheets from the official F4 + Touring templates (uncommitted)
- User templates (repo root): "4W Racing LGB 1300 & LGB F4 Scrutiny Check Sheet 2026 (AK).xlsx" for every
  `f4` category, any organiser; "4W Racing Touring Cars ..." for `touring` + Levitas (`onemake_4w`, user
  OK) and, until their templates arrive, 2W / karting / no type (user OK). Banner = `events.eventBanner`.
- `lib/custom_code/scrutiny_sheet_spec.dart` shared by PDF (v8) and Excel (x3): layout by
  `event_categories.category_type`; header shows the category name (user: no IST/ITC/... or LGB boxes);
  check items ticked only when scrutiny OK (`passed`), none otherwise (user 2026-12-03); F4 10 check rows,
  F4 signature order Competitor | Scrutineer | Chief, homologation split also for "TDF…" codes.
- Tests: `test/unit/custom_code/scrutiny_sheet_spec_test.dart`. Sheets not rendered/printed by an agent;
  qa-reviewer + scrutineer check not run.

## 2026-12-03 — Scrutiny list Team filter by championship (uncommitted)
- `loadHubTeams(champshipID)` -> `championship_teams.chship_id` (user decision; was by the event's
  categories, empty where they are not linked or mapped). No championship id -> only "All teams".
- qa-reviewer: pass with notes (see the next entry); not tried in the app.

## 2026-12-02 — Scrutiny forms: unsaved-changes warning; Android back by URL (uncommitted)
- `lib/pages/user_pages/unsaved_changes.dart` (`UnsavedChangesMixin`, `UnsavedSwipeGuard`) on the 8 forms:
  any edit (user input only, `markEdited` / `editState`) marks the form unsaved, `_reloadRows` /
  `_refreshKartRow` after a successful save clears it. Swipe, system back and arrow ask Stay / Leave.
  iOS turns its own swipe off while back is blocked, so the guard detects the edge swipe (iOS only).
  The web browser's back button and a page refresh do not ask.
- `hasPageBelow` (`ModalRoute.isFirst`) replaces `Navigator.canPop` on the forms and the hub: an open
  dialog no longer counts, so Android back on a URL-opened form can't close the app (QA finding 1).
- `BackButtonOverrider.canPop` is `bool?`: null (Race Day, Profile) = old behaviour.
- 2026-12-03, after QA (pass with notes): edits made while a save runs stay unsaved (`markSaveStarted`);
  touring's automatic minimum weight counts as an edit; no warning where the user has no save button
  (Driver's submitted form, user decision; `nothingToSave`). Re-review of these fixes not run.
- Open (pre-existing): kart driver competition number and the driver forms' scrutineer name are never saved.
- 573 tests pass, analyze 45 (unchanged); not tried on a phone.

## 2026-12-02 — Scrutiny forms: swipe-back; hub Team filter source (commit 559a652)
- 8 scrutiny forms: `BackButtonOverrider` always used PopScope canPop false, which turns iOS swipe-back
  off (and for a Scrutineer back did nothing). New `canPop` option (default false = other pages
  unchanged); forms and the hub (Scrutiny Summary, user
  2026-12-02) pass `Navigator.canPop`. No page below (forms): Driver -> event home, others `safePop`.
- Hub Team filter (user decision): event_categories.championship_category_id -> championship_teams,
  each name once, A-Z. Superseded 2026-12-03 (by championship).
- Data 2026-12-02 (later check): JK, IAME Winter Cup (10 teams) and the demo championship (1) have
  championship_teams rows; MECO has none -> only "All teams". IAME entry form takes teams from Firestore
  `iameKartingTeams`; mapped names must match it exactly. No two-day event rule exists anywhere.
- The arrow also changed: it only pops now (before, `onBack` ran after the pop and navigated to Race Day /
  the event list; same destination).
- 545 tests pass, analyze 45 (unchanged). qa-reviewer: pass with notes. Swipe not yet tried on an iPhone.

## 2026-12-02 — Android icon + manifest clean-up for Play (commit 559a652)
- Icons: `mipmap-*/ic_launcher.png`, `ic_launcher_foreground.png`, `mipmap-anydpi-v26/ic_launcher.xml`,
  black background colour. Manifest: see release-checklist B4.
- `flutter build appbundle --release` OK (still debug-signed, versionCode 1: not uploadable); 540 tests
  pass; not run on a device. User: on a phone check icon, photo/document upload, camera, PDF/Excel sheets.

## 2026-11-30 — Scrutiny list: Team filter always shown again
- The compact redesign had hidden the Team dropdown when the championship has no teams (unasked
  behaviour change); the user noticed it on the demo championship. Restored: always shown, as before.

## 2026-11-30 — RL3 permanent App Review / testing demo setup (uncommitted)
- Apple reviews every update, so demo logins + a demo event stay in prod permanently.
- `lib/backend/review_demo.dart`: tester = Firestore `users.is_tester == true`; demo organiser =
  `app_version.demo_organiser_id`. Testers also see that organiser's NON-public events (driver events
  stream via asyncMap merge; `scrutineerEvents` only if linked to the demo organiser). Other organisers'
  drafts never shown. Missing flag/setting = old behaviour. App never writes either field.
- Tests `test/unit/backend/review_demo_test.dart` (540 pass, analyze 45 unchanged).
- Runbook for the user: `docs/store/review-demo-setup.md`.

## 2026-11-30 — App Store fixes A1/A2/A3/A7/A8 (uncommitted)
- release-platform: Info.plist camera/photo texts with reasons; 3 NSLocation keys + Podfile
  PERMISSION_LOCATION + unused locationPermission removed; ITSAppUsesNonExemptEncryption=false;
  PrivacyInfo.xcprivacy no tracking + collected types (Name, Email, Phone, OtherUserContactInfo, Health
  = blood group, Photos, OtherUserContent, UserID, PerformanceData). web + apk debug build OK.
- flutter-dev A3: `lib/auth/account_delete_flow.dart` (shared confirm + password dialogs), kept-records
  text, in-flow re-auth for password users then one retry; tests. QA PASS (528 tests, analyze 0/39/6).
- User: verify on Mac (pod install, Archive → Privacy Report, prompts); test delete re-auth on web/APK.

## 2026-11-30 — Scrutiny list (WithADropPage) compact layout (uncommitted)
- User: per-card "Download Xls / Download PDF" row wasted space; wants more drivers per screen.
- Orchestrator: downloads → download icon menu in the card header ("Scrutiny sheet (PDF)/(Excel)",
  same actions + `_runSheet`, spinner on that card); filters in ONE row pinned above the list (Team
  only when the championship has teams, Category, Status; 44 px; 'ALL' labelled All teams / All
  categories / Any status, values unchanged); body = filter bar + Expanded(PullToRefresh(ListView));
  "N entries" line on top. Card body unchanged otherwise. Helpers in scrutiny_hub_helpers.dart.
- QA: header overflowed <~400 px (fixed 0.4*width name + menu) → fixed: name/team in Expanded with
  ellipsis, no Spacer; replica check fits 320/360/412 px. 510 tests, analyze 0/39/6. QA PASS after fix.

## 2026-11-30 — Scrutiny form rules on all 8 scrutiny forms (uncommitted; QA PASS)
- flutter-dev; rules + widgets in `lib/pages/user_pages/scrutiny_form_helpers.dart`
  (`ScrutinyCheckAllButton`, `ScrutinyApprovedNotice`, `scrutineerSignatureMissingForApproval`,
  `scrutinyLockedForDriver`, `showDriverScrutinyActions`); test `scrutiny_form_rules_test.dart`.
- C2b "Check all" (scrutineer only, ticks boxes, no save): kart 17, touring/1M4W/2W 22, F4 16, driver
  forms 5 gear boxes. C2c vehicle forms: Save with Scrutiny OK on needs a drawn or saved
  `scruitneerSign`, else "Scrutineer signature is required to approve." and no write; OK off → no
  signature. C4: row `passed` (as loaded) = true → driver: Save Draft/Submit hidden, fields read-only,
  notice; scrutineer never locked. DS20 not done (user: 2W stays not mandatory). No update map changed.
- Orchestrator (user follow-up): 3 driver forms — scrutineer Save with OK on needs the driver
  signature (drawn or saved `driverSignature`) → else "Driver signature is required to approve.", no
  write. 505 tests, analyze 0/39/6.
- Orchestrator: 1M4W CC field `isSubmited!` → `?? false` (NULL crash).
- scrutineer OK, QA PASS with notes (504 tests, analyze 0/39/6). Notes: old approved vehicle rows
  without signature need a signature to re-save with OK on; some locked checkboxes/switches look
  enabled but ignore taps; locked dropdowns look faded.
- User check: driver on an approved row (submitted and not submitted) → locked + notice, back works;
  scrutineer: Check all → Save on each form type; OK on without signature refused; with new or saved
  signature saves; OK off saves without signature; un-approve works; scrutineer can edit approved.

## 2026-11-30 — Kart U15 helmet age from dob; PG (9) QA PASS (uncommitted)
- User: derive kart U15 age from `app_users.dob` (today); stored `age` only without dob, 0 = unknown.
  `ageOnDate`/`kartDriverAge` in driver_scrutiny_helpers.dart; kart form `_ageOf` for shown age, list,
  3 saves. PG (9) visuals kept; no reject state (decisions.md).
- qa-reviewer: PG (9) + this fix PASS with notes (save maps vs HEAD match except intended DS10/11/12/14
  + helmet age; 490 tests; analyze 0/39/6). Notes: dob is parsed as local date (no day shift).
- Waiting: user answers on C2–C5, DS20.

## 2026-11-29 — PG (9) driver scrutiny forms: A+B+D implemented (uncommitted; VERIFICATION PENDING)
- flutter-dev. New `lib/pages/user_pages/scrutiny_form_helpers.dart` (generic helpers moved from
  `vehicle_scrutiny_helpers.dart`, which now forwards the old names), new
  `02_driver_scruitny_pages/driver_scrutiny_helpers.dart` (id guard, scrutineer result data UTC,
  isScrutineerOK rule, adult missing-standards list, kart U15 rule, 2W gear map, wording), the 3
  forms (adult / kart / 2W widget+model), test `test/unit/pages/driver_scrutiny_helpers_test.dart`.
- A: busy guard + try/catch + showAppMessage on Draft / Submit / Save Approvals; null-safe rows
  and flags; cached futures, reload keeps last row if reload empty (also fixes PG 8 N1 for these
  forms only); unused page-load queries removed; Check Date h:mm read-only; dismissed signature kept.
- B: DS8 kart age = app_users.age everywhere (unknown age → normal list, saved helmet kept); DS9 id
  guard; DS10 scrutinised_at UTC; DS11 no created_at on Submit (adult/2W); DS12 passed seeded; DS14 2W
  each field → own column. isScrutineerOK now one update (same value). DS13/C unchanged.
- D: one message "Please select: …" instead of up to 8 SnackBars (adult); themed dialogs, one wording
  set ("Submit for scrutiny?", "Details missing", "Duplicate gear entry", "Draft saved.", "Driver
  scrutiny saved."); 700 px cap; tokens; 48 px buttons/checkboxes; 80 font overrides dropped.
- Unasked visuals (user to OK): focused input border teal → brand blue; bigger checkboxes/buttons.
- Developer proof: 484 tests pass, analyze 0 errors / 39 warnings / 6 infos.
- Verified: scrutineer OK with notes, jk OK with notes, iame OK, meco OK with notes (app_users.age
  stored + often stale — user decision on dob). qa-reviewer NOT received before session end — re-run.

## 2026-11-29 — PG (9) driver scrutiny forms: review list (no code changed)
- scrutineer agent; forms adult (JK 4W), kart (MECO/IAME), 2W (RE). Same groups as PG 8.
- A: DS1/DS2 saves no try/catch/busy/non-atomic chain · DS3 kart `appUserAge!.firstOrNull!.age!` crash
  · DS4 row `!` unwraps · DS5 futures in build() · DS6 unused queries (adult/2W) · DS7 date `h:MM` ·
  DS7b dismissed signature sheet.
- B: DS8 kart age source mismatch (Firestore DOB vs app_users.age; null DOB → U15 helmet value can wipe
  helmet_standard) · DS9 null ids → eqOrNull drops filter · DS10 scrutinised_at UTC · DS11 adult/2W
  Submit overwrites created_at · DS12 passed resets on save with empty remarks · DS13 duplicate gear
  check only adult scrutineer save · DS14 **2W column misuse (verified)**: serial columns get the
  standard text, gloves_standard gets shoes text; serial/gloves fields never saved → added to VC1.
- C (same open questions as vehicle): DS16 reject, DS17 pass gate (5 boxes + remarks), DS18 editable
  after submit/pass, DS19 pass before submit, DS20 submit validations differ (2W none), DS21 wording.
- D: DS22 SnackBars/dialogs (adult up to 8 stacked), DS23 no width cap, DS24 colours/tap targets,
  DS25 wording, DS26 dead fields.
- Waiting: user picks (and VC1 report).

## 2026-11-29 — PG (8) vehicle + kart scrutiny forms: A+B+D implemented (uncommitted; QA PASS)
- flutter-dev x2 (kart / JK in parallel). New: `01_vehicle_scrutiny_pages/vehicle_scrutiny_helpers.dart`
  (JK: id guard, seedScrutinyOk, prefillIfEmpty, signatureAfterSheet, themed dialogs, 700 px cap,
  messages), `kart_scrutinycheck/kart_scrutiny_helpers.dart` (kart: id guard, exhaust rule, write maps,
  isScrutineerOK rule); hub `vehicleScrutinyRouteParams` (1M4W now gets driverScrutinyID). Tests
  `vehicle_scrutiny_helpers_test.dart`, `kart_scrutiny_helpers_test.dart` (30 new).
- A: busy guard + try/catch + showAppMessage on scrutineer Save / driver Save Draft / Submit; navigate
  only on success; cached futures; null-row message page; Check Date `h:mm`, read-only; dismissed
  signature sheet keeps new signature; touring min-weight crash fixed.
- B: missing kartScrutinyID/eventRegistrationID → message page, no query/save; no driver
  signature/name lookup without id; passed seeded from row; F4/1M4W prefill only empty fields, no
  "null", no delay; 2W Submit drops spare_engine_number; scrutinised_at UTC (column timestamptz,
  verified; read only by the forms' Check Date — old rows show 5h30 late, not corrected).
- D: 700 px cap; buttons 48 / All OK 44; signature BoxFit.contain + error; colours → tokens; 239 (JK) +
  52 (kart) redundant font overrides removed; all `if (false)` dead blocks removed; wording "Vehicle
  Checks Passed" (JK), "SCRUTINEER SIGNATURE" (kart), dialogs "Submit for scrutiny?"/"Details missing"
  (kart), "Confirm"/"Missing details" (JK).
- Unasked visual changes (user to OK): kart field error borders now red (were transparent); kart Save
  Draft outlined, buttons in a Wrap, Save Scrutiny full width; button text primaryText.
- Verified: scrutineer OK, jk-championship OK (payloads identical except approved), QA PASS with notes:
  N2 JK `scrutinyOKValue ??= row.passed!` crash on NULL passed → fixed by orchestrator (`?? false`, 4
  forms); N1 open: reload after save failing shows "record not found" page (low).
- Proof: 460 tests pass; analyze 0 errors / 56 warnings / 6 infos (baseline 69 warnings).
- jk note for later (C5): F4 check list has no fire extinguisher item — ask organiser.

## 2026-11-29 — PG (8) vehicle + kart scrutiny forms: review lists (no code changed)
- scrutineer agent; durable facts in its MEMORY.md. Each form serves BOTH roles (driver Save Draft /
  Submit sets isSubmited; scrutineer Save writes kart_scrutiny_check + event_registrations.kartOK +
  isScrutineerOK). Scrutineer never writes status/isSubmited.
- Kart (K1–K26): K1/K2 save no try/catch, no busy guard, 3 non-atomic writes · K3 passed resets to false
  when remarks empty (scrutinyOKValue only seeded when switch built) · K4 switch needs remarks, 2 s
  debounce · K5 date format MM=month · K7 dismissed signature sheet drops new signature · K9 futures in
  build() · K12 fields editable after submit · K13 pass before driver submit · K14 no reject state ·
  K15 pass with unchecked items · K16 MicroMAX/MiniMAX string gating; Rotax events NULL type · K20 no
  max width · K23 raw SnackBars/AlertDialogs.
- JK car/2W (V1–V24): V1 one-make 4W gets no driverScrutinyID → eqOrNull drops filter → arbitrary
  driver signature (verified orchestrator; hub keeps "as before") · V2 = K1/K2 · V3 touring
  `psMinimumVehicleWeight!` crash on empty/out-of-range CC · V4 F4/1M4W RPC overwrites make/CC/weight
  every open (first allowed car, "null" text, 650 ms delay) · V5 = K5 · V6 2W dead `if(false)` blocks,
  writes spare_engine_number from hidden field · V7 columns reused for other meanings (sheets read them)
  · V8 = K3 · V9 null unwraps · V12/V13 kart leftovers in labels · V14 = K13–K15 · V15 = K12 · V17 check
  lists (F4 16, Levitas = touring) · V20 signature BoxFit.cover crops · V22 = K23.
- Waiting: user picks + decisions (reject state, pass gates, read-only, V4 prefill rule).

## 2026-11-29 — SH2 + PR1 implemented (uncommitted)
- SH2 (flutter-dev; scrutineer OK; QA not received): hub list `status='approved'` (only Meritus R2
  changes: +41 visible); `scrutiny_hub_helpers.dart` type→form (unknown/NULL → message, no form);
  `scrutiny_hub_data.dart` batched card lookups (inFilter, chunks of 100, '-' fallback), cached loader;
  await form push + reload, PullToRefresh; error card; `?? false` flags; `_runSheet` single-flight
  PDF/Xls + message; weighment Cancel pops, Print busy + "Select at least one race." + error messages,
  sheet wrapped in own ScaffoldMessenger; `generateWeighmentSheet` returns bool (content unchanged).
  21 tests. `category_type` is enum (karting, onemake_2w, onemake_4w, f4, touring, rally, drag), nullable.
  User check: approved-only list; each type opens right form; NULL type → message; status refresh on
  return + pull; card names/remarks unchanged; double-tap PDF/Xls/Print → one sheet; Cancel closes.
- PR1 (flutter-dev; QA PASS with notes): `lib/authentication/profile_form_helpers.dart` (title initial,
  DOB picker helpers), `lib/auth/account_delete.dart` (result enum + messages). Edit Profile waits for
  the Firestore doc (`waitForUserLoaded`, spinner, timeout card), title from doc, DOB cancel keeps
  value / opens at saved DOB; Create Profile DOB = picked ?? stored; support text admin@ranbolt.com;
  `deleteUser` returns AccountDeleteResult; profile pages: busy guard, "Account deleted" + logout only
  on success, error message + stay logged in on failure; auth2_profile stray pop removed + now goes to
  Login. Orchestrator then fixed the delete→auto-redirect race (see tasks Resume here). 20 tests.
  User check: 'Ms.' kept; picker cancel; F5 on edit profile; first-time create profile keeps DOB/role;
  delete success (green, Login, app_users row kept) and failure (recent-login message, stays in).
- Follow-ups: QA found B1 (weighment messages drawn behind the sheet → `_sheetScaffoldKey` context) and
  B2 (web browser back never completes an awaited push → `hub_form_launcher.dart`, no await,
  didUpdateWidget quiet reload) — fixed. Delete: router notify reset on any failed delete. Create
  Profile: title from saved value + waits for user doc ("Try again" card, no back on that page).
- Final: QA PASS, 430 tests, analyze 0/69/6.

## 2026-11-29 — PG (6) scrutineer pages + (7) profile: review lists (no code changed)
- Scrutineer (scrutineer agent; details in its MEMORY.md "PG review facts"): hub H1 lists `somOK=true`
  not `status='approved'` (84 hidden) · H2 unknown category_type opens kart forms · H3 stale status after
  a form · H4 no error branch · H5 `driverOK!` unwraps · H6 PDF/Xls no busy guard, silent null · H8 N+1
  queries per card · H12 slate/orange colours. Sealing search SS1 cylinder `.like` + ignores year ·
  SS4 years 2026–2031 hard-coded · SS5 2 s debounce · SS8 sealing hidden < 479 dp. Karting sealing KS1
  null-unsafe init + 1.2 s delays · KS2 partial section saves, flag set before DB success · KS6 create:
  double insert, only 2 Firestore event codes accepted · KS7 re-seal skips validate · KS8 signature
  "Clear" only closes. Engine seal ES1 date-picker cancel writes `sealDate` null · ES2 Seal double submit,
  silent upload fail · ES4 Rotax-only validators (needs meco). Seal summary SM1 counts soft-deleted seals
  (RPC needs SQL proposal) · SM2 search with empty filters fails silently. Weighment WS1 Cancel dead ·
  WS3 >~55 entries overflow (use MultiPage) · WS5 sheet overflows < ~715 px. 0 `showAppMessage` calls.
- Profile (orchestrator): the nav bars open `user_profile_page`; `auth2_profile` is pushed then
  replaced by splash at once (dead). P1 delete shows "Account Deleted" + signs out even when delete
  failed · P2 `onUserDeleted` cloud function is empty (Firestore doc NOT deleted, contrary to decisions
  2026-11-11) · P3 version text hard-coded · P4 support address "admin@Ranbolt" invalid. Edit Profile E1
  title always resets to 'Mr.' · E2 date-picker cancel nulls DOB/age in Supabase · E3 fields read the
  Firestore doc once in initState (empty on web refresh → blanks saved) · E4 no busy guard/try-catch,
  raw SnackBars · E5 Unsplash stock avatar fallback. Create Profile C1 DOB only from picker · C2 gender
  missing = silent return.
- Waiting: user picks.

## 2026-11-29 — PG-JK: JK form fixes A+B+C (uncommitted; QA + rep checks PENDING)
- flutter-dev implemented all approved items (see decisions.md 2026-11-29): J1 id guards, J2 category
  message, J3 busy guards, J4 try/catch + showAppMessage; J5 layout, J6 lock, J7 refuse approved/rejected
  (JK + IAME), J8 picker cancel keeps file, J9 UTC, J10 case normalisation, J11 messages, J12 cached
  futures; C1–C8. IAME page-3 `app_users` write already existed — only guard + try/catch added.
- New shared `lib/pages/user_pages/registration_form_helpers.dart` (iame_form_helpers forwards),
  `jk_pages/jk_form_helpers.dart`; C7 in preview_button, user_home_page, scruitneer with_a_drop_page.
- Proof (developer): analyze 0/69/6 baseline, 338 tests (16 new). Live data: only JKTRF R1 (race-control
  only) has null `event_categories.category_type`; Winter Cup all set.
- Verified: QA PASS with notes (343 tests, analyze 0/69/6); iame OK; jk OK; scrutineer OK for current
  events. QA follow-ups fixed (J12 cached event/category futures, team onChanged guard, no numbers
  message on refused entries). User: no message needed for past events with null category_type.
- Open: user app check on the test event; page-4 Save writes 'NA' to attachmentLink when no PDF
  (pre-existing) — user to decide; group D (visual, JK yellow) next.

## 2026-11-29 — PG-JK group D: JK visual pass (uncommitted; jk OK, QA PASS after fix)
- Accent rule (user): fills (buttons, Submit, progress bar) = event colour `event_pColour` via
  `eventAccent()` (fallback theme primary) with `onAccent()` text (black/white by luminance), in
  `registration_form_helpers.dart`; titles + text/icon accents on white = mustard `kJkTitleMustard`
  #D4B91F (`jk_form_helpers.dart`); links stay tertiary. JK events keep #ffed00.
- D1 cards → secondaryBackground/alternate; D2/D3 titles+headings mustard; D4 20 on-fill sites onAccent;
  D5 'Save & Next' on save buttons pages 2–4; D6 all buttons 48; D7 ~159 redundant GoogleFonts
  overrides removed (13 with non-base weight restored after QA found weight changes); D8 Documents
  buttons (Submit filled, others outlined mustard, Remove in error); D9 Register sheet (handle, radius,
  filled Register, Expanded buttons); D10 spacing 16/12 on pages 1–2 only; D11 semantic labels.
  StepProgressHeader got optional `accentColor` — JK + IAME pass the event colour. All 8 JK dropdowns:
  light `alternate` 1dp border (user request). Hard-coded colours in JK files 16 → 0 (+1 named const).
- Proof: 377 tests, analyze 0/69/6. Not seen on a device.
- Open: D10 spacing pages 3–4, clear-icon tap targets, D12 shared input decoration (later); Back button
  still filled (offered outlined); mustard text ~2:1 contrast (user's choice).

## 2026-11-29 — JK form: step header + team skip by `noTeamName` (uncommitted; jk OK, QA PASS)
- Reused `StepProgressHeader` inside the PageView container (as IAME): titles Vehicle / Racing number
  ("Racing number (by lot)" when `lot_CompNumber` is not false) / Address & emergency / Entrant team /
  Documents & submit. Team skipped → 4 steps (pages 0,1,2,4). Page tracked via `onPageChanged`
  (`_model.currentPage`); the 2↔4 jump passes page 3 but shows as step 3 of 4, never "Entrant team".
- Team skip (3 nav sites + page-3 "choose your team" check) now `jkSkipsTeamPage(row)` =
  `noTeamName == true || onemake_2w/4w` — identical for every current category (prod: `noTeamName`
  true only on one-make rows; 9 legacy null-type rows keep the team page).
- Files: `jk_form_helpers.dart` (jkSkipsTeamPage, jkStepTitles, jkStepIndex; unused kJkFormSteps
  removed), `j_k_registration_model.dart`, `j_k_registration_widget.dart`; tests
  `jk_step_header_test.dart` (13), `jk_form_layout_test.dart` (18, frame copy: web/Android/iPhone/SE,
  keyboard, resize). Proof: 374 tests, analyze 0 errors / 69 warnings.
- Category flags `lot_CompNumber`, `noTeamName`, `isTurboAllowed`, `hasRookieCategory` documented by
  the user → jk-championship + supabase-data memory. Note: an organiser setting `noTeamName` on a
  non-one-make category now hides its team page (intended).
- User check: F4/touring 5 steps, Levitas/RE 4 steps, RE title "(by lot)"; Next/Back/skip update the
  header; page bottoms not cut off (phone, iPhone, web).

## 2026-11-29 — IA1: IAME form view-only once submitted (uncommitted; iame OK, QA PASS)
- `locked = iameFormLocked(row?.status)` (true unless `pending_submission`; null row = locked) in
  `iame_registration_widget.dart`: 17 text fields `readOnly` + clear-X hidden (no `enabled:false`, text
  keeps colour); 4 dropdowns `disabled`; medical + 3 fee radios and date button inert; declaration
  checkbox keeps `tertiary` fill when locked; radios keep colours via `keepRadioColoursWhenLocked`.
- Bug fix: payment-proof upload button hidden for every non-pending status (was only `submitted`).
- P2 locked number dropdowns add the saved number to options for display (`iameLockedNumberOptions`)
  — rejected entries could show blank. Helpers in `iame_form_helpers.dart`; 12 tests in
  `test/unit/pages/iame_form_lock_test.dart`.
- Page 3 values come from the Firestore profile — intentional (decisions.md 2026-11-29).
- Proof: 322 tests, analyze 0 errors / 69 warnings. Page wiring untested until S2.
- User check (test event): submitted/approved/rejected entry → all pages read-only, numbers visible, no
  upload button, PDF link + Next/Back + scrolling work; pending entry unchanged.

## 2026-11-29 — IAME form bottom cut-off fixed (uncommitted; QA PASS)
- Outer non-scrolling SingleChildScrollView → Expanded; form area fixed 0.9h → Expanded (banner stays
  0.1h). Each page scrolls to its buttons; user's spacers kept. Tests: `iame_form_layout_test.dart`
  (web/Android/iPhone, keyboard, web resize). 310 tests, analyze 0 errors / 69 warnings.
- Known limit: phone LANDSCAPE with keyboard open — banner (0.1 of full screen) + header leave no room
  for the page. Possible fix: hide banner while the keyboard is open. JK/MECO pages may have the same
  old frame — check when reviewing them.

## 2026-11-28 — PG page 4: IAME entry form (uncommitted; Winter Cup LIVE)
- Step 1 (behaviour, iame-championship verified OK, QA PASS after fixes): Submit only for
  pending_submission (rejected → red label, B6); Option-1 missing → message; RPC casts safe; sheet
  requires Category + Team; picsum image removed; date-picker cancel keeps date; emergency phone split
  at first '-' (`splitStoredPhone`); FMSCI card not hidden by missing Firestore doc (fetch kept);
  `payment_amount` = shown total via `iame_form_helpers.dart` (B4; Winter Cup still 29,200 until its
  late-fee date, then 38,050); CAPS/Title normalised at save on all platforms (`normalizeTextCase`);
  Submit `registered_at` in UTC (B3, this field); `medical_disclosure` saved on P4 (column added by
  user). QA fixes: rejected chip wrapped in Flexible (overflow), fee future resets on error.
- Step 2 (visual, revertible: `PG4_iame_step2_visual.patch` in session scratchpad): step header
  (`step_progress_header.dart`), styled messages, 'Save & Next', status pills; sheet errors shown
  inline (SnackBars hide behind bottom sheets). QA PASS after fix: header moved inside the fixed
  0.9h PageView container (it pushed page bottoms off-screen). Pre-existing: that layout already
  hides 16-97 px at the bottom of each page (no scroll) — candidate layout fix later.
- Proof: 296 tests, analyze 0 errors / 69 warnings (was 72).
- Note: a draft submitted on/after the late-fee date stores the late total even if paid earlier.

## 2026-11-28 — PG page 3: driver events list + Race Day + nav bars (uncommitted)
- Step 1 (behaviour): `lib/backend/supabase/driver_entries.dart` — registrations + ONE events query
  (was one query per card), `DriverEntriesLoader` cache; reloads on pull-to-refresh
  (`lib/components/pull_to_refresh.dart`) and when the page is shown again (`didUpdateWidget` →
  `invalidate()`; QA found go-back reuses the page State → stale status). Race Day lists
  `status = 'approved'` (was somOK). "Approved" opens Race Day. Guards: null cover/name/reg-end
  can't crash lists. Championship button removed. Nav bars share `lib/components/app_nav_bar.dart`;
  main tabs `go`, Profile pushed, current tab inert. Sealing tab via `go` → no back arrow there.
- Step 2 (visual, revertible alone; patch `PG3_step2_visual.patch` in session scratchpad):
  `app_empty_state.dart` (text cards, no images — user), `status_chip.dart` (approved green tappable,
  rejected red label, no button), nav bar white floating, gold pill + blue icon for the open tab.
- Proof: 265 tests (QA added reload-hook + nav layout tests), analyze 0 errors / 72 warnings. QA PASS
  (step 1 after the reload fix, step 2). Notes: green chip icon ~2.7:1 on its tint (text is black).
- Trigger check (user question): `seed_race_results_on_approval` only on change TO approved, upserts,
  never wipes results; nothing deleted when moved back to pending; scrutiny rows are created by the
  organiser web app (UNIQUE registration_id on driver_scrutiny / kart_scrutiny_check).

## 2026-11-28 — PG2: auth pages visual items I + J (uncommitted, on trial)
- I: "Create Account" / "Sign in here" links gold → `tertiary` blue; terms checkbox tick light grey →
  `primaryText`. Focus outlines left gold (app-wide pattern; decide in U1, not per page).
- J: "Welcome!!" → "Welcome!" (left-aligned like its subtitle); Forgot password is now a blue text link
  right-aligned under the password field (was a full-width grey button at the bottom); removed FF
  leftover comments; Forgot page wording (typo "recieve", spam note no longer ALL CAPS, info text);
  success dialog: mail icon (theme success), "Reset link sent", clearer text, "OK".
- User asked for these separately so they can be reverted alone: revert patch kept in the session
  scratchpad (`git apply -R PG2_I_J.patch`). Proof: 235/235 tests, analyze 0 errors / 72 warnings.

## 2026-11-28 — PG page 2: Login / Create account / Forgot password, fixes A–G (uncommitted)
- A: signup setup is retry-safe — `lib/backend/user_setup.dart` (`completeSignup`, `ensureAppUserRow`,
  pure `signupRole`/`newAppUserRowData`). Create page resumes a half-made signup when already signed in
  with the same email; Create Profile save inserts a missing `app_users` row before its update.
  Same data as before for a normal signup (email now trimmed). `app_users.firebase_uid` is UNIQUE.
- B: Forgot password success dialog only when sent (`resetPassword` returns bool). C: FFButtonWidget
  already blocks double taps (review finding was wrong); Enter-key paths guarded by `isSubmitting`.
- D: plain-language Firebase errors (`auth_error_message.dart`) shown with new shared styled message
  `lib/components/app_message.dart` (`showAppMessage`, error/success/info) — use it for feedback
  messages instead of plain SnackBars (user wants neat, styled messages).
- E/F/G: form validators (`lib/authentication/auth_validators.dart`), error text in theme error colour,
  one autofocus, Enter = next/submit, AutofillGroup, Login↔Create use `go`. H: terms link stays external.
- No Google sign-in button exists in the app (code only) — nothing to test for it in M1.
- QA PASS; its 2 notes fixed (login email trimmed; `prepareAuthEvent` only before a real account
  creation). Accepted: a signed-in user with no role who re-enters their own email on Create account
  skips the password (own session, role kept, rows never updated).
- Proof: 235/235 tests (35 new: helpers, app_message, auth form widget tests, user_setup), analyze
  0 errors / 72 warnings / 6 infos (baseline). Not testable until S2 fakes: `completeSignup`, resume
  path, reset-success dialog → user checks one signup, one login, one reset in the app.
- Next: PG2 (visual items I, J).

## 2026-11-28 — Scrutineer home pull-to-refresh (uncommitted; QA findings fixed)
- `RefreshIndicator` (theme primary) around the event list, `Positioned.fill` so the whole page area is
  pullable, `ScrollConfiguration` with all drag devices so a mouse can pull on desktop web,
  AlwaysScrollable physics. Refresh failure keeps the list + SnackBar.
- QA blocking bug fixed: `setState(() => x = Future…)` returned a Future → debug assert → false
  "Couldn't refresh". Now block body; catch narrowed to `on Exception`.
- Verified: 200/200 unit tests (incl. QA's `scruitneer_landing_refresh_test.dart`), analyze clean.
  Diff is mostly re-indentation (view with ignore-whitespace).

## 2026-11-27 — OA1 step A: scrutineer home filtered by organiser (uncommitted; QA PASS)
- New `lib/backend/supabase/scrutineer_access.dart`: Firebase uid → `app_users` → `organiser_users`
  (`scrutiny`/`assistant_scrutineer`) → public events of those organisers. Scrutineer landing uses it
  (loaded once in initState) + empty-state message. Login/routing/Firestore role unchanged.
- Verified: 197/197 unit tests (6 new), analyze clean on changed files.
- Rollout: only 1 of 7 current scrutineers is linked in `organiser_users`; organisers must link the rest
  (and the test Scrutineer login) before this is deployed. A failed query now shows the spinner until the
  page is reopened (before: retried silently on rebuild).
- Final design (user): only role `scrutiny` counts (`assistant_scrutineer` removed); no step B, no
  temporary scrutineers, no date window. 197/197 tests after the change.
- Next: next page (user's choice).

## 2026-11-27 — PG page 1: Landing splash screen (uncommitted; QA PASS)
- Routing waits for the Firestore user doc (`waitForUserLoaded` in `role_guard.dart`, 10 s) instead of a
  fixed 2 s; on timeout stays on splash (retry button). Min splash 1.5 s; forceUpdateCheck runs in parallel.
  Events list / Create profile use `go` (no Back to a frozen splash). Organiser/Organiser_Office → sign
  out → Login. Routing decision extracted to pure `splashDestination` (model file), same order.
- No visual change (user: colours, layout, animation, tagline stay exactly as they are).
- Verified: 191/191 unit tests (9 new), analyze baseline unchanged (0 errors / 72 warnings / 6 infos).
- Behaviour notes: a deleted Firestore user doc now waits 10 s + retry instead of going to Create account;
  a doc arriving after 10 s needs the retry tap. Awaiting user check (hot restart, Driver + Scrutineer).
- Next page: user's choice (suggested: Login / Create account / Forgot password).

## 2026-11-27 — S0 registration field matrices (draft)
- Championship agents wrote `.claude/agent-memory/{meco,iame,jk}-championship/field-matrix.md` from code
  at 0b4ee9a + read-only config queries. MECO 39 rows, IAME 43, JK 58. No app code changed.
- Findings: IAME `upload_document` is dead code (B1b only affects it); IAME `payment_amount` hard-coded
  '29200'; JK ID proof goes to Firebase Storage, not `jk_bucket`; JK form and Preview/scrutiny read
  `category_type` from different tables. Bugs collected as task B2.
- Follow-ups: user sign-off + §9 answers; scrutiny field matrix (scrutineer).

## 2026-11-27 — Championship + scrutineer representative agents
- Added `.claude/agents/{meco-championship,iame-championship,jk-championship,scrutineer}.md` (advise +
  verify, no app-code edits) with knowledge files in `.claude/agent-memory/<agent>/MEMORY.md`, seeded
  from code + read-only queries on `race_championship`, `championship_categories`, `event_categories`.
  Scrutineer also has `printable-sheets.md` (content spec, waiting for user's details — task SC1).
- Wired into CLAUDE.md agent table and `/orchestrate` (brief before build, verdict after).
- RPPL on hold; no agent. S0 field matrices now owned by the championship agents.

## 2026-11-27 — T1, T1c, R1, R2, R6, R7, W1 (uncommitted; user reviews + commits)
- T1/T1c (qa-reviewer): 182 unit/widget/router tests in `test/unit/` — custom functions, serialization,
  enums, structs, a pure custom action, role guard, pinned route table, go_router guard flows. No backend.
- R1/R2 (flutter-dev): login required on all routes except `/`, login, create-account, forgot-password,
  terms; per-route `allowedRoles` enforced by new `lib/flutter_flow/nav/role_guard.dart` (`RoleGate` in
  FFRoute pageBuilder; waits for the Firestore role, 10 s timeout, denied → '/'); `debugLogDiagnostics`
  debug-only.
- R6: Edit Profile back arrow → Scrutineer home for Scrutineers; `/user-events-list` now Driver-only.
- R7: first-time Create Profile save keeps existing role (Driver only if none), Firestore + Supabase.
- W1: deleted `lib/weight_check/` + `lib/components/driver_weight_row_*`; `weightStatus` now unused.
- Verified: 182/182 tests pass; analyze 0 errors / 72 warnings / 6 infos (baseline). QA PASS twice.
- Follow-ups: user manual check M1; O1 (organiser web app and app_users.role); B1 bug decisions; T1e.

## 2026-11-27 — Decisions D1/D2/D4, test environment tasks
- Recorded decisions; reworked S3–S5 to "shared sections, separate championship forms"; added S0
  field matrix and Consolidation rules in CLAUDE.md.
- Checked local toolchain; added E1–E7 (test environment) to tasks.md. Found that local runs hit PROD.
- D6 decided: test in production with test accounts/event; E3/E4 deferred; CLAUDE.md rule 7 updated.

## 2026-11-27 — Routing + structure assessment, task list
- Assessment only, no code changed. Findings: go_router 12.1.3 is already the router (no migration
  needed, upgrade later); ~16 app routes lack `requireAuth` and there's no role guard; 168k lines of Dart,
  four 10–15k-line page files; registration and scrutiny pages are 55–80% duplicated; 163 direct Supabase
  table calls from 44 widget files; no tests.
- Created `.claude/memory/tasks.md` (task list); wired into CLAUDE.md and /orchestrate.
- Waiting on user decisions D1–D5.

## 2026-11-27 — UI agent, .gitignore, decisions
- Added `ui-designer` agent and `.claude/memory/design-system.md` (current tokens + known UI debt).
- Added standard Flutter `.gitignore` (no tracked files became ignored).
- Recorded: working branch, Mac/Xcode iOS workflow, Supabase security deferred, legacy pages to delete later.
- Follow-ups: first design-system pass (spacing/radii/components, needs user approval); decide web hosting.

## 2026-11-26 — Claude Code setup
- Added `CLAUDE.md`, agents (`flutter-dev`, `supabase-data`, `qa-reviewer`, `release-platform`),
  `/orchestrate` skill, repo memory, and `.claude/settings.json` (blocks mutating Supabase tools).
- Supabase audit (read-only): all RLS policies are `USING (true)` for anon/public; security advisor
  issues recorded in CLAUDE.md "Known risks".
- Follow-ups: Firebase→Supabase auth bridge + real RLS (deferred, see 2026-11-27).
