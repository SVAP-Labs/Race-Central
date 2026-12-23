# Superseded decisions (archive)

Moved verbatim from `decisions.md` on 2026-12-23. Each entry says what replaced it.

- 2026-11-11 — Delete Account removes the Firebase Auth user (and Firestore user doc) but keeps the
  Supabase `app_users` row. Intentional: organisers need participant data. If anything, suggest
  soft-delete/anonymisation, never row deletion.
  ↳ Superseded by 2026-11-29 "Account delete = delete the Firebase login only" (Auth, roles, routing & profile in `../decisions.md`), which keeps the Firestore `users` document too. Still valid from this entry: keep the Supabase `app_users` row; if anything, suggest soft-delete/anonymisation, never row deletion.
