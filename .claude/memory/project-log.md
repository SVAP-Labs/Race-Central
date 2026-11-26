# Project log

Newest first. Each entry: date, what changed, why, files, follow-ups.

## 2026-11-27 — Decisions D1/D2/D4, test environment tasks
- Recorded decisions; reworked S3–S5 to "shared sections, separate championship forms"; added S0
  field matrix and Consolidation rules in CLAUDE.md.
- Checked local toolchain; added E1–E7 (test environment) to tasks.md. Found that local runs hit PROD.
- D6 decided: test in production with test accounts/event; E3/E4 deferred; CLAUDE.md rule 7 updated.

## 2026-11-27 — Routing + structure assessment, task list
- Assessment only, no code changed. Findings: go_router 12.1.3 is already the router (no migration
  needed, upgrade later); ~16 app routes lack `requireAuth` and there's no role guard; 168k lines of Dart,
  four 10–15k-line page files; registration and scrutiny pages are 55–80% duplicated; 163 direct Supabase
  table calls from 44 widget files; no tests.
- Created `.claude/memory/tasks.md` (task list); wired into CLAUDE.md and /orchestrate.
- Waiting on user decisions D1–D5.

## 2026-11-27 — UI agent, .gitignore, decisions
- Added `ui-designer` agent and `.claude/memory/design-system.md` (current tokens + known UI debt).
- Added standard Flutter `.gitignore` (no tracked files became ignored).
- Recorded: working branch, Mac/Xcode iOS workflow, Supabase security deferred, legacy pages to delete later.
- Follow-ups: first design-system pass (spacing/radii/components, needs user approval); decide web hosting.

## 2026-11-26 — Claude Code setup
- Added `CLAUDE.md`, agents (`flutter-dev`, `supabase-data`, `qa-reviewer`, `release-platform`),
  `/orchestrate` skill, repo memory, and `.claude/settings.json` (blocks mutating Supabase tools).
- Supabase audit (read-only): all RLS policies are `USING (true)` for anon/public; security advisor
  issues recorded in CLAUDE.md "Known risks".
- Follow-ups: Firebase→Supabase auth bridge + real RLS (deferred, see 2026-11-27).
