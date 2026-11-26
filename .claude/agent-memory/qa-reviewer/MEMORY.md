# qa-reviewer memory
Short, dated facts. Correct or delete wrong entries.

- 2026-11-26 Test suite is only the default `test/widget_test.dart`; there is no real coverage yet. Start with pure logic (custom_functions, custom_code actions, models).
- 2026-11-27 Baseline (Flutter 3.47.6): `flutter analyze` = 0 errors, 72 warnings (24 unnecessary_null_comparison, 24 dead_code, 8 unused_local_variable, rest minor), 6 infos. `flutter test` = 1 placeholder test passes. Changes must not add errors/warnings above this baseline.
- 2026-11-27 `flutter test` works; the test runner itself is fine. `MyApp` needs Firebase/Supabase/FFAppState initialised, so never pump `MyApp` directly in tests — fake those dependencies.
- 2026-11-26 Intentional behaviours that are not bugs: see `.claude/memory/decisions.md`.
