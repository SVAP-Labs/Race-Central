# VC1 — scrutiny column misuse (analysis 2026-11-29, supabase-data; no code/DB changed)

## kart_scrutiny_check — JK vehicle forms (touring, F4, Levitas = onemake_4w, RE = onemake_2w)
Existing but never written: `cc` numeric, `minVehicleWeight` numeric, `isTurbo` boolean (all NULL).

| UI field | Written to today | Proper column |
|---|---|---|
| Cubic Capacity (TC, F4, Levitas) | exhaust_Rotax_No | cc (exists) |
| Min weight ("840 Kg") | exhaust_org_seal | minVehicleWeight (exists) |
| Seat belt serial no | exhaust_serial_Num | NEW seat_belt_serial_number |
| Turbo switch (TC) / Levitas "Turbo equipped" | spare_engine_shared (TC) / hard-coded false (Levitas: choice never saved) | isTurbo (exists) |
| Turbo/Restrictor Seal No (TC, Levitas) | spare_engine_number | NEW turbo_seal_number |
| F4 Engine ECU Number | spare_engine_number | NEW ecu_number |
| Gear Box Seal No (TC, F4, Levitas) | spare_engine_seal_number | NEW gearbox_seal_number |
| TC Swapped Engine | spare_engine_shared_with | NEW swapped_engine |
| F4 FMSCI Homologation No | spare_engine_shared_with | NEW homologation_no |
| TC / Levitas homologation + make/model | chassis_make ("<no> <make model>", PDF regex splits) | chassis_make = make/model + homologation_no |
| Chassis/engine/seal/ballast/seat fields, OK/remarks/sign/date | correct columns | — |

Kart form: correct (spare_engine_* = real spare engine; exhaust_* = real Rotax MicroMAX/MiniMAX exhaust).
2W vehicle form writes only make/chassis/engine/seal + chk_*.

Checklists: chk_* columns are positional slots (F4 items 1–16; TC/Levitas/2W 1–22 incl. chk_18..22).
Labels don't match column names (e.g. 2W "Lever Protector" → chk_chassis, TC "Rear View Mirrors" →
chk_chassis). PDF/Excel read them by position → consistent; recommended: document only (no rename).

Rows to move (Racing only): f4 95, onemake_4w 24, touring 55 (~172). All CC / min-weight text parses
as numbers. 12 touring rows have spare_engine_shared=true (probably turbo — confirm). Levitas turbo
can't be recovered (never saved). Karting rows: never touch.

Readers: generate_scrutiny_sheet_pdf.dart + _excel.dart (all misused columns, chassis_make regex,
chk by position); the forms; DB trigger `trg_prefill_vehicle_scrutiny_details` →
`prefill_vehicle_scrutiny_details` (SECURITY DEFINER) copies old columns from the driver's previous
scrutiny — new columns must be added there. Organiser web app may read the 6 misused columns +
chk_transponder by name — don't drop/repurpose without asking.

## driver_scrutiny — 2W driver form (DS14)
| UI field | Written to today | Fix |
|---|---|---|
| Helmet standard | helmet_standard AND helmet_serial_number | standard only |
| Overalls standard | overalls_standard AND overalls_serial_number | standard only |
| FHR / body protection standard | body_protection_standard AND _serial_number | standard only |
| Shoes standard | shoes_standard AND gloves_standard | shoes only |
| Helmet / overalls / FHR serial, gloves standard | NOT SAVED | → their own columns |
No schema change needed. Adult + kart driver forms are correct. All 70 onemake_2w rows affected (3
submitted). Old rows can't be repaired (serials never stored); optional cleanup = NULL the serial
where it equals the standard, gloves_standard where it equals shoes (backup table first).

## Proposed plan (needs user approval)
a. SQL proposal: add 6 new columns + extend prefill function.
b. App writes proper columns AND old ones (transition) + d. PDF/Excel/forms read new column, fall back
   to old when NULL — one app release.
c. Backfill SQL for Racing rows only (backup table, forward + rollback), user applies.
e. Verify counts. f. After the organiser app is updated: stop dual write; never drop exhaust_*/spare_*.
2W driver fix (DS14) is app-only and can go first.
