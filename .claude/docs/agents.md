# Agents and orchestration

Reference for CLAUDE.md. Read when planning multi-step work or delegating.

The **main Claude Code session is the master orchestrator** (sub-agents can't start other agents). For
multi-step work, run `/orchestrate <task>` (`.claude/skills/orchestrate/SKILL.md`); small single-area
tasks can be done directly. Agent definitions: `.claude/agents/<agent>.md`.

Picture of the team: `docs/agents-office.svg` (shown in the README). After adding, renaming or removing an
agent, update `tool/draw_agents_office.py` and run it.

## Builders and reviewers
| Agent | Owns |
|---|---|
| `ui-designer` | look & feel: theme/tokens, shared components, layout polish, responsive, accessibility, `design-system.md` |
| `flutter-dev` | behaviour: features, navigation, state, data binding, custom code, refactoring generated code |
| `supabase-data` | schema knowledge, queries, Dart table classes, RLS/migration proposals |
| `qa-reviewer` | tests, review of every code change, regression + 3-platform checks (always last) |
| `release-platform` | builds, platform config, Firebase, hosting/store deployment, FlutterFlow cherry-picks |

## Domain representatives
Advise + verify, never edit app code; one per championship family, because a family shares one entry form.
Ask the affected one(s) for a brief **before** a change and a verdict **after** it. A change to shared
code affects every family — consult all affected representatives.

| Agent | Represents | Event type → form |
|---|---|---|
| `meco-championship` | MECO Motorsports: MECO Meritus Cup, Rotax / Indian National Karting Championship (RMC) | `Karting` → `meco_pages` |
| `iame-championship` | RA Motorsports: IAME Series India, IAME Winter Cup | `Karting_IAME` → `iame_pages` |
| `jk-championship` | JK Tyre Motorsports: Indian National Car Racing Championship (F4, touring, Levitas Cup, Royal Enfield 2W), JK Tyre Racing Festival | `Racing` → `jk_pages` |
| `scrutineer` | Scrutineer user, all championships: scrutiny, sealing, seal summary, weighment, **printable sheet content spec** | — |

Their knowledge lives in `.claude/agent-memory/<agent>/` (categories, form flow, writes, field matrix,
sheet spec). RPPL (Indian Racing Festival) is not onboarded — no agent until the user says so.

## Briefing agents
Agents start without the conversation. Every brief contains: goal, exact files/tables, the CLAUDE.md
rules that apply, what earlier steps produced, and what to return. Verify a representative's claims
against the code before passing them on.
