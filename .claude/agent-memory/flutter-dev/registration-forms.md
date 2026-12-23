---
name: registration-forms
description: Shared entry-form helpers, IAME form specifics, events list / Driver Home / register sheets (flutter-dev). JK and MECO have their own files.
metadata:
  type: project
---

See also [[jk-form]], [[meco-form]], [[upload-component]], [[form-feedback-wiring]].
Championship behaviour (fields, writes) is owned by the domain agents (`.claude/agent-memory/<championship>/`).

## Shared

- 2026-11-29 Shared entry-form helpers: `lib/pages/user_pages/registration_form_helpers.dart` (lock, refuse approved/rejected, `hasMatchId`, `lockedNumberOptions`, `jsonStringList`, `splitStoredPhone`, `normalizeControllerCase`, radio colours). `iame_form_helpers.dart` forwards/re-exports them (IAME tests import it). JK rules: `jk_pages/jk_form_helpers.dart`.
- 2026-12-22 Driver Home/Events: Home `driver_home_page/` (`/driver-home`, splash target for a Driver with a DOB), events stream `lib/backend/supabase/driver_events.dart`, codes `event_codes.dart` (`FFAppState.eventCodes`), button actions + form params `user_pages/event_actions.dart`, status/dates/order `event_display.dart`. Register sheets share `lib/components/register_sheet.dart`; each keeps its own `_register()`.
- 2026-12-05 Unknown event types → `kEntryFormUnknownMessage` (event_registration_guard.dart), shown from `event_actions.dart`.

## IAME (`iame_pages/iame_registration/iame_registration_widget.dart`, CRLF on 2026-12-23)

- 2026-11-29 (IA1) IAME form view-only lock: `locked = iameFormLocked(row?.status)` (`iame_form_helpers.dart`) defined once after the row in the FutureBuilder of `iame_registration_widget.dart`; TextFormFields get `readOnly: locked` (never `enabled: false`, it greys text), clear-X `suffixIcon: !locked && ...`, dropdowns `disabled: locked`, radios `onChanged: locked ? null : ...`.
- 2026-11-29 FlutterFlowDropDown shows blank/hint when controller value is not in `options` (`currentValue`). Number RPC `get_available_entry_numbers_string` can omit the driver's own saved number (rejected rows, list not loaded) → `iameLockedNumberOptions` adds it for display when locked.
- 2026-12-23 (UP1 I1) IAME payment proof on `AppFileUpload`; Remove state = model `paymentProofRemoved` (gate-only via `paymentProofStoredLink`, writes untouched). Pins: test/unit/pages/iame_upload_spot_test.dart.
- IAME `paid_at` / `tyre_PaymentTime` source date: see decisions.md 2026-12-07 (one combined payment, intended).
