# Race Central — project context

Motorsport event app (karting, two-wheeler, touring, open-wheel, one-make series) for **Web, Android,
iOS**. Built in FlutterFlow, now developed directly in Flutter. Two users: **Driver** (registers, scrutiny
details, event info) and **Scrutineer** (scrutiny, sealing, weighment, sheets). Event data in Supabase,
auth/profile in Firebase. Organisers use a separate web app that shares the Supabase DB.

## Reference (read the one your task needs — not loaded automatically)
| File | Read when |
|---|---|
| [.claude/docs/architecture.md](.claude/docs/architecture.md) | users/roles, stack, folder layout, routing & role guards |
| [.claude/docs/testing.md](.claude/docs/testing.md) | writing or running tests; what the user tests |
| [.claude/docs/consolidation-rules.md](.claude/docs/consolidation-rules.md) | sharing code between championship forms / scrutiny variants |
| [.claude/docs/branches-and-releases.md](.claude/docs/branches-and-releases.md) | releases, `main`, cherry-picks, iOS builds on the Mac |
| [.claude/docs/known-risks.md](.claude/docs/known-risks.md) | Supabase security, open decisions |
| [.claude/docs/agents.md](.claude/docs/agents.md) | delegating, orchestration, championship representatives |
| [.claude/memory/design-system.md](.claude/memory/design-system.md) | any UI work |

## Non-negotiable rules
1. **Keep the brand, raise the polish.** Keep the colours (gold + blue), never monochrome/grey. Use
   `FlutterFlowTheme` tokens and shared components (`design-system.md`); no new hard-coded colours or
   ad-hoc text styles. Light theme only. Palette/font changes or whole-screen redesigns need user approval.
2. **Refactors keep behaviour the same.** Core flows (registration, scrutiny, sealing, weighment, results,
   auth/routing) change only when the user asks.
3. **Supabase prod is read-only for agents.** Schema reads and `SELECT` only; no personal row data unless
   the task needs it. DDL/DML/RLS/function changes are written as SQL in `supabase/proposed/` (forward +
   rollback) and applied only by the user; check impact on the organiser web app. Supabase table security
   (RLS) is deferred — don't work on it until asked, don't make it worse.
4. **Roles and profiles:** a profile save never changes an existing role; new signups get `Driver`. Edit
   Profile (`auth_2_edit_profile`) writes no role; Create Profile (`edit_profile_auth_2`) writes the existing
   role, Driver only if none. **Intentional:** account delete keeps the Supabase `app_users` row. Never
   "fix" the stored spelling `Scruitneer`.
5. **All three platforms.** Code compiles for web, Android and iOS — guard web-only/IO-only APIs (`kIsWeb`,
   conditional imports).
6. Don't edit Firebase/Google config (`google-services.json`, `firebase_config.dart`, iOS plist) or signing
   setup without asking. Never commit secrets or keystores. Ask before any Firebase deploy.
7. **No test database.** Local runs use PROD. Agents never write to the DB and never test against
   Supabase/Firebase (fakes only); the user tests with the official test logins and the test event.
8. **Legacy organiser code** (`lib/pages/s_o_m_pages/`, `lib/pages/admin_pages/`, `UserRole.Sporting`):
   don't extend, polish, refactor or delete it until the user schedules that.
9. **Git:** work on `migration_to_flutter`; store builds only from `main`. Don't commit or push unless the
   user asks.

## Commands
```
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
flutter build web
flutter build apk            # / appbundle
```

## Memory (in repo, committed)
- `.claude/memory/tasks.md` — **open tasks: read first when resuming; keep statuses current.**
- `.claude/memory/decisions.md` — confirmed user decisions and intentional behaviours (by topic).
- `.claude/memory/project-log.md` — recent dated log (newest first); older entries in `.claude/memory/archive/`.
- `.claude/agent-memory/<agent>/MEMORY.md` — each agent's short index of learned facts (+ topic files).

Read the relevant memory before starting; update it when you learn something durable. Store facts, not
narration; absolute dates; correct or delete entries that turn out wrong. Keep master files short and put
detail in linked topic files. Never store secrets or personal user data.
