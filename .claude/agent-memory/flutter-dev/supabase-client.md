---
name: supabase-client
description: Supabase client gotchas in the app: eqOrNull, querySingleRow vs queryRows, DateTime serialisation (B3), date columns, row getters (flutter-dev)
metadata:
  type: project
---

Schema knowledge is owned by `supabase-data`. Column-type map: `.claude/memory/b3-timestamp-plan.md`.

- 2026-11-29 `eqOrNull(col, null)` DROPS the filter (`lib/backend/supabase/database/table.dart:103`). In `update(matchingRows: eqOrNull('id', x))` a null x means no WHERE — always guard x != null before writes.
- 2026-11-29 `querySingleRow` swallows errors (prints, returns []); `queryRows` throws. `driver_scrutiny` / `kart_scrutiny_check` have UNIQUE registration_id (safe to batch by inFilter).
- 2026-12-06 Single-row reads that need an error state use `queryRows(limit: 1)` (querySingleRow swallows errors).
- 2026-12-07 (B3) Supabase DateTime writes, `lib/backend/supabase/database/row.dart`: `supaSerializeInstant` (UTC 'Z') for real instants in timestamptz; `supaSerializeDay` (UTC midnight of local calendar day) for date-only picks in timestamptz (paid_at, tyre_PaymentTime); `supaSerialize<DateTime>` (no offset) for wall-clock columns (dob, sealDate, date). Row classes (`EventRegistrationsRow({...}).paidAt`) are pure → test deserialise round trips without Supabase.
- 2026-12-07 (B3) Pins: test/unit/backend/supa_serialize_instant_test.dart.
- 2026-12-13 `EventRacesRow.raceType`/`raceName` getters use `!` — read nullable via `getField<String>('race_type')`. Supabase `date` columns parse to LOCAL midnight (`DateTime.tryParse('2026-12-12')`), so compare their y/m/d directly with an IST date.
- PostgREST caps a read at 1000 rows — page large reads (done in `tyre_lots_data.dart`).
