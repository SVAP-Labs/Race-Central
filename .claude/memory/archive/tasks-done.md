# Race Central — finished tasks (archive)

Moved verbatim from `tasks.md` on 2026-12-23. Newest first. Open work: `../tasks.md`.

## 2026-12-23 — EV1 event codes — user tested, working

| ID | Task | Owner | Status |
|---|---|---|---|
| EV1 | **Event access codes (user idea 2026-12-12, future).** Some organisers (sponsor conflicts, e.g. MRF vs JK Tyre) don't want their events listed next to others. Organiser marks an event "code only" + sets a code (e.g. `INKCR12026`); driver enters the code in the app → event card unlocked for that driver → registers as today. User clarified 2026-12-12: `is_public` keeps its meaning unchanged (event open/published); the code is an EXTRA filter on public events — EVERY public event has a code; driver list = public AND driver unlocked its code (no code entered → no events listed). Purpose: keep organisers' sponsors happy. Rollout: all live public events need codes before release; drivers' existing registrations must stay visible. Proposed design (2026-12-12, not yet confirmed): code on `race_championship` (per championship season; events link via `events.event_championship`), unlock saved LOCALLY on the device as a LIST of codes — a driver can enter several (JK + IAME → sees both) (user 2026-12-12: no new table; simple codes, re-entering is fine; re-enter the code on a new device / reinstall / cleared browser; registrations already keep registered events visible) — only DB change = code column on `race_championship`; events list shows public events of unlocked championships + events the driver is registered in; box "Enter the event code provided by your organiser". One code per organiser championship season (JK gives one code, IAME gives "IAME 2026"). Notes: don't reuse `is_public` (scrutineer list `scrutineer_access.dart:40` and tester demo `review_demo.dart` depend on it) — new column(s); it hides events from the list, it is not confidentiality while RLS is open (X1); organiser web app sets the code (shared DB, coordinate). Open: code per event or per championship, unlock kept after event, invite link/QR | user decides → supabase-data + flutter-dev + reps | DONE — user tested org codes in the app 2026-12-23 (working). App code committed in aeb9011 (`event_codes.dart`, `event_code_card.dart`); next: user tests in the app. User 2026-12-22: will set an org_code on EVERY championship (then a driver without a code sees only events they are registered for). **Final design (user 2026-12-22): the code is the existing `race_championship.org_code`; no Supabase change.** Championship without org_code = shown to every driver (on 2026-12-22: IAME SERIES, MECO MERITUS CUP). Guest page lists ALL public events, no code. Organisers must give drivers their code (Winter Cup: `IAMEWIN`) |

## 2026-12-20 — Hub status counts + Race Day scrutiny status (committed 78df79e)

- **DONE 2026-12-20 (committed 78df79e):** hub status counts (OK / In Progress / Pending) +
  search by entry number or driver name; driver Race Day card shows Vehicle/Driver scrutiny status + scrutineer
  remarks. SKIPPED by user: "My next session" (timetable data not reliable yet).

## 2026-12-07 — B5 picker cancel keeps file; B1 suspected bugs

| ID | Task | Owner | Status |
|---|---|---|---|
| B5 | Picker cancel wipes an already-uploaded file (JK ID proof + insurance PDF; check IAME payment proof). Approved 2026-11-27: cancelling keeps the previous file. Build it into UP1 | flutter-dev → qa-reviewer | DONE in code 2026-12-07 — QA PASS 2026-12-07 (only engine seal signatures wiped; project-log) |
| B1 | Suspected bugs found by T1 (pinned as `// BUG?:` in tests, not fixed) — user to decide: (a) `weightStatus` limit 9000 kg vs doc 5000 kg, and "NaN" → OK (used in driver weight row); (b) `isUrlPDF(null)` throws and matches ".pdf" anywhere in URL (used in IAME upload document); (c) `calculateAge` gives negative age for future DOB; (d) `getEntryNumbers` always [] and (e) `formatRacePosition` special codes dead — both unused | user decides → flutter-dev | DONE in code 2026-12-07 (a NaN→INVALID, 9000 kept; b isUrlPDF null-safe + extension; c no fix; d getEntryNumbers deleted; e formatRacePosition left) — QA PASS with notes 2026-12-07 |

## 2026-11-29 — Handoff items finished since (PG 9 QA, age decision, order of pages, uncommitted work, agents)

