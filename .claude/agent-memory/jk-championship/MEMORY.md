# jk-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (2026-11-27)
- Organiser: **JK Tyre Motorsports**.
- **JK Tyre FMSCI Indian National Car Racing Championship** (`org_code` CTRJKT, chship_id bf493747-…,
  4 events). Categories by `category_type`:
  - `f4`: Formula 4 Indian, Formula LGB F4, "Formula LBG F4 ROOKIE" (LBG typo, accepted), F1300 Novice Cup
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
- Writes: `event_registrations` (insert + per-page updates), `app_users` (update), Firestore `users` (update).
  Storage: insurance PDF → Supabase `jk_bucket/05_insurance_pdfs/`; ID proof → **Firebase Storage**
  `users/{uid}/uploads/` (not jk_bucket) (verified 2026-11-27).
- Form reads `event_categories.category_type`; Preview action and driver scrutiny-form choice read
  `championship_categories.category_type` — they differ where event-level type is null (2026-11-27).
- 5 pages: Basic → Number → Address/Emergency/Profile → Team (skipped for onemake_*) → Insurance/Submit.
- `get_allowed_cars_for_category`, `driver_sharing`, `fuel_fee`, turbo: NOT used by the entry form; allowed cars
  only in open-wheel + one-make 4W vehicle scrutiny forms (2026-11-27).
- Scrutiny by type: f4 → open-wheel vehicle + adult driver; touring → touring vehicle + adult driver;
  onemake_4w → one-make 4W form + adult driver; onemake_2w → two-wheeler vehicle + two-wheel driver
  (see `scrutineer`).

## User answers (2026-11-27)
- Number rule: round 1 lists full range, no reservation (organiser assigns); round 2+ offers driver's round-1
  number by user id, others pick from min–max. Unchosen options stored as `'-'` (intentional).
- `event_categories.category_type` is the correct source. Team only for `f4`/`touring`, asked on a later page
  (intentional). Rookie = driver's choice. RE flow stays. ID proof stays in Firebase Storage (migrate later).
- Ignore "F4 & RE GT Cup Round 1" (not run on platform). JK Tyre Racing Festival is race-control-only
  (onboarding), so missing number ranges/scrutiny config there is expected.

## Open
- Field matrix (S0): `field-matrix.md` drafted 2026-11-27 from 0b4ee9a (58 rows) — awaiting user sign-off;
  9 open questions in its §9 (category_type source, team enforcement, 2W licence/number, ID proof storage, …).
