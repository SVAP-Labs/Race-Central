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
- Review results were returned to the orchestrator (not stored here); item IDs H/SS/KS/ES/SM/WS.
