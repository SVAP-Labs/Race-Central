# Race Central — project context

Motorsport event app (karting, two-wheeler, touring, open-wheel, one-make series). Originally built in
FlutterFlow; now being developed directly in Flutter with Claude Code. Targets: **Web, Android, iOS**.
Currently used mainly as a web app (still served from the FlutterFlow URL).

## Users (only two)
- **Driver** — registers for events (generic, IAME, JK, MECO flows), fills driver + vehicle scrutiny
  details, views timetable/schedule, regulations, noticeboard, entry lists, results, live timing, streaming.
- **Scrutineer** — opens an event and runs scrutiny: driver/kart/vehicle checks, engine sealing, seal
  summary, weighment sheets, scrutiny sheets (PDF/Excel). (Weight check screen deleted 2026-11-27.)

Organiser features moved to a **separate organiser web app (not in this repo) that shares the same
Supabase database**. Organiser-era code here (`lib/pages/s_o_m_pages/`, `lib/pages/admin_pages/`,
`UserRole.Sporting`, `organisers`/`organiser_users` usage) is **legacy and will be deleted later: don't
extend, polish or refactor it, and don't delete it until the user schedules that**.

Role is stored in Firestore `users.role` (`UserRole` enum: `Driver`, `Scruitneer`, `Sporting`). Routing by
role happens in `lib/pages/landing_splash_screen/landing_splash_screen_widget.dart`. The misspelling
`Scruitneer` is in stored data and enums — never "fix" it in values that are persisted or compared.

## Stack
- Flutter (local 3.47.6), Dart SDK `>=3.0.0 <4.0.0`, `go_router` 12, `provider` (`FFAppState`), per-page
  `*_model.dart` + `*_widget.dart` pairs (FlutterFlow pattern).
- **Firebase** project `race-control-01-2026`: Auth (email/password + Google), Firestore (`users`,
  `app_version`, support records — see `lib/backend/schema/`), Storage, Cloud Functions
  (`firebase/functions/`), Performance.
- **Supabase** project `RaceControl_26` (ref `rapbhkvgkjmcmlbamwlz`, ap-south-1) holds all event data
  (~49 public tables: events, event_registrations, driver_scrutiny, kart_scrutiny_check, ks_karting_checks*,
  sealing, engine_seals, tyre_lots, race_results, race_schedule, …). Client: `lib/backend/supabase/`
  (`SupaFlow`, one Dart class per table in `database/tables/`). The app uses the **anon key**; Supabase does
  not know who the Firebase user is. Project `TestProject` (inactive) is unused.

## Layout
| Path | What |
|---|---|
| `lib/main.dart` | init: Firebase → Supabase → `FFAppState` |
| `lib/flutter_flow/` | FlutterFlow runtime: theme, widgets, util, `nav/nav.dart` (all routes), `nav/role_guard.dart` (role check) |
| `lib/auth/`, `lib/authentication/` | Firebase auth + login/profile screens |
| `lib/pages/user_pages/` | Driver screens (incl. `iame_pages`, `jk_pages`, `meco_pages`, scrutiny forms) |
| `lib/pages/scruitneer_pages/` | Scrutineer screens (scrutiny, sealing, seal summary, weighment) |
| `lib/custom_code/` | hand-written actions (PDF/Excel sheets, entry lists, force-update) and widgets |
| `lib/backend/` | Supabase tables, Firestore schema, API calls, cloud function wrappers |
| `firebase/` | rules, indexes, cloud functions |

## Routing & access (R1, 2026-11-27)
- Every route needs login except `/`, `/Login`, `/create-account`, `/forgot-password`, `/termsandconditions`,
  `/guest-events` (guest mode, App Review 5.1.1(v), 2026-12-20: "Skip" on the login screen opens a read-only
  list of public events; logged out, `/` still shows Login).
- Per-route `allowedRoles` on `FFRoute` (null = any logged-in user), enforced by `RoleGate` in
  `lib/flutter_flow/nav/role_guard.dart` — it waits for the Firestore role (10 s timeout), denied → `/`
  (splash routes the user to their own home). Not done in go_router `redirect`: the role loads after login.
- New routes must declare `requireAuth`/`allowedRoles`; the pinned table in
  `test/unit/flutter_flow/nav/nav_route_table_test.dart` must be updated with them.

