# scrutineer knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Scope (user decision 2026-11-27)
- Everything the scrutineer does lives in this app; nothing scrutineer-side goes to the organiser web app.
- Also owns the content spec of printable sheets → `printable-sheets.md`.
- Role value is `Scruitneer` (misspelt, persisted) — never change it.

## Screens (`lib/pages/scruitneer_pages/`)
- `scruitneer_landing` → open an event → `scruitny_pages/with_a_drop_page` (scrutiny hub, ~1.9k lines).
- Hub picks forms by `event_categories.category_type` (~L1078–1110):
  - `karting` → `KartDriverScrutinycheck` + `KartScrutinycheck` (MECO, IAME)
  - `f4` → `AdultDriverScrutinycheck` + `OpenWheelVehicleScrutiny` (JK)
  - `touring` → `AdultDriverScrutinycheck` + `TouringVehicleScrutiny` (JK)
  - `onemake_4w` → `AdultDriverScrutinycheck` + `Onemake4WScrutinyForm` (JK Levitas Cup)
  - `onemake_2w` → `TwoWheelDriverScrutinycheck` + `TwoWheelerScrutiny` (JK Royal Enfield)
  Forms live in `lib/pages/user_pages/01_vehicle_scrutiny_pages/` and `02_driver_scruitny_pages/`.
- Sealing: `sealing_pages/karting_sealing` (14.8k lines, task S6), `engine_seal_page`, re-seal and
  unsealed-component lists, signature component; `sealing_search`; `seal_summary_page`.
- Weighment: `weighment_print_sheet` → `actions.generateWeighmentSheet`.
- Writes: `driver_scrutiny` (update), `kart_scrutiny_check` (update), `event_registrations` (update, many
  status fields), `sealing` (insert/update). Also `engine_seals`, `tyre_lots`, `ks_karting_checks*`.

## Printable outputs (`lib/custom_code/actions/`)
- `generate_scrutiny_sheet_pdf.dart`, `generate_scrutiny_sheet_excel.dart` (called from the hub, ~L1771),
  `generate_weighment_sheet.dart`, `preview_button.dart` (picks columns by `category_type`: 2W / 4W /
  touring / F4; Rookie column when the category has rookies).
- Entry lists (`generate_full_event_entry_list`, `generate_team_wise_entry_list`) are only called from
  legacy organiser pages today.

## Open
- Printable sheet content: user will supply requirements (from 2026-11-28 onward).

