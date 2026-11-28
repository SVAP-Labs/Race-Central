# Race Central design system

Owned by `ui-designer`. Every agent that touches UI follows this. Source of truth for values is
`lib/flutter_flow/flutter_flow_theme.dart`; this file explains how to use them.

## Colour tokens (as of 2026-11-26, light theme only)
Access via `FlutterFlowTheme.of(context).<token>`. Don't hard-code colours.

| Token | Value | Use |
|---|---|---|
| primary | `#FFD700` gold | brand accent, primary actions |
| tertiary | `#0A47A2` blue | brand secondary, headers/links |
| accent1 | `#0052CC` blue | highlights |
| accent4 | `#FF8A00` orange | attention accents |
| secondary | `#F2F4F7` | subtle fills |
| alternate | `#E0E3E7` | borders, dividers |
| primaryText | `#000000` | main text |
| secondaryText | `#333333` | supporting text |
| primaryBackground | `#F1F4F8` | page background |
| secondaryBackground | `#FFFFFF` | cards, sheets |
| accent2 / accent3 | `#8E8E93` / `#1C1C1E` | muted / dark surfaces |
| success / warning / error / info | `#4CAF50` / `#FFAB00` / `#D50000` / `#F2F4F7` | status |

Note: text on gold `primary` must be dark (`primaryText`) — white on `#FFD700` fails contrast.

## Typography
Inter Tight for display/headline styles, via theme text styles (`displayLarge` … `bodySmall`).
Use the theme styles with `.override(...)`, not new `TextStyle`s.

## Known inconsistencies (to fix gradually)
- ~510 hard-coded `Color(0x…)` literals across pages/components (~50 files).
- Light theme only, by decision (2026-11-27): no dark mode. `main.dart` has no `darkTheme`, so the app
  always renders light.
- Shared components are few (`lib/components/`: error, empty-state, weight row); screens copy-paste UI.

## Feedback messages (2026-11-28)
- Short feedback (errors, success, info): `showAppMessage(context, text, type: AppMessageType.error|success|info)`
  from `lib/components/app_message.dart` — floating rounded card, icon, accent from `error`/`success`/
  `tertiary`. Don't add new plain-text `SnackBar(content: Text(...))`.
- Form field errors: `Form` + validators; `errorStyle` = `bodySmall` in theme `error`, `errorMaxLines: 2`.
- Text links on white ("Create Account", "Forgot password?") use `tertiary` blue, w600 — not gold (low
  contrast). Checkbox tick on gold uses `primaryText`.
- Messages are plain, polite sentences ("Please enter …"), no "Error:" prefix, no raw backend text.

## Shared components (2026-11-28)
- `AppEmptyState(icon, title, message)` — every empty list; text card with brand icon badge, no images.
- `StatusChip(type, icon, label, onTap?)` — status pills (success/error/info); tappable only with onTap.
- `AppNavBar` — bottom bar for both roles (white, floating, gold pill + blue icon on the open tab).
- `PullToRefresh` — pull-down reload in theme gold, mouse drag on web.

## Spacing, radii, components, screen patterns
To be defined by `ui-designer` on its first design-system task (with user approval).