- **FIRST on resume: PG (9) driver scrutiny forms — only `qa-reviewer` still to (re-)run** (update maps
  vs HEAD, kart U15 values for age <15 / >=15 / null, adult duplicate-gear path, busy/mounted, helper
  move didn't change vehicle forms; 484 tests / analyze 0/39/6 by developer). Already received
  2026-11-29: scrutineer OK, jk OK, iame OK (all 8 Winter Cup drivers have app_users.age), meco OK
  with notes. Then give the user the app check-list (project-log "PG (9) ... implemented") + ask OK
  for unasked visuals (focus border teal → blue, bigger checkboxes).
- **User decision (from meco):** `app_users.age` is a STORED integer this app never writes; 93 of 333
  users with a dob have a stale age, 15 cross the U15 line (14 shown U15 though now 15+), 8 have age 0
  (→ U15), 35 no age. Option: derive kart U15 from `app_users.dob` instead (behaviour change).
- **Next after PG (9): MECO entry form** (old frame / bottom cut-off, no step header), then event info
  pages.
- **2026-11-29 (later): review lists for (6) scrutineer pages and (7) profile delivered; user picked
  (decisions.md 2026-11-29): task SH2 (hub + weighment) and PR1 (profile) — DONE. Sealing pages
  parked (SL1).**
- **NEXT (user, 2026-11-29): (6) Scrutineer pages, then (7) Profile page (`auth_2_edit_profile` +
  first-time Create Profile). MECO form postponed by the user — do it later**, then scrutiny forms and
  event info pages. Start each with the review list (use `scrutineer` agent for scrutineer pages).
- **Uncommitted work in the tree** (user reviews + commits): T1, T1c, R1, R2, R6, R7, W1 (2026-11-27)
  + splash fixes, OA1, pull-to-refresh, E6 launch configs, new agents/memory (2026-11-27/28) — see
  project-log. Proof: 200/200 unit tests; analyze 0 errors / 72 warnings / 6 infos (baseline).
- **Agents:** championship reps `meco-/iame-/jk-championship` + `scrutineer` (advise/verify, sonnet);
  `flutter-dev`, `qa-reviewer` on opus; rest sonnet. Field matrices (S0) drafted, user answers in
  decisions.md "S0 answers".

## 2026-11-28 — B4 IAME payment_amount

| ID | Task | Owner | Status |
|---|---|---|---|
| B4 | IAME `payment_amount` hard-coded `'29200'`: must be entry fee (or late entry fee after `evenLateFeeDate`) + tyre fee + fuel fee, per category. Organiser web app reads it | flutter-dev → iame-championship verifies → qa-reviewer | DONE (2026-11-28, PG4: `iame_form_helpers.dart` entry/late fee + tyre + fuel) |

## 2026-11-27 — Setup, T1, T1c, R2, E2, E6, decided D1/D2/D4/D6, environment check

| ID | Task | Owner | Status |
|---|---|---|---|
| T1 | Unit tests: `custom_functions.dart`, custom actions, models/serialization (no backend) — 137 tests in `test/unit/` | qa-reviewer | DONE (2026-11-27) |
| T1c | Route guard tests: `role_guard_test.dart`, `nav_route_table_test.dart` (pins every route's requireAuth/allowedRoles), `nav_guard_router_test.dart` (go_router + fake auth) — 40 tests | qa-reviewer | DONE (2026-11-27) |
| R2 | Turn off `debugLogDiagnostics` outside debug builds | flutter-dev | DONE (2026-11-27) |
| E2 | Android toolchain: install `platforms;android-36` + `build-tools;36.0.0` (sdkmanager), accept licences; then `flutter doctor` clean. JDK already OK: Flutter `jdk-dir` = `C:\Program Files\Java\jdk-17` | user | DONE (2026-11-27) |
| E6 | One-command run: VS Code launch configs for Chrome and the Android emulator (`.vscode/launch.json`) | release-platform | DONE (2026-11-27) |

Decided 2026-11-27: D1 (only login, create account, forgot password, terms are public), D2 (go step by
step), D4 (no dark mode — light only), D6 (no separate test DB — test in production with test
accounts). See `decisions.md`.

Checked 2026-11-27 on the Windows PC: Chrome ✔, Android emulator `Pixel_6_API_Test` ✔, Node 22 ✔,
Firebase CLI 14.15 ✔, Supabase CLI 2.101 ✔, Docker ✘. Flutter is FlutterFlow's bundled SDK
(`AppData\Roaming\FlutterFlow\flutterflow\flutter`, channel "user-branch"). Android SDK 34 installed but
app compiles against SDK 36; licences not accepted; `java` on PATH is JDK 11 (AGP 8.11 needs JDK 17+).

| ID | Task | Date |
|---|---|---|
|---|---|---|
| — | Claude Code setup: CLAUDE.md, agents, /orchestrate, memory, settings, .gitignore | 2026-11-27 |
| D4 | Dark mode not needed. No code change: `main.dart` defines no `darkTheme`, so the app already always renders the light theme | 2026-11-27 |