## PG review facts (2026-11-29)
- Sealing screens (`sealing_search`, `karting_sealing`, `engine_seal_page`) are hidden on phone width (<479): they show `Window_small.png` "Sorry the window is Small". Sealing is tablet/desktop only today (not a user decision on record).
- Hub lists `somOK = true` (not `status='approved'`): DB 2026-11-29 has 84 approved+somOK false (excluded) and 2 pending_submission+somOK true (shown). Weighment sheet uses `status='approved'`. Hub statuses refetch only on setState, not on return from a form.
- Sealing DB: `sealing.unique_number` UNIQUE; enums `category_enum` Micro/Mini/Junior/Senior/All, `round_enum` R1-R6, `seal_type_enum` karting/engine/turbo/gearbox; `sealDate` is timestamp WITHOUT tz (local time written); `ks_karting_checks_data.sealing_id` FK ON DELETE CASCADE; `engine_seals` (UNIQUE event_id+seal_no) is not used by any app code. RPCs: `generate_unique_number` (FC/SC + count+1, counts deleted rows), `create_empty_ks_karting_checks_data`, `get_sealing_entries_per_team` (does not exclude `isDeleted`).
- Create-sealing only works for the first 2 codes of Firestore `racing_control_app_support.kartingEventsCode`; event/round/year/team lists come from that Firestore doc. Unique number of first entry is hard-coded `..._FC1`.
- Engine seal page validators are Rotax-specific ("Rotax Seal Number", "Meco Seal 1"); seal 2/3 mandatory (>=4 digits). Date picker cancel can write `sealDate` null.
- Scrutineer pages never use `showAppMessage` (0 uses); feedback is SnackBar with warning/secondary background or bare AlertDialog.
- `SealSummaryPageCopy` route is Sporting-only legacy (organiser) — ignore.
- SH2 verified 2026-11-29 (OK with notes): hub form routing/params identical for the 5 known types (helpers in `scrutiny_hub_helpers.dart`); unknown/null type now shows message, no form (old: kart form fallback). `event_categories.category_type` is a PG enum `eventCategoryType` (karting, onemake_2w, onemake_4w, f4, touring, rally, drag), nullable: case/space variants impossible, but 45 of 72 categories are NULL — all older events (MECO R1-R6 etc., IAME Series R5, JK/F4 festival events). Winter Cup R1 (ends 2026-12-20) = 4x karting, fine. Any pre-fix-up event with NULL type cannot open scrutiny forms from the hub any more (data fix needed by organiser/user if those events are reopened). `rally`/`drag` enum values have no form.
- H1 impact 2026-11-29: approved vs somOK differ only for "Meco Meritus Cup 2026 - Round 2" (41 approved, 0 somOK, past event, would become visible); all other events counts equal; Winter Cup has 8 regs, 0 approved.
- Kart form facts (2026-11-29, `kart_scrutinycheck_widget.dart`): ONE widget serves driver and scrutineer (role switch via `currentUserDocument?.role`). Scrutineer "Save Scrutiny Check" (L5674) writes kart_scrutiny_check (all chk_*, passed, remarks, scrutinised_at/by, scruitneerSign; exhaust_* only if category == 'MicroMAX'/'MiniMAX', exact strings) then event_registrations.kartOK, re-reads row, then isScrutineerOK = kartOK && driverOK. No try/catch, no busy guard, no `status` write. Driver Save Draft / Submit write kart details + isSubmited (then goNamed UserEventsList). "Scrutiny OK" switch is only shown when remarks non-empty (+ exhaust fields for Micro/Mini). kart_scrutiny_check chk_*/passed/isSubmited are NOT NULL default false, so `!` unwraps are safe for existing rows. Date field uses format "y-MMM-d h:MM a" (MM = month, not minutes). Only the 4 IAME Winter Cup categories (Mini U10, Mini, Junior, Senior) have category_type='karting'; Rotax MicroMAX/MiniMAX events have NULL type.
- Review results were returned to the orchestrator (not stored here); item IDs H/SS/KS/ES/SM/WS.

## PG review (8b) JK vehicle scrutiny forms, 2026-11-29
- Forms (`01_vehicle_scrutiny_pages/`) serve BOTH roles: driver = Save Draft + Submit (`isSubmited`), scrutineer = "Save Scrutiny Check". Params: kartScrutinyID, eventRegistrationID, driverScrutinyID, category, isTurboAllowed. Hub passes NO driverScrutinyID/ to 1M4W (with_a_drop_page_widget.dart ~L310), and `eqOrNull('id', null)` drops the filter, so 1M4W shows an arbitrary driver's signature; null kart/registration ids would load/update any row. 12 of 825 approved/pending registrations have null kartScrutiny_id and driverScrutiny_id.
- Scrutineer save writes `kart_scrutiny_check` (update by id) then `event_registrations.kartOK`, then `isScrutineerOK = kartOK && driverOK`. No try/catch, no busy guard, never touches `isSubmited`.
- Columns reused with other meaning (all JK forms): CC -> `exhaust_Rotax_No`, min weight -> `exhaust_org_seal`, seat-belt serial -> `exhaust_serial_Num`, turbo switch -> `spare_engine_shared`, "swapped engine" (IJTC) -> `spare_engine_shared_with`, F4 ECU no -> `spare_engine_number`. Real columns `cc`, `minVehicleWeight`, `isTurbo` exist but no form writes them. Checklist labels differ from column meaning (e.g. "Rear View Mirrors" -> `chk_chassis`); read and write are consistent. F4 has 16 checks (chk_18..22 untouched), touring + 1M4W 22 identical, 2W 22 own labels.
- 2W form shows but never saves ballast, turbo/gearbox seal, CC, min weight, seat-belt standard (7 `if (false)` hidden blocks; submit writes `spare_engine_number` from a hidden empty field).
- F4 + 1M4W overwrite make/CC/min weight on every open from RPC `get_allowed_cars_for_category(registration_id)` (first row `$[0]`, 650 ms delay hack; empty result writes the text "null"). Touring + 2W use Firestore `racing_control_app_support` dropdowns (`fmsciHomogatedVehicles`, `fmsciHomologated2WVehicles`).
- Touring turbo/CC change: `calculateMinimumWeight` can return null, form uses `psMinimumVehicleWeight!` (3 places) -> crash on empty CC.
- Check Date field uses format `y-MMM-d h:MM a` (MM = month, shows month as minutes) in all forms incl. kart; field is editable but ignored, saved `scrutinised_at` is local now without offset (B3).
- Hard-coded colours per form: only 3 real (0xFF529C6D passed card, 0x1A000000 shadow, Colors.white); rest are FlutterFlow boilerplate. No showAppMessage; raw SnackBars 5/4/4/2 (TC/F4/1M4W/2W) + 2 AlertDialogs each. Body does scroll (SingleChildScrollView + 100 px spacer).

