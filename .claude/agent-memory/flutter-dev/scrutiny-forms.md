---
name: scrutiny-forms
description: Scrutiny hub, kart/vehicle/driver scrutiny forms (helpers, locks, signatures, timestamps), weighment sheet and engine seal notes (flutter-dev)
metadata:
  type: project
---

Feedback keys: [[form-feedback-wiring]]. Line endings: [[editing-big-files]]. Sheet content spec is owned by the
`scrutineer` agent (`.claude/agent-memory/scrutineer/`).

## Shared forms and hub

- 2026-11-27 Scrutiny forms under `lib/pages/user_pages/0*_*` are shared: Drivers open them from user_home_page, Scrutineers from with_a_drop_page; they branch on `currentUserDocument?.role` internally.
- 2026-11-27 Shared scrutiny forms (`user_pages/0*`): the post-submit `goNamed(UserEventsListPage)` sits in the non-Scrutineer branch (vehicle forms: `if role==Scruitneer {...} else {...}`; driver forms: inside `if role==Driver`). Scrutineers never hit it.
- 2026-11-29 (C7) Scrutiny-form choice (user_home_page, with_a_drop_page) and JK Preview read `event_categories.category_type` (event_id + category_name); those model fields are now `List<EventCategoriesRow>?`.
- 2026-11-29 (SH2) Scrutiny hub (`with_a_drop_page`): list + card texts load via `ScrutinyHubLoader` (`scrutiny_hub_data.dart`, cached per `ScrutinyHubFilter`, `refresh()` keeps old list on failure); type→form rules + batching helpers in `scrutiny_hub_helpers.dart`. Hub + weighment widgets are CRLF, not dart-formatted.
- 2026-11-29 Hub vehicle-form route params come from `vehicleScrutinyRouteParams` (scrutiny_hub_helpers.dart); every form gets driverScrutinyID.
- Hub → form launch and web Back: see [[navigation-routing]] (`HubFormLauncher`).

## Helper files

- 2026-11-29 (PG 9) Generic scrutiny-form helpers live in `lib/pages/user_pages/scrutiny_form_helpers.dart` (seedScrutinyOk, signatureAfterSheet, kScrutinyCheckDateFormat, ScrutinyFormWidthCap/scrutinyFormWidth, ScrutinyMessagePage(title:), showScrutinyConfirm/InfoDialog, signature builders). `vehicle_scrutiny_helpers.dart` forwards the old `Vehicle*` names (typedefs + wrappers).
- 2026-11-29 (PG 8b) JK vehicle forms (touring/F4/1M4W/2W, LF, not dart-formatted) share `01_vehicle_scrutiny_pages/vehicle_scrutiny_helpers.dart` (id guard, seedScrutinyOk, allowed-car prefill, signatureAfterSheet, themed confirm/info dialogs, VehicleFormWidthCap/vehicleFormWidth, signature image builders). Each State has `_idsOk`, cached `_kartRow()/_registration()/_driverScrutiny()/_appUser()`, `_beginSave` + `_saving`, `_reloadRows()` after a save.
- 2026-11-29 (PG 8a) Kart form (`kart_scrutinycheck`, CRLF) has its OWN `kart_scrutiny_helpers.dart` (ids, MicroMAX/MiniMAX exhaust rule, signature keep, exact write maps `kartDriverDraftData/kartDriverSubmitData/kartScrutineerData`, pinned in test/unit/pages/kart_scrutiny_helpers_test.dart) — not yet merged with vehicle_scrutiny_helpers.dart. State: `_queryKartRow` (seeds scrutinyOKValue), `_refreshKartRow`, `_runBusy`, `_canWrite`, `_messageScaffold`.
- 2026-11-29 (PG 9) Driver forms (`02_driver_scruitny_pages/{adult,kart,two_wheel}_driver_scrutinycheck`, CRLF, not dart-formatted) share `driver_scrutiny_helpers.dart` (ids, driverScrutineerResultData = scrutineer result keys with UTC scrutinised_at, driverScrutineerOk, adultMissingStandards, kart U15 rule, twoWheelGearData). State: `_idsOk`, `_driverScrutinyRows()` (empty reload keeps last row), `_registration(regId)`, `_appUser(driverId)`, `_beginSave`/`_saving`, `_reloadRows()`.

