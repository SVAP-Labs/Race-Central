# Testing — who tests what (user decision 2026-11-27)

Reference for CLAUDE.md. Read before writing or running tests.

## Agents (`qa-reviewer`, builders): code-level tests only
- Unit tests (custom functions, custom actions, models, serialization), component/widget tests, and a few
  integration/system tests (`integration_test`, e.g. routing + guards, key flows), in `test/unit/`.
- Supabase and Firebase are **always faked/mocked** — agent tests never call Supabase or Firebase.
- Screens that call `XxxTable()` directly can't be faked cleanly; their widget/integration tests come after
  the repository layer (task S2). Until then, test logic, components and routing; source-pin tests
  (reading the screen file) are used to pin behaviour of such screens.
- Before changing behaviour-critical code, add tests that pin today's behaviour; the same tests must pass
  after the change.
- Run `dart format` only on files you changed (formatting untouched files breaks source-pin tests).
- Current test count and analyzer baseline: see the newest entry in `.claude/memory/project-log.md`.

- GitHub runs the same checks on every push (`.github/workflows/checks.yml`, Linux, Indian time): tests, code
  check (errors only), web build, notification rules. Changing the Flutter version? Change it there too.

## User: app testing in production
- There is no test copy of the database: every local run uses PROD Supabase + Firebase.
- The user tests the APK (emulator/phone) and the web build with the official test logins and the test
  event (task E5) — never with real drivers' registrations or live events.
- Agents don't hold or use these logins and never write to the DB.
