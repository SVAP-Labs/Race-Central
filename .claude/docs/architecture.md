# Architecture — users, stack, layout, routing

Reference for CLAUDE.md. Read when a task touches roles, backends, folder layout or routes.

## Users (only two)
- **Driver** — registers for events (generic, IAME, JK, MECO flows), fills driver + vehicle scrutiny
  details, views timetable/schedule, regulations, noticeboard, entry lists, results, live timing, streaming.
- **Scrutineer** — opens an event and runs scrutiny: driver/kart/vehicle checks, engine sealing, seal
  summary, weighment sheets, scrutiny sheets (PDF/Excel).

Organiser features live in a **separate organiser web app (not in this repo) that shares the same
Supabase database**. Organiser-era code here (`lib/pages/s_o_m_pages/`, `lib/pages/admin_pages/`,
`UserRole.Sporting`, `organisers`/`organiser_users` usage) is legacy — see CLAUDE.md rule on legacy code.

Role is stored in Firestore `users.role` (`UserRole` enum: `Driver`, `Scruitneer`, `Sporting`). Routing by
role happens in `lib/pages/landing_splash_screen/landing_splash_screen_widget.dart`. The misspelling
`Scruitneer` is in stored data and enums — never "fix" it in values that are persisted or compared.

The app is used mainly as a web app (still served from the FlutterFlow URL); Android is on Google Play,
iOS on the App Store.

## Stack
- Flutter (local 3.47.6; keep the same version on the Mac), Dart SDK `>=3.0.0 <4.0.0`, `go_router` 12,
  `provider` (`FFAppState`), per-page `*_model.dart` + `*_widget.dart` pairs (FlutterFlow pattern).
- **Firebase** project `race-control-01-2026`: Auth (email/password + Google), Firestore (`users`,
  `app_version`, support records — see `lib/backend/schema/`), Storage, Cloud Functions
  (`firebase/functions/`), Performance, Messaging (push).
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
| `lib/components/` | shared UI components (`app_page.dart` page template, `app_file_upload.dart`, messages, …) |
| `lib/pages/user_pages/` | Driver screens (incl. `iame_pages`, `jk_pages`, `meco_pages`, scrutiny forms) |
| `lib/pages/scruitneer_pages/` | Scrutineer screens (scrutiny, sealing, seal summary, weighment) |
| `lib/custom_code/` | hand-written actions (PDF/Excel sheets, entry lists, force-update) and widgets |
| `lib/backend/` | Supabase tables, Firestore schema, API calls, push, cloud function wrappers |
| `firebase/` | rules, indexes, cloud functions |
| `supabase/proposed/` | SQL proposals (forward + rollback) — applied only by the user |
| `docs/` | user-facing guides (push setup, release checklists, store texts) |

## Routing & access (R1, 2026-11-27)
- Every route needs login except `/`, `/Login`, `/create-account`, `/forgot-password`, `/termsandconditions`,
  `/guest-events` (guest mode, App Review 5.1.1(v), 2026-12-20: "Skip" on the login screen opens a read-only
  list of public events; logged out, `/` still shows Login).
- Per-route `allowedRoles` on `FFRoute` (null = any logged-in user), enforced by `RoleGate` in
  `lib/flutter_flow/nav/role_guard.dart` — it waits for the Firestore role (10 s timeout), denied → `/`
  (splash routes the user to their own home). Not done in go_router `redirect`: the role loads after login.
- New routes must declare `requireAuth`/`allowedRoles`; the pinned table in
  `test/unit/flutter_flow/nav/nav_route_table_test.dart` must be updated with them.
