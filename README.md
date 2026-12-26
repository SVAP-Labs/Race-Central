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
| [Push notifications: go-live setup](docs/push-notifications-setup.md) | Step-by-step: secrets, service account, Edge Function deploy, SQL, Apple key, Xcode, testing |
| [Push notifications](docs/push-notifications.md) | Every notification the app sends: activity, recipients, wording, trigger point, status. Workflow diagram: [below](#push-notifications-workflow) |
| [Claude Code agents](#claude-code-agents) (below) and [agent map](docs/agents-map.html) | The AI agents used to develop the app, what each owns, and the guardrails |
| [iOS resubmission 1.0.4](docs/ios-resubmission-1.0.4.md) | Mac steps to build, test and resubmit the iPhone app after the 5.1.1(v) rejection (guest mode, no iOS push) |
| [Store: app review notes](docs/store/app-review-notes.md) | Notes for Play Store / App Store review |
| [Store: review demo setup](docs/store/review-demo-setup.md) | Demo account setup for store reviewers |
| [Store: privacy policy](docs/store/privacy-policy.md) | Privacy policy text |
| [CLAUDE.md](CLAUDE.md) | Project rules and context for development (stack, layout, routing, non-negotiable rules) |

`docs/agents-map.html` is a web page: GitHub shows its source, so download it or open it locally in a
browser to see the diagram.

## Stack

- **Flutter** (stable, 3.47.x), Dart `>=3.0.0 <4.0.0`, `go_router`, `provider`.
- **Firebase**: Auth (email/password + Google), Firestore (user profiles, roles, app version), Storage,
  Cloud Functions, Performance, Cloud Messaging (delivers push notifications to phones).
- **Supabase**: all event data (events, registrations, scrutiny, sealing, results, schedule, …), plus the
  push notification logic (device tokens, database triggers, Edge Functions).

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
| `supabase/functions/` | Supabase Edge Functions (`register-device`, `send-push`, `my-notifications`) for push notifications |
| `test/unit/` | Unit, widget and source-pin tests |
| `docs/` | Documentation (see above) |

## Push notifications workflow

Drivers get push notifications on Android and iPhone (web later). **What** is sent and **when** is listed in
[docs/push-notifications.md](docs/push-notifications.md). All logic lives in **Supabase**; Firebase only
delivers the message to the phone.

**🆕 = built, not live yet** (2026-12-25); everything in Supabase is live.

### 1. A driver's phone is registered

```mermaid
sequenceDiagram
    autonumber
    actor D as Driver
    participant App as Race Central app
    participant FB as Firebase Auth + Cloud Messaging
    participant RD as Edge Function<br/>register-device
    participant DB as Supabase table<br/>device_tokens (locked)

    D->>App: Opens Race Day / Events (first time)
    App->>D: "Get race updates" explanation → system permission prompt
    alt Allow
        D-->>App: Allow
    else Not now
        D-->>App: Not now
        Note over D,App: 🆕 Can turn it on later: Profile row,<br/>reminder after submitting an entry, Notice Board card
    end
    App->>FB: Get this phone's device token
    FB-->>App: token
    App->>RD: token + driver's Firebase login token
    RD->>RD: Verify Firebase login (Google keys)<br/>find app_users row by firebase_uid
    RD->>DB: Save token for this driver
    Note over App,DB: Logout / account delete → app calls register-device to remove the phone
```

### 2. Something happens → notification is saved and sent

```mermaid
flowchart TD
    subgraph WHO["Who does something"]
        ORG["Organiser web app<br/>posts a notice · approves an entry"]
        SCR["Scrutineer in this app<br/>saves vehicle / driver scrutiny"]
    end

    subgraph SB["Supabase"]
        T1[("event_noticeboard<br/>new row")]
        T2[("event_registrations<br/>status → approved")]
        T3[("kart_scrutiny_check · driver_scrutiny<br/>scrutineer save")]
        TRG{{"Database triggers<br/>(schema race_notify)<br/>decide N-01 … N-04"}}
        NET["pg_net<br/>async HTTPS call<br/>(save never waits)"]
        SP["Edge Function send-push<br/>checks secret · builds wording"]
        UN[("user_notifications<br/>one row per driver (locked)")]
        DT[("device_tokens<br/>drivers' phones")]
    end

    subgraph G["Google / Apple"]
        FCM["Firebase Cloud Messaging"]
        APNS["Apple Push (APNs)"]
    end

    ORG --> T1 & T2
    SCR --> T3
    T1 & T2 & T3 --> TRG
    TRG -->|"only on a real change"| NET
    NET --> SP
    SP -.->|"save first, then the push result"| UN
    SP -->|"look up phones"| DT
    SP -->|"one message per phone"| FCM
    FCM -->|Android| PHONE["📱 Driver's phone"]
    FCM --> APNS -->|iPhone| PHONE
    SP -.->|"dead phone → delete row"| DT
    PHONE -->|"tap"| SCREEN["App opens Race Day<br/>or the Noticeboard"]
```

| Notification | Trigger | Opens |
|---|---|---|
| N-01 New notice | New row in `event_noticeboard` → drivers with an approved entry | Noticeboard |
| N-02 Entry approved | `event_registrations.status` changes to `approved` | Race Day |
| N-03 Scrutiny OK | Scrutineer save sets `passed` on the vehicle / driver check | Race Day |
| N-04 Scrutineer remarks | Scrutineer save changes remarks while not OK | Race Day |

### 3. 🆕 The driver reads the list

Works with notifications off too, and is the history of what was sent. The table and
function are live (2026-12-25); the bell and list in the app are built for the version after 1.0.4.

```mermaid
sequenceDiagram
    autonumber
    actor D as Driver
    participant App as Race Central app<br/>(bell on Race Day)
    participant MN as Edge Function<br/>my-notifications
    participant DB as Supabase table<br/>user_notifications (locked)

    D->>App: Opens Race Day
    App->>MN: count + driver's Firebase login token
    MN->>MN: Verify Firebase login<br/>find app_users row by firebase_uid
    MN->>DB: This driver's unread messages, last 90 days
    MN-->>App: unread count
    App->>D: Bell with unread count
    D->>App: Taps the bell
    App->>MN: list (same login check)
    MN-->>App: messages, newest first
    D->>App: Taps a message (here or the push itself)
    App->>MN: mark_read
    MN->>DB: Set read_at
    App->>D: Opens Race Day or the Noticeboard
```

**Setup pieces:** trigger + table SQL in `supabase/proposed/2026-12-20_n1_push_notifications.sql` (applied by
hand), Edge Functions in `supabase/functions/`, app code in `lib/backend/push/push_notifications.dart`.
History table: `supabase/proposed/2026-12-25_n2_user_notifications.sql`; go-live order in
[docs/push-notifications.md](docs/push-notifications.md) section 3a.
Secrets (never in git): `RACE_NOTIFY_SECRET` (Edge Function + Supabase Vault) and `FCM_SERVICE_ACCOUNT`
(Google service account with only the Firebase Cloud Messaging role).

## Claude Code agents

Development is done with [Claude Code](https://claude.com/claude-code). The main session acts as the
**orchestrator**: for multi-step work run `/orchestrate <task>`. It splits the task, hands parts to the
agents below, and keeps the project memory current. Agent definitions are in [`.claude/agents/`](.claude/agents/).

![The agents in a race office: a robot carries a task around the track, from the owner to the championship reps, the garage, the test lab, back to the owner and into the records](docs/agents-office.svg)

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
