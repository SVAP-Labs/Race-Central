# Scrutiny flows — hub and forms
Facts checked against code 2026-12-23 unless dated otherwise.

## Screens and outputs
- `scruitneer_landing` → open an event → `scruitny_pages/with_a_drop_page` (scrutiny hub, ~1.9k lines).
- Hub routing by `event_categories.category_type` (helpers `driverScrutinyFormFor` / `vehicleScrutinyFormFor` /
  `vehicleScrutinyRouteParams` in `scrutiny_hub_helpers.dart`):
  - `karting` → `KartDriverScrutinycheck` + `KartScrutinycheck` (MECO, IAME)
  - `f4` → `AdultDriverScrutinycheck` + `OpenWheelVehicleScrutiny` (JK)
  - `touring` → `AdultDriverScrutinycheck` + `TouringVehicleScrutiny` (JK)
  - `onemake_4w` → `AdultDriverScrutinycheck` + `Onemake4WScrutinyForm` (JK Levitas Cup)
  - `onemake_2w` → `TwoWheelDriverScrutinycheck` + `TwoWheelerScrutiny` (JK Royal Enfield)
  Forms live in `lib/pages/user_pages/01_vehicle_scrutiny_pages/` and `02_driver_scruitny_pages/`.
- Weighment: `weighment_print_sheet` → `actions.generateWeighmentSheet`.
- `generate_scrutiny_sheet_pdf.dart`, `generate_scrutiny_sheet_excel.dart` (called from the hub, ~L1771),
  `generate_weighment_sheet.dart`, `preview_button.dart` (picks columns by `category_type`: 2W / 4W /
  touring / F4; Rookie column when the category has rookies).
- Entry lists (`generate_full_event_entry_list`, `generate_team_wise_entry_list`) are only called from
  legacy organiser pages today.
- Hub lists entries with `status='approved'` (`scrutiny_hub_data.dart`, SH2/H1); the weighment sheet uses the same.
  It reloads after returning from a form. PDF/Excel/weighment content: [printable-sheets.md](printable-sheets.md).

## Hub / category types (verified 2026-11-29)
- Unknown/null type shows a message, no form. `event_categories.category_type` is a PG enum `eventCategoryType` (karting, onemake_2w, onemake_4w, f4, touring, rally, drag), nullable: case/space variants impossible, but 45 of 72 categories are NULL — all older events (MECO R1-R6 etc., IAME Series R5, JK/F4 festival events). Winter Cup R1 (ends 2026-12-20) = 4x karting. Any pre-fix-up event with NULL type cannot open scrutiny forms from the hub (data fix needed by organiser/user if those events are reopened). `rally`/`drag` enum values have no form.
- Only the 4 IAME Winter Cup categories (Mini U10, Mini, Junior, Senior) had category_type='karting'; Rotax MicroMAX/MiniMAX events had NULL type.

## Vehicle forms (`01_vehicle_scrutiny_pages/`)
- One widget serves driver and scrutineer (role switch via `currentUserDocument?.role`): driver = Save Draft + Submit (`isSubmited`, then goNamed UserEventsList), scrutineer = "Save Scrutiny Check" (never touches `isSubmited`, no `status` write).
- Params: kartScrutinyID, eventRegistrationID, driverScrutinyID, category, isTurboAllowed; every form gets driverScrutinyID and refuses to load/save without a needed id. 12 of 825 approved/pending registrations had null kartScrutiny_id and driverScrutiny_id (2026-11-29).
- Scrutineer save writes `kart_scrutiny_check` (update by id: chk_*, passed, remarks, scrutinised_at/by, scruitneerSign) then `event_registrations.kartOK`; try/catch + busy guard + `showAppMessage`. Kart saves are `_runBusy` helpers (`_saveScrutinyCheck`, `_saveDraft`, `_submitForScrutiny`); the other 4 vehicle + 3 driver forms use inline onPressed with `_beginSave`.
- Kart: pure rules in `kart_scrutinycheck/kart_scrutiny_helpers.dart`; `exhaust_*` written only if category is exactly 'MicroMAX'/'MiniMAX'. kart_scrutiny_check chk_*/passed/isSubmited are NOT NULL default false. Kart banner says "Kart Checks Passed"; JK forms "Vehicle Checks Passed".
- "Scrutiny OK" switch is only shown when remarks non-empty (+ exhaust fields for Micro/Mini); `passed` is seeded from the row.
- JK forms: shared `vehicle_scrutiny_helpers.dart` (id guard, seedScrutinyOk, prefillIfEmpty, 700 px cap `VehicleFormWidthCap`, themed dialogs). Check Date read-only, format `y-MMM-d h:mm a`.
- F4 + 1M4W prefill make/CC/min weight (only into empty fields) from RPC `get_allowed_cars_for_category(registration_id)`. Touring + 2W use Firestore `racing_control_app_support` dropdowns (`fmsciHomogatedVehicles`, `fmsciHomologated2WVehicles`).

