# iame-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (user-confirmed 2026-11-27)
- Organiser: **RA Motorsports**.
- **IAME Series India** (chship_id 7f5750bb-…). Event categories: IAME X30 MINI U10, IAME X30 MINI,
  IAME X30 JUNIOR, IAME X30 SENIOR. No rows in `championship_categories` (set per event).
- **IAME Winter Cup** — `race_championship` "IAME SERIES - WINTER 2026" (`org_code` IAMEWIN,
  chship_id 8907ce54-…). Categories: **Mini U10, Mini, Junior, Senior** (`category_type` karting).
- 2026-11-27 counts: 1 event each.

## App flow
- Event type `Karting_IAME` → IAME form. Branch in
  `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart` (~L555).
- Form: `lib/pages/user_pages/iame_pages/` — `iame_event_registration` (pick category) →
  `iame_registration` (full entry form, route `IameRegistrationWidget`) → `upload_document`.
- Category list: `event_categories` ordered by `category_order`; same duplicate-registration check as
  other families.
- Start numbers: `getcategorynumbersCall`, `getUniqueEntryNumberCall`; range `start_number_min/max`.
- Writes: `event_registrations` (insert). Storage: bucket `iame_bucket` (document upload). Uses
  `isUrlPDF` for previews (bug B1b pending in tasks.md).
- Scrutiny: karting → kart driver scrutiny + kart vehicle scrutiny + karting sealing (see `scrutineer`).

## Open
- Field matrix (S0): `field-matrix.md` not built yet.
