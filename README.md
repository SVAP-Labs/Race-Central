# Race Central

Motorsport event app for **drivers** and **scrutineers**: karting, two-wheeler, touring, open-wheel and
one-make series. Built with Flutter (originally in FlutterFlow) for **Web, Android and iOS**.

- **Drivers** register for events (IAME, JK, MECO and generic flows), fill driver and vehicle scrutiny
  details, and follow Race Day, noticeboard, entry lists, results, live timing and streaming.
- **Scrutineers** run scrutiny: driver and vehicle checks, engine sealing, seal summary, weighment, and
  printable scrutiny sheets (PDF/Excel).

Organiser features live in a separate organiser web app that shares the same database.

## Documentation

| Document | What it covers |
|---|---|
| [Push notifications](docs/push-notifications.md) | Every notification the app sends: activity, recipients, wording, trigger point, status |
| [Claude Code agents](#claude-code-agents) (below) and [agent map](docs/agents-map.html) | The AI agents used to develop the app, what each owns, and the guardrails |
| [Store: app review notes](docs/store/app-review-notes.md) | Notes for Play Store / App Store review |
| [Store: review demo setup](docs/store/review-demo-setup.md) | Demo account setup for store reviewers |
| [Store: privacy policy](docs/store/privacy-policy.md) | Privacy policy text |
| [CLAUDE.md](CLAUDE.md) | Project rules and context for development (stack, layout, routing, non-negotiable rules) |

`docs/agents-map.html` is a web page: GitHub shows its source, so download it or open it locally in a
browser to see the diagram.

## Stack

- **Flutter** (stable, 3.47.x), Dart `>=3.0.0 <4.0.0`, `go_router`, `provider`.
- **Firebase**: Auth (email/password + Google), Firestore (user profiles, roles, app version), Storage,
  Cloud Functions, Performance, Cloud Messaging (push notifications, in progress).
- **Supabase**: all event data (events, registrations, scrutiny, sealing, results, schedule, …).

## Getting started

```bash
flutter pub get
flutter analyze
flutter test              # code-level tests only; no real Firebase/Supabase calls
flutter run -d chrome
```

Builds:

```bash
flutter build web
flutter build apk         # or: flutter build appbundle
```

**iOS** is built on a Mac (branch `migration_to_flutter`):

```bash
git pull
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace   # the workspace, not .xcodeproj; sign and archive in Xcode
```

Keep the same Flutter version on every machine.

> Local runs use the **production** backends. Test only with the official test logins and the test event,
> never with real drivers' registrations or live events.

## Project layout

| Path | What |
|---|---|
| `lib/main.dart` | Start-up: Firebase → Supabase → app state |
| `lib/flutter_flow/` | Theme, shared widgets, routes (`nav/nav.dart`) and role guard |
| `lib/auth/`, `lib/authentication/` | Login, account and profile screens |
| `lib/pages/user_pages/` | Driver screens (incl. IAME, JK, MECO forms and scrutiny forms) |
| `lib/pages/scruitneer_pages/` | Scrutineer screens (scrutiny, sealing, seal summary, weighment) |
| `lib/components/` | Shared UI components (messages, empty states, badges, offline bar, …) |
| `lib/custom_code/` | Hand-written actions (PDF/Excel sheets, entry lists, app update) and widgets |
| `lib/backend/` | Supabase tables, Firestore schema, API calls |
| `firebase/` | Firestore/Storage rules, indexes, Cloud Functions |
| `supabase/proposed/` | Proposed database changes (forward + rollback SQL), applied manually |
| `test/unit/` | Unit, widget and source-pin tests |
| `docs/` | Documentation (see above) |

## Claude Code agents

Development is done with [Claude Code](https://claude.com/claude-code). The main session acts as the
**orchestrator**: for multi-step work run `/orchestrate <task>`. It splits the task, hands parts to the
agents below, and keeps the project memory current. Agent definitions are in [`.claude/agents/`](.claude/agents/).

**Builders** (change the code):

| Agent | Owns | Model |
|---|---|---|
| `ui-designer` | Look and feel: theme tokens, shared components, layout polish, responsive, accessibility, [design system](.claude/memory/design-system.md) | Sonnet |
| `flutter-dev` | Behaviour: features, navigation, state, data binding, custom code, refactoring generated code | Opus |
| `supabase-data` | Schema knowledge, queries, Dart table classes; proposes (never applies) migrations and security changes | Sonnet |
| `release-platform` | Builds, platform config, Firebase, hosting and store deployment, FlutterFlow cherry-picks | Sonnet |
| `qa-reviewer` | Tests, review of every code change, regression and 3-platform checks | Opus |

**Domain representatives** (advise and verify; never edit app code):

| Agent | Represents | Event type → entry form |
|---|---|---|
| `meco-championship` | MECO Motorsports: MECO Meritus Cup, Rotax / Indian National Karting Championship | `Karting` → `meco_pages` |
| `iame-championship` | RA Motorsports: IAME Series India, IAME Winter Cup | `Karting_IAME` → `iame_pages` |
| `jk-championship` | JK Tyre Motorsports: Indian National Car Racing Championship (F4, touring, Levitas Cup, Royal Enfield 2W), JK Tyre Racing Festival | `Racing` → `jk_pages` |
| `scrutineer` | The scrutineer user across all championships: scrutiny, sealing, seal summary, weighment, printable sheet content | — |

**Guardrails for every agent:**
- The production database is **read-only** for agents. Any database change is written as SQL in
  `supabase/proposed/` and applied by a person.
- Nothing is deployed to Firebase without the user's confirmation.
- Refactors keep behaviour the same; the brand colours (gold + blue) stay.
- Code must compile for web, Android and iOS.
- Agents never commit unless asked.

**Project memory** (committed, read before starting work):

| File | Purpose |
|---|---|
| [`.claude/memory/tasks.md`](.claude/memory/tasks.md) | Task list and status: read first when resuming |
| [`.claude/memory/decisions.md`](.claude/memory/decisions.md) | Confirmed decisions and intentional behaviours |
| [`.claude/memory/project-log.md`](.claude/memory/project-log.md) | Dated log of what changed and why |
| [`.claude/memory/design-system.md`](.claude/memory/design-system.md) | UI tokens, components and patterns |
| `.claude/agent-memory/<agent>/` | Each agent's own knowledge (field matrices, form flows, sheet specs) |

## Branches

- `migration_to_flutter`: working branch; all development happens here.
- `flutterflow`: old FlutterFlow export branch, being retired.
