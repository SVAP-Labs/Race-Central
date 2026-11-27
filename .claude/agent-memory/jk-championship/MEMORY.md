# jk-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (2026-11-27)
- Organiser: **JK Tyre Motorsports**.
- **JK Tyre FMSCI Indian National Car Racing Championship** (`org_code` CTRJKT, chship_id bf493747-…,
  4 events). Categories by `category_type`:
  - `f4`: Formula 4 Indian, Formula LGB F4, Formula LGB F4 Rookie (stored as "LBG" — known typo),
    F1300 Novice Cup
  - `touring`: Indian Super Touring Cars (ISTC), Indian Touring Cars (ITC), Indian Junior Touring Cars
    (IJTC), Super Stock
  - `onemake_4w`: JK Tyre Levitas Cup – Gentleman / Rookie / Media
  - `onemake_2w`: RE Amateurs, RE Professionals (Royal Enfield — two-wheelers)
- **JK Tyre Racing Festival** (`org_code` JKTRF, chship_id dbb4020b-…, 1 event): Indian Formula 4,
  LGB Formula 4, IRL (no `category_type` set).
- Some event-level categories lack `category_type` — known, accepted messy data, but `category_type`
  drives which scrutiny form opens, so flag it when a change depends on it.
- Not this family: RPPL "Indian Racing Festival" — organiser not onboarded, on hold (user 2026-11-27).

## App flow
- Event type `Racing` → JK form. Branch in
  `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart` (~L637).
- Form: `lib/pages/user_pages/jk_pages/` — `j_k_registration_component` (pick category) →
  `j_k_registration` (full form, route `JKRegistrationWidget`). Sections depend on `category_type`
  (~L1363, e.g. `touring`).
- Extra vs. karting: teams (`championship_teams`), rookie (`isRookie`, `hasRookieCategory`), ID proof
  image upload, driver profile details.
- Start numbers: `getcategorynumbersCall`, `getUniqueEntryNumberCall`; range `start_number_min/max`.
- Writes: `event_registrations` (insert), `app_users` (update). Storage: bucket `jk_bucket`.
- Related config tables: `championship_category_cars` (allowed cars per category, RPC
  `get_allowed_cars_for_category`), `isTurboAllowed`, `driver_sharing`, `fuel_fee`.
- Scrutiny by type: f4 → open-wheel vehicle + adult driver; touring → touring vehicle + adult driver;
  onemake_4w → one-make 4W form + adult driver; onemake_2w → two-wheeler vehicle + two-wheel driver
  (see `scrutineer`).

## Open
- Field matrix (S0): `field-matrix.md` not built yet (per category type).
