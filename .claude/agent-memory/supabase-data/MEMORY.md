# supabase-data memory
Short, dated facts. No personal data. Correct or delete wrong entries.

- 2026-11-26 Prod project `RaceControl_26` ref `rapbhkvgkjmcmlbamwlz`; `TestProject` (rhutwvdogekuzzwxwjyw) is INACTIVE/unused.
- 2026-11-26 Every RLS policy in public is `USING (true)`: 22 tables ALL for `public`, 21 tables ALL for `anon,authenticated`. Effectively no access control. Firebase Auth isn't bridged, so all app calls are `anon`.
- 2026-11-26 Largest tables (estimated rows): ks_karting_checks_data ~13.7k, race_results ~3.9k, tyre_lot_tyres ~3.1k, event_registrations ~840, kart_scrutiny_check ~820, driver_scrutiny ~790, tyre_lots ~750, race_incidents ~715, app_users ~360.
- 2026-11-26 SECURITY DEFINER RPCs callable by anon: check_duplicate_gear_serials, check_event_registration, get_allowed_cars_for_category, get_category_numbers, import_raceresults_fromcsv, prefill_vehicle_scrutiny_details, seed_race_results_on_approval.
- 2026-11-26 `view_pdf_entry_lists` is a SECURITY DEFINER view. `event_registrations_registered_at_backup` is a backup table (no policy).
- 2026-11-26 Shared with the separate organiser web app — schema changes affect it too.
- 2026-11-29 (user) `event_categories` behaviour flags: `lot_CompNumber` (number allocated by lot, driver
  doesn't pick), `noTeamName` (no team choice), `isTurboAllowed`, `hasRookieCategory`. Quoted camelCase
  column names. Join to events via `events.event_uid = event_categories.event_id`; events type column
  is `"eventType"`. `championship_categories` has snake_case copies (`lot_comp_number`, `has_rookie_category`).
- 2026-11-29 `kart_scrutiny_check` (shared by kart + JK vehicle forms; unique per registration_id; trigger `trg_prefill_vehicle_scrutiny_details` copies previous scrutiny's details incl. exhaust_*, spare_engine_*, seat* into new rows of same driver/championship/category). Proper-but-unused cols: `cc`, `minVehicleWeight` (numeric), `isTurbo` (all NULL). No turbo-seal/gearbox-seal/ECU/seatbelt-serial/swapped-engine columns exist.
- 2026-11-29 MISUSE (JK forms, VC1): CC -> `exhaust_Rotax_No` (text numeric), min weight -> `exhaust_org_seal` (numeric text), seat-belt serial -> `exhaust_serial_Num`, turbo switch -> `spare_engine_shared`, turbo seal -> `spare_engine_number`, gearbox seal -> `spare_engine_seal_number`, touring swapped engine / F4 FMSCI no -> `spare_engine_shared_with`, F4 ECU no -> `spare_engine_number`. `chassis_make` holds "<homologation no> <make model>" (PDF splits by regex). chk_17 = chk_transponder, chk_chain_guard etc. reused as generic slots. Affected rows: F4 95, onemake_4w 24, touring ~53 of 55; 2W none. Kart (Karting) uses exhaust_* correctly (MicroMAX/MiniMAX, 66 rows).
- 2026-11-29 `driver_scrutiny` 2W form writes standard text into both `*_standard` and `*_serial_number` (helmet, overalls, body_protection), gloves_standard<-shoes text; all 70 onemake_2w rows affected; real serials never stored. Adult/kart driver forms map correctly. event_registrations has `category` (text name) and `event_id`; join event_categories on (event_id, category_name) for category_type enum (f4, onemake_2w, onemake_4w, touring, ...).
