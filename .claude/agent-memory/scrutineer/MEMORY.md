# scrutineer knowledge
Index + what nearly every task needs. Detail is in the topic files; read the one the task touches.
Short, dated facts. No personal data. Correct or delete wrong entries.

## Topic files
- [scrutiny-flows.md](scrutiny-flows.md) — hub, vehicle + driver forms (kart, JK), save chain, lock/approve rules, columns
- [sealing.md](sealing.md) — sealing screens, DB enums/RPCs, create/engine-seal quirks (parked, task SL1)
- [printable-sheets.md](printable-sheets.md) — scrutiny PDF/Excel + weighment sheet content spec (owned here)
- [tyre-lots-spec.md](tyre-lots-spec.md) — TA1 tyre lots: spec, live data facts, built status, open notes
- Outside this folder: `.claude/memory/decisions.md` (user rules), `.claude/memory/vc1-column-map.md` (column misuse fix plan)

## Scope (user decision 2026-11-27)
- Everything the scrutineer does lives in this app; nothing scrutineer-side goes to the organiser web app.
- Also owns the content spec of printable sheets → `printable-sheets.md`.
- Role value is `Scruitneer` (misspelt, persisted) — never change it.

## Flows to guard (`lib/pages/scruitneer_pages/`)
- `scruitneer_landing` → open an event → `scruitny_pages/with_a_drop_page` (scrutiny hub; entries `status='approved'`).
- Form by `event_categories.category_type`: `karting` (MECO, IAME), `f4`, `touring`, `onemake_4w`, `onemake_2w` (JK);
  NULL/unknown → message, no form. Scrutiny forms are shared with the driver (`lib/pages/user_pages/0[12]_*`).
- Sealing (`sealing_pages/`, `sealing_search`, `seal_summary_page`), weighment (`weighment_print_sheet`), tyres (`tyre_lots_page`).

## Key writes
- Writes: `driver_scrutiny` (update), `kart_scrutiny_check` (update), `event_registrations` (update, many
  status fields), `sealing` (insert/update). Also `tyre_lots` / `tyre_lot_tyres`, `ks_karting_checks*` (`engine_seals` is not used).
- Scrutineer save chain: vehicle or driver row (`scrutinised_at` UTC) → `event_registrations.kartOK` / `driverOK` →
  re-read → `isScrutineerOK = kartOK && driverOK`.

## Top quirks
- `kart_scrutiny_check` columns are reused with other meanings on JK forms (CC -> `exhaust_Rotax_No`, min weight ->
  `exhaust_org_seal`; full list in scrutiny-flows.md; fix deferred, VC1).
- `eqOrNull('id', null)` drops the filter: a query/update without an id hits any row.
- 45 of 72 categories had NULL `category_type` (2026-11-29, older events): no scrutiny form from the hub.
- Sealing screens are hidden on phone width (<479).
