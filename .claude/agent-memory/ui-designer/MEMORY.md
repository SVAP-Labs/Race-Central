# ui-designer memory
Short, dated facts. Correct or delete wrong entries.

- 2026-11-27 Theme: `lib/flutter_flow/flutter_flow_theme.dart` — abstract `FlutterFlowTheme` + `LightModeTheme` only; `main.dart` uses `ThemeMode.system`.
- 2026-11-27 User wants a uniform, "super cool" UI while keeping the existing brand colours (no monochrome).
- 2026-11-27 Main uniformity debt: ~510 hard-coded colours in ~50 UI files; see `.claude/memory/design-system.md`.
- 2026-12-08 Motion system in `lib/flutter_flow/app_motion.dart` (see design-system.md "Motion"). Page transition is set via ThemeData.pageTransitionsTheme, not nav.dart (CustomTransitionPage would lose iOS swipe-back). flutter_animate in tests: `Animate` leaves a pending timer, so `pump(Duration)` before ending a test.
- 2026-12-05 Bulk edits of 12k-line generated forms: use a Python script (anaconda python at `C:\Users\saivi\anaconda3\python`, `-I`), balanced-paren block walker, CRLF -> LF -> CRLF. Write script files with the Write tool (bash heredocs/sed eat backslashes). Regexes must allow whitespace inside `of(\s*context\s*)`: dart format splits it over lines. Font-override removal rule + proof in the 2026-12-05 MECO project-log entry; MECO keeps 61 bold/w600 overrides (weight differs from base).
