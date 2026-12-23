# Sealing
Parked by the user (decisions.md 2026-11-29, task SL1). Review items SS1–SS11, KS1–KS14, ES1–ES9, SM1–SM6:
`.claude/memory/archive/project-log-2026-11-26_to_2026-12-10.md` (2026-11-29).

## Screens
- Sealing: `sealing_pages/karting_sealing` (14.8k lines, task S6), `engine_seal_page`, re-seal and
  unsealed-component lists, signature component; `sealing_search`; `seal_summary_page`.
- Sealing screens (`sealing_search`, `karting_sealing`, `engine_seal_page`) are hidden on phone width (<479): they show `Window_small.png` "Sorry the window is Small". Sealing is tablet/desktop only today (not a user decision on record).
- Messages: `karting_sealing` and the create component use `showAppMessage`; 6 section saves ("Save Crank Case/Balance Shaft/Crank Shaft/Piston/Cylinder/Inlet System/Squish Gap").
- `SealSummaryPageCopy` route is Sporting-only legacy (organiser) — ignore.

## Data (2026-11-29)
- Sealing DB: `sealing.unique_number` UNIQUE; enums `category_enum` Micro/Mini/Junior/Senior/All, `round_enum` R1-R6, `seal_type_enum` karting/engine/turbo/gearbox; `sealDate` is timestamp WITHOUT tz (local time written); `ks_karting_checks_data.sealing_id` FK ON DELETE CASCADE; `engine_seals` (UNIQUE event_id+seal_no) is not used by any app code. RPCs: `generate_unique_number` (FC/SC + count+1, counts deleted rows), `create_empty_ks_karting_checks_data`, `get_sealing_entries_per_team` (does not exclude `isDeleted`).
- Create-sealing only works for the first 2 codes of Firestore `racing_control_app_support.kartingEventsCode`; event/round/year/team lists come from that Firestore doc. Unique number of first entry is hard-coded `..._FC1`.
- Engine seal page validators are Rotax-specific ("Rotax Seal Number", "Meco Seal 1"); seal 2/3 mandatory (>=4 digits). Date picker cancel can write `sealDate` null.
- `created_at` on create/re-seal is written as UTC (`supaSerializeInstant`); `sealDate` stays local (`supaSerialize`).
