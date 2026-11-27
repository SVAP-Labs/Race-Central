# meco-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (user-confirmed 2026-11-27)
- Organiser: **MECO Motorsports**. Season order: MECO Meritus Cup first, then the Rotax championship.
- **MECO Meritus Cup** (`race_championship.chship_id` d3ec62d9-…, no `org_code`). Categories:
  **MicroMAX, MiniMAX, OK-Junior, SeniorMAX**. No rows in `championship_categories`; categories are set
  per event in `event_categories`. Older events still show legacy names (Micro, Mini, Junior, Senior,
  MicroMax, MiniMax, SeniorMax) — known, accepted messy data.
- **Rotax – Indian National Karting Championship** (`org_code` RMC, chship_id f3d812a3-…). Categories:
  **MicroMAX, MiniMAX, JuniorMAX, SeniorMAX** (`category_type` karting).
- 2026-11-27 counts: Meritus 4 events, RMC 6 events.

## App flow
- Event type `Karting` → MECO form. Branch in
  `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart` (~L594).
- Form: `lib/pages/user_pages/meco_pages/` — `event_registration_component` (bottom sheet: pick category)
  → `meco_registration` (full entry form, route `MecoRegistrationWidget`).
- Category list: `event_categories` for the event, ordered by `category_order`. Duplicate check: "You have
  already Registered for this category in the selected event."
- Start numbers: RPC/API `getcategorynumbersCall`, `getUniqueEntryNumberCall`; range from
  `start_number_min/max` of the category. Number-preference text differs for OK-Junior vs
  Micro/Mini/Senior (hard-coded strings in the form).
- Writes: `event_registrations` (insert), `app_users` (update). No storage upload.
- Scrutiny: karting → kart driver scrutiny + kart vehicle scrutiny + karting sealing (see `scrutineer`).

## Open
- Field matrix (S0): `field-matrix.md` not built yet.