## PG (8) verified 2026-11-29 (OK with notes)
- Kart: pure rules in `kart_scrutinycheck/kart_scrutiny_helpers.dart` (exhaust only for exact 'MicroMAX'/'MiniMAX', same as before; scrutineer save = kart row -> kartOK -> isScrutineerOK = kartOK && driverOK; `passed` seeded from row; scrutinised_at now UTC; try/catch + busy guard + showAppMessage). Gate for "Scrutiny OK" switch (remarks non-empty + exhaust fields) unchanged at ~L4940. Kart banner still says "Kart Checks Passed"; JK forms say "Vehicle Checks Passed".
- JK forms: shared `vehicle_scrutiny_helpers.dart` (id guard, seedScrutinyOk, prefillIfEmpty, 700 px cap `VehicleFormWidthCap`, themed dialogs). Hub route params in `vehicleScrutinyRouteParams` (scrutiny_hub_helpers.dart); every form gets driverScrutinyID. Check Date read-only in JK forms, format `h:mm`.

## PG (9) driver scrutiny forms review, 2026-11-29 (before fixes)
- 3 forms in `02_driver_scruitny_pages/` (adult = f4/touring/onemake_4w, kart, two_wheel) serve BOTH roles like the vehicle forms. Params driverScrutinyID/eventRegID/pCategory; hub target `_driverScrutinyTarget` uses `.withoutNulls`, so null id -> eqOrNull drops filter (any row read/updated). No licence/medical/expiry fields exist in these forms or in `driver_scrutiny`; only helmet/overalls/gloves/shoes/body-prot (+ adult socks/undergarments/balaclava) standard + serial, `isXChecked`, passed, remarks, scrutinised_at/by, driverSignature, isSubmited.
- `driver_scrutiny` columns `gloves_serial_number`, `shoes_serial_number` are never written by any form. `created_at` (NOT NULL default now) is overwritten with now on Submit in adult + 2W (not kart). `scrutinised_at` is timestamptz, written local-now (B3, UTC fix not yet applied here). `passed`, `isXChecked` are nullable (default false) but 0 nulls in 817 rows.
- 2W COLUMN MISUSE (all 3 writes: draft, submit, Save Approvals): helmet_serial_number <- helmet STANDARD text, overalls_serial_number <- overalls standard, body_protection_serial_number <- body-prot standard, gloves_standard <- SHOES text. The serial controllers are never written; 2W model has no validators (empty submit possible).
- Kart: driver write uses `psDriverAge` from Firestore DOB (null -> 0 -> U15 branch -> writes helmetStandardU15Value, may be null and wipe helmet), scrutineer write uses `appUserAge!.firstOrNull!.age!` (app_users.age nullable; async-loaded, crash if tapped early); display uses app_users.age.
- Adult scrutineer Save Approvals runs `actions.checkDuplicateGearSerials` (helmet, overalls, fhr serials); kart and 2W do not; no form checks it on driver Submit. Scrutineer save chain same as kart form: driver_scrutiny -> event_registrations.driverOK -> re-read -> isScrutineerOK = kartOK && driverOK; no try/catch, no busy guard. `passed` resets to false when remarks empty (switch not built), same K3 as kart.

## PG (9) driver scrutiny forms verified 2026-11-29 (OK with notes)
- Helpers: `02_driver_scruitny_pages/driver_scrutiny_helpers.dart` (+ `user_pages/scrutiny_form_helpers.dart`). Scrutineer "Save Approvals" now: `_beginSave` (busy + id guard) -> try { driver_scrutiny update (`driverScrutineerResultData`, scrutinised_at UTC) -> event_registrations.driverOK -> re-read -> isScrutineerOK = `driverScrutineerOk(kartOK, driverOK)` } catch -> "Could not save" message. Adult runs `checkDuplicateGearSerials` first; duplicate -> no write, two info dialogs ("Duplicate gear entry" + "Changes not saved"). OK-switch gate (5 gear checks, each box OR saved flag, + remarks) unchanged. `passed` seeded from row at load. 2W writes via `twoWheelGearData` (own columns). Kart helmet_standard uses app_users.age (`_kartDriverAge`, awaited at save time); unknown age -> normal-list value (can be null if only U15 value was chosen).

