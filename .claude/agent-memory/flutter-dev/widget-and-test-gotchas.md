---
name: widget-and-test-gotchas
description: FlutterFlow widget quirks (dropdown, radio, button, dialog, FutureBuilder) and widget-test setup gotchas (flutter-dev)
metadata:
  type: project
---

## FlutterFlow / Material widgets

- 2026-11-29 Disabled Material Radio/Checkbox ignore `activeColor` (grey). Keep brand colours: Checkbox `fillColor` resolver; radios via `keepRadioColoursWhenLocked` (radioTheme fillColor, only when locked). FlutterFlowIconButton with null onPressed keeps its colours (icon has explicit colour).
- FlutterFlowDropDown: blank when the value is not in `options`; never swap its FormFieldController after first build — see [[registration-forms]] (IAME) and [[jk-form]] (team).
- 2026-11-29 FutureBuilder keeps old `snapshot.data` while a new future waits (hasData stays true) — check `connectionState == done` before one-time init from the data.
- 2026-11-29 FFButtonWidget already ignores taps + shows a spinner while its async onPressed runs (`showLoadingIndicator` default true); an awaited `pushNamed` keeps that spinner until return.
- 2026-12-06 AlertDialog sizes by intrinsic width → FFButtonWidget (LayoutBuilder) inside it throws; use `Dialog` + ConstrainedBox. FFButtonWidget spins while an async onPressed awaits a dialog → `showLoadingIndicator: false` for dialog-opening buttons (else pumpAndSettle times out too).

## Analysis and tests

- 2026-11-29 `lib/custom_code/**` is excluded in analysis_options — analyze does NOT report errors there; compile-check custom actions via a test import.
- 2026-11-29 Widget test of a page with `context.watch<FFAppState>()`: `FFAppState.reset()` + `ChangeNotifierProvider<FFAppState>.value(value: FFAppState())`; a `create:` provider disposes the singleton for the next test.
- 2026-12-06 Page tests can inject state via the model: `Provider<XModel>.value(value: model..store = fake)` because `createModel` reads `context.read<T?>()` first (done in tyre_lots_page_test).
- 2026-12-23 Widget tests that trigger `showAppMessage`: pump ~7 s at the end (SnackBar 5 s timer) or "Timer still pending" fails the test.
