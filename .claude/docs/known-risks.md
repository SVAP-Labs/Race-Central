# Known risks and open decisions

Reference for CLAUDE.md. Read before touching Supabase security, RPCs or app-wide UI.

## Supabase security (verified 2026-11-26)
- **RLS is effectively off:** every policy is `USING (true)` for `anon`/`public`, so anyone with the anon
  key (shipped in the web bundle) can read/write every table, incl. `app_users` and
  `registration_payments`. Root cause: Firebase Auth is not bridged to Supabase. A real fix needs Supabase
  third-party auth (Firebase JWT) + per-role policies, coordinated with the organiser web app.
  **Deferred by the user (2026-11-27): don't work on Supabase table security until asked.** Don't make it
  worse either (no new open tables/RPCs).
- Security advisor: `view_pdf_entry_lists` is SECURITY DEFINER; 7 SECURITY DEFINER RPCs executable by
  `anon`; 26 functions with mutable `search_path`; 4 tables with RLS but no policy (`cars`,
  `race_control`, `stewards_cases`, `event_registrations_registered_at_backup`).

## Code health
- DB-heavy screens have no widget tests until the repository layer exists (task S2).
- UI inconsistency: hard-coded colours remain in many older UI files (count and plan in
  `.claude/memory/design-system.md`, task U2).

## Open decisions
- Web hosting after leaving the FlutterFlow URL (undecided).
- Long-term split of Firestore vs Supabase data.
