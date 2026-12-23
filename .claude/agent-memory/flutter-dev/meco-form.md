---
name: meco-form
description: MECO registration form state helpers, write-map helpers, free fee, text case, phone split, dead blocks (flutter-dev)
metadata:
  type: project
---

File: `lib/pages/user_pages/meco_pages/meco_registration/meco_registration_widget.dart` (CRLF). `meco_form_helpers.dart` is LF (2026-12-23).
Feedback keys: [[form-feedback-wiring]].

- 2026-12-05 (PG 10) MECO form (`meco_registration_widget.dart`, CRLF, ~12.6k lines, not dart-formatted) + sheet (`event_registration_component`, CRLF): write maps in `meco_pages/meco_form_helpers.dart` (pinned in meco_form_helpers_test). State helpers: `_queryRegistrationRow` (no query without driver/event/category), `_refreshRegistrationRow`, `_canWrite([ids])`, `_save(() async {...})` (try/catch → message, returns bool), `_refuseEntry`, cached `_eventFuture/_categoriesFuture/_categoryFuture`, `_model.supportFuture`. `final locked` after the row in build.
- 2026-12-05 MECO emergency phone keeps the OLD split (`mecoStoredPhone`: first part / LAST part), not `splitStoredPhone` (differs for several '-'); switching needs a user OK.
- 2026-12-05 MECO dead `if (false)` blocks (MecoKartingSupport fee card, old fee radio) still contain inline queries; source tests strip them (`_live` in meco_form_rules_test).
- 2026-12-05 (PG 10 follow-up) MECO free fee (M9): `_freeEntryFee()/_freeTyreFee()` in the form State read `_model.loadedCategoryRow` (set by `_categoryFuture().then(_keepCategoryRows)`); null row = payment still required. Gates are `free == null && <old check>` / `free != null || <old check>`, amount `free ?? radio`.
- 2026-12-05 MECO M20: `MecoRegistrationModel.normalizeTextCase()` + `kMecoTextFieldCase` (helpers) — first statement of the 6 text-saving handlers; web formatters kept. `MecoRegistrationModel()` can be built in a unit test (no context) to test it.