## Non-negotiable rules
1. **Keep the brand, raise the polish.** Keep the existing colours (gold + blue) and never turn screens
   monochrome/grey. UI must be uniform: use `FlutterFlowTheme` tokens and shared components as described in
   `.claude/memory/design-system.md` — no new hard-coded colours or ad-hoc text styles. Palette/font
   changes or whole-screen redesigns need user approval first.
2. **Refactors keep behaviour the same.** Generated FlutterFlow code may be refactored, but properly, and
   without changing existing core functionality (registration, scrutiny, sealing, weighment, results,
   auth/routing). Behaviour changes only when the user asks for them.
3. **Supabase prod is read-only for agents.** Schema reads and `SELECT` only; never read personal row data
   unless the task needs it. Any DDL/DML/RLS/function change is written as SQL in `supabase/proposed/`
   with forward + rollback scripts and applied only by the user. Remember the organiser web app shares the
   DB — check impact on it.
4. **Roles and profiles:** a profile save must never change an existing role (a Scrutineer stays a
   Scrutineer). New signups get `Driver`. The Edit Profile page (`auth_2_edit_profile`) doesn't write
   `role`; the first-time Create Profile form (`edit_profile_auth_2` component) writes the existing role,
   Driver only if none (R7, 2026-11-27). **Intentional:** account delete removes the Firebase user but keeps
   the Supabase `app_users` row (organisers need participant history).
5. **All three platforms.** Code must compile for web, Android and iOS — guard web-only/IO-only APIs
   (`kIsWeb`, conditional imports).
6. Don't edit Firebase/Google config files (`google-services.json`, `firebase_config.dart`, iOS plist) or
   signing setup without asking. Never commit secrets or keystores.

7. **Manual testing happens in production** (user decision 2026-11-27; no test copy of the DB). Every
   local run uses PROD Supabase + Firebase. The user tests with the official test logins and a test event
   (task E5), never with real drivers' registrations or live events. Agents never write to the DB
   (rule 3) and never test against Supabase/Firebase — see "Testing split".

## Testing split (user decision 2026-11-27)
- **Agents (`qa-reviewer`) — code-level tests only, no real backends:** unit tests (custom functions,
  custom actions, models, serialization), component/widget tests, and a few integration/system tests
  (`integration_test`, e.g. routing + guards, key flows). Supabase and Firebase are always faked/mocked —
  agent tests never call Supabase or Firebase.
- **User — app testing:** APK on the emulator/phone and the web build, against production, with the
  official test logins. Agents don't hold or use these logins.
- Screens that call `XxxTable()` directly can't be faked cleanly; their widget/integration tests come after
  the repository layer (task S2). Until then, test logic, components and routing.

## Consolidation rules (registration, scrutiny, sealing)
- Championship forms stay separate (IAME, JK, MECO, …) because each collects different data; share
  **sections/widgets and logic**, not one giant form.
- Before consolidating: build a field matrix (fields, validations, defaults, Supabase writes, PDF/Excel
  output per variant) and get user sign-off.
- Add tests that pin each variant's current behaviour *before* changing it; after the change the same
  tests must pass unchanged.
- One variant at a time; old and new must write identical data for the same input.
- Light theme only — no dark mode (user decision 2026-11-27).

## Branches & FlutterFlow exports
- `main` — **release branch** (GitHub default, created 2026-12-23 from f19fcc5): only what goes to the
  stores/web. Every store build (Play, App Store, web) is made from `main`; tag each build
  (e.g. `android-1.0.4-14`). Work reaches `main` by merging a tested point of `migration_to_flutter`;
  cherry-pick only single fixes (then bring the fix back to `migration_to_flutter`).
- `migration_to_flutter` — **the working branch**; all Claude Code development happens here (bigger
  features may use side branches off it, e.g. `ios-push-ready`).
- `flutterflow` — FlutterFlow export branch (user exports here occasionally). Being retired; never develop on it.
  No longer the GitHub default branch (2026-12-23).
- The user reviews and commits changes themselves — don't commit unless asked.
- The user may ask to bring specific commits from `flutterflow` into the working branch. Cherry-pick only
  the commits named, resolve conflicts in favour of hand-written work unless told otherwise, and report
  every conflict resolved (owned by `release-platform`).

