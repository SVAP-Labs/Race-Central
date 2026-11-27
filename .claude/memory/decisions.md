# Confirmed decisions

Only things the user has confirmed. Newest first. Format: date — decision — why.

- 2026-11-27 — Domain representative agents, one per championship family (a family shares one entry
  form): `meco-championship`, `iame-championship`, `jk-championship`, plus `scrutineer`. They advise and
  verify, they don't write app code. RPPL not onboarded — on hold, no agent.
- 2026-11-27 — MECO Meritus Cup categories: MicroMAX, MiniMAX, OK-Junior, SeniorMAX. Rotax (RMC):
  MicroMAX, MiniMAX, JuniorMAX, SeniorMAX. IAME categories in the DB are correct. Messy DB data
  (legacy names, typos, missing `category_type`) is known and accepted — don't clean up unless asked.
- 2026-11-27 — All scrutineer work stays in this app; nothing scrutineer-side in the organiser web app.
  The `scrutineer` agent also owns the printable scrutiny sheet content (user supplies details).
- 2026-11-27 — Weight check screen (`lib/weight_check/`) is not used; delete it.
- 2026-11-27 — Edit-profile back arrow must not send Scrutineers to the Driver events list — bug, fix it.

- 2026-11-27 — Testing split: qa-reviewer writes unit, component and a few integration/system tests
  with Supabase/Firebase faked (no agent testing against Supabase for now). The user does APK/web app
  testing with official test logins.

- 2026-11-27 — Public routes (no login): login, create account, forgot password, terms. Everything
  else requires auth. — D1.
- 2026-11-27 — Restructure step by step, carefully. — D2.
- 2026-11-27 — Keep a separate registration form per championship (IAME, JK, MECO…): each needs
  different data (racing collects much more than karting). Share sections, not one merged form.
- 2026-11-27 — No dark mode; light theme only. — Races are run in daytime. — D4.
- 2026-11-27 — No separate test database (no Supabase Pro). Manual testing runs against production,
  using dedicated test accounts and a test event only. — D6.
- 2026-11-27 — Set up a local test ("sim") environment for quick testing (tasks E1, E2, E5–E7).

- 2026-11-27 — `migration_to_flutter` is the working branch; `flutterflow` only receives FlutterFlow exports.
- 2026-11-27 — User reviews and commits changes themselves; agents don't commit unless asked.
- 2026-11-27 — Supabase table security (RLS / auth bridge) is deferred; don't work on it until asked.
- 2026-11-27 — Organiser-era pages (SOM/Sporting, admin) are legacy and will be deleted later.
- 2026-11-27 — iOS: develop on Windows, user builds/signs on their Mac in Xcode.
- 2026-11-27 — Added a `ui-designer` agent: uniform, high-polish UI within the existing brand colours.

- 2026-11-26 — Leave FlutterFlow fully; Claude Code owns the code. User may still ask to cherry-pick
  specific commits from the `flutterflow` export branch. — Migration to hand-maintained Flutter.
- 2026-11-26 — Generated code may be refactored, properly, without changing core functionality, and
  without changing colours/visual look (no monochrome). — Protect the existing UX.
- 2026-11-26 — App is for Drivers and Scrutineers only; organiser features live in a separate
  organiser web app that shares the Supabase DB. — Scope.
- 2026-11-26 — Supabase prod is read-only for agents; there is no dev project; all changes are
  proposed as SQL for the user to apply. — Only one (production) database.
- 2026-11-26 — Agent memory lives in the repo under `.claude/`. — Versioned, travels with code.
- 2026-11-26 — Web hosting after the FlutterFlow URL: not decided yet.
- ~~2026-11-11 — Edit-profile always writes `role: Driver`. Intentional.~~ Superseded 2026-11-27: a
  profile save must keep the user's existing role (Scrutineer stays Scrutineer); Driver only for users
  without a role (new signups). Note: the `role: Driver` write is in the first-time Create Profile form
  (`lib/authentication/edit_profile_auth_2/`, used by `auth_2_create_profile`), not the Edit Profile page.
- 2026-11-11 — Delete Account removes the Firebase Auth user (and Firestore user doc) but keeps the
  Supabase `app_users` row. Intentional: organisers need participant data. If anything, suggest
  soft-delete/anonymisation, never row deletion.
