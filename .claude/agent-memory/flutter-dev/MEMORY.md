# flutter-dev memory

Index + facts needed on almost every task. Detail lives in the topic files below. Short, dated facts;
correct or delete wrong entries. Keep this file under ~6 KB: add new detail to a topic file, not here.

Project basics (layout, routes, roles, startup order, rules) are in CLAUDE.md and `.claude/docs/*.md`;
UI tokens in `.claude/memory/design-system.md`; confirmed behaviours in `.claude/memory/decisions.md`;
current test count + analyzer baseline in the newest `.claude/memory/project-log.md` entry.

## Every-task facts

- Big FlutterFlow files (forms, hub, auth) are mixed CRLF/LF and not dart-formatted: check line endings with
  Python before any scripted edit; never `git stash` (use `git show HEAD:path`). → [[editing-big-files]]
- `lib/custom_code/**` is excluded from analysis — compile-check custom actions via a test import.
- `eqOrNull('id', null)` drops the WHERE: guard ids before every `update`. `querySingleRow` swallows errors. → [[supabase-client]]
- Timestamps: `supaSerializeInstant` (instants), `supaSerializeDay` (date-only picks in timestamptz), `supaSerialize<DateTime>` (wall-clock columns). → [[supabase-client]]
- Web Back never completes a `push` future: don't `await context.pushNamed` to reload. → [[navigation-routing]]
- New/changed route → update the pinned table AND `routes.length` in nav_route_table_test. → [[navigation-routing]]
- Messages in a bottom sheet need the sheet's own ScaffoldMessenger + a context below it. → [[scrutiny-forms]]
- FFButtonWidget already guards double taps with a spinner; `showLoadingIndicator: false` for dialog-opening buttons. → [[widget-and-test-gotchas]]
- Read-only form fields: `readOnly:` (never `enabled: false`, it greys text); keep brand colours on disabled radios/checkboxes. → [[registration-forms]], [[widget-and-test-gotchas]]
- Shared helpers to reuse first: `registration_form_helpers.dart`, `scrutiny_form_helpers.dart`, `profile_form_helpers.dart`, `AppFileUpload`, `signatureAfterSheet`.

## Topic files

- [navigation-routing.md](navigation-routing.md) — RoleGate, route-table test, auth stream, split `.routeName` call sites, web Back
- [registration-forms.md](registration-forms.md) — shared entry-form helpers, IAME form, Driver Home / events / register sheets
- [jk-form.md](jk-form.md) — JK form pages, state helpers, team mapping, step header, uploads
- [meco-form.md](meco-form.md) — MECO state helpers, write maps, free fee, text case, phone split
- [scrutiny-forms.md](scrutiny-forms.md) — hub, kart/vehicle/driver forms, locks, signatures, scrutinised_at, weighment, engine seal
- [form_feedback.md](form_feedback.md) — per-form save ticks / shake keys + gotchas (vehicle, driver, IAME, JK, MECO, sealing)
- [auth-profile.md](auth-profile.md) — role writes, profile load pattern, DOB helpers, account delete, Firestore user keys
- [upload-component.md](upload-component.md) — AppFileUpload (UP1) files, pins, switched spots; picker-cancel rule
- [supabase-client.md](supabase-client.md) — eqOrNull, querySingleRow, B3 DateTime serialisation, date columns
- [features.md](features.md) — event info pages, tyre lots, race history, custom functions, removed weight check
- [editing-big-files.md](editing-big-files.md) — line endings per file, scripted-edit tooling, git/sed/regex traps
- [widget-and-test-gotchas.md](widget-and-test-gotchas.md) — FF widget quirks, FutureBuilder, widget-test setup