## Rules, locks, signatures

- 2026-11-30 (scrutiny rules) Shared in `scrutiny_form_helpers.dart`: `scrutinyLockedForDriver` (C4, non-scrutineer + saved row passed), `showDriverScrutinyActions` (isSubmited==false && !locked), `scrutineerSignatureMissingForApproval` (C2c), widgets `ScrutinyCheckAllButton` / `ScrutinyApprovedNotice`. vehicle_scrutiny_helpers re-exports them via its `show` list (add new names there).
- 2026-11-30 Each of the 8 scrutiny forms defines `final driverLocked` right after the row/seed in build(); driver widgets get `readOnly: driverLocked`, dropdowns `disabled: driverLocked`, suffix clear-X `!driverLocked && ...`, checkbox/switch/clear handlers `if (driverLocked) return`. Source checks: test/unit/pages/scrutiny_form_rules_test.dart.
- 2026-11-30 Signature columns: vehicle forms draw the SCRUTINEER signature into `kart_scrutiny_check.scruitneerSign` (scrutineer-only section) and only DISPLAY `driver_scrutiny.driverSignature`. Driver forms have ONE pad, labelled "DRIVER SIGNATURE", scrutineer-only, saved to `driver_scrutiny.driverSignature` by Save Approvals — no scrutineer-signature column on driver_scrutiny. C2c gate is on the 5 vehicle forms only (user deciding on driver forms).
- 2026-11-29 Kart driver U15 helmet rule: age = `app_users.age` via row.registrationId → registration.driverId (same cached futures as the screen, `_kartDriverAge`); null age → normal list + normal value. Firestore DOB age (psDriverAge) no longer used.
- 2026-11-30 Gotcha: a range-based scripted guard on `onTap: () async {` also hit the AppBar back arrow (inside build) — exclude `context.safePop()` handlers. In 1M4W, `row!.isSubmited!` in a readOnly promotes the row to non-null for later code: keep it first (`row!.isSubmited! || driverLocked`) and use `.` not `?.` after it.
- 2026-12-09 Touring Submit checks `makeModelValue` (Make/Model dropdown) but its message says "Choose FMSCI Homologation Number" — pre-existing mismatch, left as is.
- 2W driver Submit has no standards check (DS20 dropped): see decisions.md.

## Timestamps

- 2026-11-29 `kart_scrutiny_check.scrutinised_at` is only read by the forms' "Check Date" field (sheets read scrutinised_by only); new writes are UTC, rows written before PG 8b show 5h30 late.
- 2026-11-29 `scrutinised_at` (kart_scrutiny_check, driver_scrutiny) is timestamptz (PostgREST returns `+00:00`); row getters `toLocal()` on read.

## Weighment and sealing

- 2026-12-06 (WS4) Weighment sheet min-weight rules live in `lib/custom_code/weighment_sheet_helpers.dart` (`kMinWeightOnScrutinyFormTypes` f4/touring/onemake_4w, `formatMinWeight`, `minWeightForEntry`, `pageMinWeight`); tests in test/unit/custom_code/weighment_sheet_helpers_test.dart. Action file is CRLF. When VC1 moves min weight to `minVehicleWeight`, change the column read in generate_weighment_sheet.dart.
- 2026-11-29 Messages inside a modal bottom sheet: wrap the sheet in its own `ScaffoldMessenger` + `Scaffold`, else `showAppMessage` shows behind the sheet (done in weighment_print_sheet).
- 2026-11-29 (SH2/B1) In a sheet with its own ScaffoldMessenger, call showAppMessage with a context BELOW it (GlobalKey on the inner Scaffold), not the State's context.
- 2026-12-07 Engine seal page (`sealing_pages/engine_seal_page`) is CRLF; imports `signatureAfterSheet` from user_pages/scrutiny_form_helpers.dart. Pre-existing warning at ~line 2985 (unnecessary_null_comparison) is part of the analyzer baseline.