## Scrutiny form rules verified 2026-11-30 (OK with notes)
- Helpers in `user_pages/scrutiny_form_helpers.dart` (`scrutinyLockedForDriver`, `scrutineerSignatureMissingForApproval`, `showDriverScrutinyActions`, `ScrutinyCheckAllButton`). Check all is inside the existing `role == Scruitneer` blocks on all 8 forms; sets only the on-screen model values, written by the scrutineer's Save.
- Check all lists match the saved checks: kart 17 (`_kartChecks`), F4 16 (chk_transponder stays hard-coded false, chk_18..22 untouched), touring/1M4W/2W 22 (chk_1..17 + chk_18..22), driver forms 5 gear boxes. No check item is conditional (exhaust is not a check box; MicroMAX/MiniMAX rule only affects exhaust text fields). Other CheckboxListTiles (spare engine shared, ballast available) are not ticked.
- Signature required only when `passed == true` and neither drawn nor saved signature (vehicle forms only); un-approve never needs it. Old approved rows without signature: any re-save with Scrutiny OK still on is blocked until a signature is drawn (intended, C2c). Signature box is not behind the OK switch, so no deadlock.
- Driver lock = `!scrutineer && row.passed == true` as loaded; Save Draft/Submit hidden. Nothing outside the forms reads `isSubmited` (hub, sheets, lists), so approving before submit is safe. Lock is per row (kart_scrutiny_check vs driver_scrutiny separately).
- No `lib/custom_code` or `lib/backend` change today: PDF/Excel/weighment sheets unaffected.

## SC2 sheet spec 2026-11-30
- Spec for touring/F4/1M4W/2W scrutiny sheets is in `printable-sheets.md`. User rules for all sheets: Documentation OK always ticked, passed=true -> all items ticked, Chief Scrutineer/Technical Delegate blank.
- Touring sheet reads chk_* by column position, labels do not match the Touring form's items per column (only #21). Harmless while passed=true.
- F4/1M4W/2W forms' homologation/make is ONE field -> `chassis_make`; Touring has a second dropdown (swapped engine) -> `spare_engine_shared_with`. 1M4W turbo switch never persisted. 2W vehicle form saves only make, chassis, engine no, engine seal + chks (ballast box shown, not saved). 2W driver columns fixed (DS14).
- Excel action is a hard-coded A1:L49 grid, same mapping as the PDF; needs computed rows to support per-type layouts.

## TA1 tyre lots (2026-12-06)
- Spec in `tyre-lots-spec.md`. Live: only 4 MECO events (R3-R6) have lots; `tyre_lots.category` = exact `event_categories.category_name`/registration category text; `assigned_comp_no` = `entry_number::text` unpadded; lot numbers repeat across categories; Round 5 has 64 lots without tyre rows; Round 3 has NULL allocation tyres. `mobile_scanner 7.5.0` already in pubspec (unused). Landing card has Weighment + Scrutiny Check buttons (add Tyres there).

## UI feedback brief 2026-12-08 (tick on save, shake+scroll on refusal, SnackBar -> showAppMessage)
- Stay-on-page saves: scrutineer Save Scrutiny Check / Save Approvals, driver Save Draft (driver scrutiny + vehicle forms), karting_sealing 6 section saves ("Save Crank Case/Balance Shaft/Crank Shaft/Piston/Cylinder/Inlet System/Squish Gap", warning-coloured SnackBars). Navigate away: driver Submit (all forms -> UserEventsList), engine_seal_page Seal (goNamed karting_sealing), create/re-seal entry, Delete.
- Adult scrutineer Save Approvals with duplicate gear serials: no write, no success message, two dialogs, plain `return` -> tick must NOT show (adult_driver_scrutinycheck_widget.dart ~L3595-3611).
- Kart vehicle form saves are `_runBusy` helpers (`_saveScrutinyCheck` ~L246, `_saveDraft` ~L320, `_submitForScrutiny` ~L347); the other 4 vehicle forms + 3 driver forms use inline onPressed with `_beginSave`.