## Commands
```
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
flutter build web
flutter build apk            # / appbundle
```
**iOS:** code is changed on this Windows machine; the user builds on their Mac:
```
git pull                      # on the Mac, branch migration_to_flutter
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace   # workspace, not .xcodeproj; sign + archive in Xcode
```
Keep the Flutter version the same on both machines. iOS-only changes (Info.plist permissions, Podfile,
entitlements) can be edited here but are only verified on the Mac — say so when reporting.

## Known risks (verified 2026-11-26)
- **Supabase RLS is effectively off:** every policy is `USING (true)` for `anon`/`public`, so anyone with
  the anon key (shipped in the web bundle) can read/write every table, incl. `app_users` and
  `registration_payments`. Root cause: Firebase Auth is not bridged to Supabase. A real fix needs Supabase
  third-party auth (Firebase JWT) + per-role policies, coordinated with the organiser web app.
  **Deferred by the user (2026-11-27): don't work on Supabase table security until asked.** Don't make it
  worse either (no new open tables/RPCs).
- Security advisor: `view_pdf_entry_lists` is SECURITY DEFINER; 7 SECURITY DEFINER RPCs executable by
  `anon`; 26 functions with mutable `search_path`; 4 tables with RLS but no policy (`cars`,
  `race_control`, `stewards_cases`, `event_registrations_registered_at_backup`).
- Test suite: 1,057 code-level tests (2026-12-22) in `test/unit/` (no backend). DB-heavy screens untested until S2.
- UI inconsistency: ~510 hard-coded colours in ~50 UI files (see design-system.md).

## Open decisions
- Web hosting after leaving the FlutterFlow URL (undecided).
- Long-term split of Firestore vs Supabase data.

## Agents and orchestration
The **main Claude Code session is the master orchestrator** (sub-agents can't start other agents). For
multi-step work, run `/orchestrate <task>`; small single-area tasks can be done directly.

| Agent | Owns |
|---|---|
| `ui-designer` | look & feel: theme/tokens, shared components, layout polish, responsive, accessibility, `design-system.md` |
| `flutter-dev` | behaviour: features, navigation, state, data binding, custom code, refactoring generated code |
| `supabase-data` | schema knowledge, queries, Dart table classes, RLS/migration proposals |
| `qa-reviewer` | tests, review of every code change, regression + 3-platform checks |
| `release-platform` | builds, platform config, Firebase, hosting/store deployment, FlutterFlow cherry-picks |

**Domain representatives** (advise + verify, never edit app code; one per championship family, because a
family shares one entry form):

| Agent | Represents | Event type → form |
|---|---|---|
| `meco-championship` | MECO Motorsports: MECO Meritus Cup, Rotax / Indian National Karting Championship (RMC) | `Karting` → `meco_pages` |
| `iame-championship` | RA Motorsports: IAME Series India, IAME Winter Cup | `Karting_IAME` → `iame_pages` |
| `jk-championship` | JK Tyre Motorsports: Indian National Car Racing Championship (F4, touring, Levitas Cup, Royal Enfield 2W), JK Tyre Racing Festival | `Racing` → `jk_pages` |
| `scrutineer` | Scrutineer user, all championships: scrutiny, sealing, seal summary, weighment, **printable sheet content spec** | — |

Their knowledge lives in `.claude/agent-memory/<agent>/` (categories, form flow, writes, field matrix,
sheet spec). RPPL (Indian Racing Festival) is not onboarded — no agent until the user says so.

## Memory (in repo, committed)
- `.claude/memory/tasks.md` — **the task list: read first when resuming; keep statuses current.**
- `.claude/memory/decisions.md` — confirmed decisions and intentional behaviours.
- `.claude/memory/project-log.md` — dated log of what changed and why (newest first).
- `.claude/memory/design-system.md` — UI tokens, components and patterns (owned by `ui-designer`).
- `.claude/agent-memory/<agent>/MEMORY.md` — each agent's own learned facts.

Read the relevant memory before starting; update it when you learn something durable. Store facts, not
narration; use absolute dates; correct or delete entries that turn out wrong. Never store secrets or
personal user data in memory.
