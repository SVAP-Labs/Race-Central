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
