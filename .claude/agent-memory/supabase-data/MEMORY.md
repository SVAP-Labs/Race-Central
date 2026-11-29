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
