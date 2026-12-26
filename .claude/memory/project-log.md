# Project log

Newest first. Each entry: date, what changed, why, files, follow-ups.

Older entries (2026-11-26 to 2026-12-10): [archive/project-log-2026-11-26_to_2026-12-10.md](archive/project-log-2026-11-26_to_2026-12-10.md).

## 2026-12-26 — Automatic checks on GitHub (T2)
- `.github/workflows/checks.yml`: four checks per push, no secrets, read-only, actions pinned by commit. Same commands pass in a fresh LF clone (1,345 tests, analyze 41 old issues).

## 2026-12-26 — Create Profile restyled (PF1)
- One shared layout `lib/authentication/profile_form_view.dart` (`ProfileFormView`), used by `EditProfileView` and `CreateProfileView`; each page keeps its own model, checks and saving. Edit Profile renders pixel-identical to before.
- `edit_profile_auth2_widget.dart` = load, photo, date picker, save + next page (code identical to before, compared by script). Role rule, `ensureAppUserRow`, `profileOK` and the splash redirect unchanged.
- `AppPage(showBack: false)`: logo instead of the back button (Create Profile has no way back, as before). The "Your full name..." hints are gone.
- Tests: `create_profile_page_test.dart`, `app_page_test.dart`.

## 2026-12-26 — Edit Profile restyled (PF1)
- `auth2_edit_profile_widget.dart` (1,904 → 342 lines) = load, photo, date picker, save (code identical to before, compared by script); layout in `edit_profile_view.dart` on `AppPage`, reusing `RegisterSheetField` / `RegisterSheetDropdown`. Only logic addition: no "saved" message if the page was closed while saving.
- Labels sit above the boxes; "as on Racing License / Passport / Govt ID" and "in case of a minor" are notes on the card. The whole date box opens the picker.
- Then (separate change): back returns to Profile (`BackToProfile`); with no page below (refresh / direct link) it opens Profile. The phone back button did nothing here before.
- Unsaved changes: the page state uses `UnsavedChangesMixin` (`unsaved_changes.dart`); `BackToProfile(page:)` asks on arrow, phone back and iOS swipe. Typing, dropdowns, a picked date and an uploaded photo count as edits; only a finished save clears them.
- Tests: `edit_profile_page_test.dart` (incl. real go_router back tests).

## 2026-12-26 — Profile page restyled (PF1)
- `user_profile_page_widget.dart` = data + actions (unchanged); layout in `profile_view.dart` on `AppPage`. New `lib/components/app_list_row.dart` (`AppListCard`, `AppListRow`); `PushSettingsRow` uses it. Old banner, gradient title and button animation gone.
- "Terms of Service" → "Privacy Policy" (same link). Version text raised per deploy by `tool/bump_version_text.dart` (not run yet; next = `v 1.0.4_B7.26`).
- Tests: `profile_page_test.dart`, `tool/bump_version_text_test.dart`.

## 2026-12-25 — N2 bell + notifications list (4af7479)
- Live check: table applied and locked, `send-push` v2 = repo; `my-notifications` v1 deployed later the same day = repo (401 without a login, web preflight OK). Not yet tried with a real login.
- `lib/backend/push/my_notifications.dart` (unread/arrivals notifiers, fetch, markRead), `lib/components/notifications_bell.dart` (Race Day AppBar), `lib/pages/user_pages/notifications_page/` (AppPage; driver-only route `/notifications`, 47 routes). `openPushRoute` shared by push tap and list; a tapped push marks its row read; sign-out clears the count.
- Tests: `notifications_page_test.dart`; 1,301 passing; analyze 41.

## 2026-12-25 — N2 stored notifications: SQL + functions written
- `supabase/proposed/2026-12-25_n2_user_notifications.sql` (+ rollback); `send-push` stores rows first, then sends (a storage problem never stops the push; one phone's network error no longer stops the others); new `my-notifications`; `_shared/firebase_auth.ts`. Triggers and `register-device` unchanged.
- Checked: 14 node tests; `deno check`; SQL + rollback on local PGlite; both functions against fakes.

## 2026-12-25 — Turn notifications on later (N1b, uncommitted)
- `push_notifications.dart`: `permission` notifier, `refresh()` (also on app resume, registers the device when just allowed), `turnOn()` (system box, or phone settings when the phone won't ask again), `remindAfterSubmit()`, card snooze. Sign-out now blocks a registration still in flight.
- UI `lib/components/push_reminder.dart` (`PushSettingsRow`, `PushOffCard`): Profile, Notice Board. MECO/IAME/JK Submit call `remindAfterSubmit()` after the page change; submit data and messages unchanged.
- Tests `push_reminder_test.dart`. The permission box and settings jump need a real phone (not covered by tests).
- Don't run several `flutter test` processes at once (they clash in `build/test_cache`); one run with `-j 14` instead.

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