## Column meanings (JK forms; VC1 fix deferred)
- Columns reused with other meaning (all JK forms): CC -> `exhaust_Rotax_No`, min weight -> `exhaust_org_seal`, seat-belt serial -> `exhaust_serial_Num`, turbo switch -> `spare_engine_shared`, "swapped engine" (IJTC) -> `spare_engine_shared_with`, F4 ECU no -> `spare_engine_number`. Real columns `cc`, `minVehicleWeight`, `isTurbo` exist but no form writes them. Checklist labels differ from column meaning (e.g. "Rear View Mirrors" -> `chk_chassis`); read and write are consistent. F4 has 16 checks (chk_18..22 untouched), touring + 1M4W 22 identical, 2W 22 own labels.
- 2W vehicle form does not save ballast (box shown only); it has no turbo/gearbox seal, CC, min weight or seat-belt saves. 1M4W turbo switch is never saved (`spare_engine_shared=false`).

## Driver forms (`02_driver_scruitny_pages/`: adult = f4/touring/onemake_4w, kart, two_wheel)
- Serve both roles. Params driverScrutinyID/eventRegID/pCategory. No licence/medical/expiry fields in the forms or `driver_scrutiny`; only helmet/overalls/gloves/shoes/body-prot (+ adult socks/undergarments/balaclava) standard + serial, `isXChecked`, passed, remarks, scrutinised_at/by, driverSignature, isSubmited.
- `driver_scrutiny` columns `gloves_serial_number`, `shoes_serial_number` are never written by any form. `passed`, `isXChecked` are nullable (default false).
- Helpers: `driver_scrutiny_helpers.dart` (+ `user_pages/scrutiny_form_helpers.dart`). "Save Approvals": `_beginSave` (busy + id guard) -> try { driver_scrutiny update (`driverScrutineerResultData`, UTC) -> driverOK -> re-read -> isScrutineerOK = `driverScrutineerOk(kartOK, driverOK)` } catch -> "Could not save".
- Adult only: `checkDuplicateGearSerials` (helmet, overalls, fhr serials) runs first; duplicate -> no write, two info dialogs ("Duplicate gear entry" + "Changes not saved"), no success tick. Not added to kart/2W (user, DS13); no form checks it on driver Submit.
- OK-switch gate: 5 gear checks (each box OR saved flag) + remarks. `passed` seeded from row at load.
- 2W writes via `twoWheelGearData` (own columns; fixed DS14). 2W rows saved before 2026-11-29 hold serial = standard text and `gloves_standard` = shoes text.
- Kart helmet_standard uses app_users.age (`_kartDriverAge`, awaited at save time); unknown age -> normal-list value (can be null if only the U15 value was chosen).

## Form rules (verified 2026-11-30)
- Helpers in `user_pages/scrutiny_form_helpers.dart` (`scrutinyLockedForDriver`, `scrutineerSignatureMissingForApproval`, `showDriverScrutinyActions`, `ScrutinyCheckAllButton`). Check all is inside the existing `role == Scruitneer` blocks on all 8 forms; sets only the on-screen model values, written by the scrutineer's Save.
- Check all lists match the saved checks: kart 17 (`_kartChecks`), F4 16 (chk_transponder stays hard-coded false, chk_18..22 untouched), touring/1M4W/2W 22 (chk_1..17 + chk_18..22), driver forms 5 gear boxes. No check item is conditional (exhaust is not a check box; MicroMAX/MiniMAX rule only affects exhaust text fields). Other CheckboxListTiles (spare engine shared, ballast available) are not ticked.
- Signature required only when `passed == true` and neither drawn nor saved signature (vehicle forms only); un-approve never needs it. Old approved rows without signature: any re-save with Scrutiny OK still on is blocked until a signature is drawn (intended, C2c). Signature box is not behind the OK switch, so no deadlock.
- Driver lock = `!scrutineer && row.passed == true` as loaded; Save Draft/Submit hidden. Nothing outside the forms reads `isSubmited` (hub, sheets, lists), so approving before submit is safe. Lock is per row (kart_scrutiny_check vs driver_scrutiny separately).

## Save feedback (2026-12-08)
- Tick on stay-on-page saves (scrutineer Save Scrutiny Check / Save Approvals, driver Save Draft, sealing section saves); shake + scroll on refusal (`lib/flutter_flow/app_form_feedback.dart`). Navigating saves (driver Submit, engine seal "Seal", create/re-seal entry, Delete) leave the page. A refused save must not show the tick.
