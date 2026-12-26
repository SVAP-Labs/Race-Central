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
- Form field errors: `Form` + validators; `errorStyle` = `bodySmall` in theme `error`, `errorMaxLines: 2` (3 for half-width fields).
- Profile-style forms (Edit / Create Profile share `ProfileFormView`, 2026-12-26): label above a 50 dp box (`RegisterSheetField` / `RegisterSheetDropdown`, text boxes match: radius 12, `accent2` border, `tertiary` 2 dp focus), fields grouped in `AppCard`s under `AppSectionHeading`s, short pairs side by side and stacked when there is no room.
- Text links on white ("Create Account", "Forgot password?") use `tertiary` blue, w600 — not gold (low
  contrast). Checkbox tick on gold uses `primaryText`.
- Messages are plain, polite sentences ("Please enter …"), no "Error:" prefix, no raw backend text.

## Shared components (2026-11-28)
- `AppEmptyState(icon, title, message)` — every empty list; text card with brand icon badge, no images.
- `NetworkStatusBanner` (`lib/components/network_status_banner.dart`, 2026-12-19): app-wide "No internet" bar, mounted once in `main.dart` (MaterialApp.router `builder`); `warning` fill, `primaryText` icon + bodySmall w600 text, takes the status-bar space; never blocks. Don't add per-screen offline banners.
- `ScrutinyStatusBadge(status)` (`lib/components/scrutiny_status_badge.dart`, 2026-12-20): OK = `success`, In Progress = `tertiary`, Pending = orange `0xFFE67E22` (original hub colour, kept); white labelSmall w600. Use for every scrutiny status (hub cards, hub counts dots via `scrutinyStatusColor`, driver Race Day panel).
- `StatusChip(type, icon, label, onTap?)` — status pills (success/error/info); tappable only with onTap.
- `AppNavBar` — bottom bar for both roles (white, floating, gold pill + blue icon on the open tab).
- `NotificationsBell` (Race Day, 2026-12-25): 48 dp IconButton, `tertiary` bell, `error` badge, '9+' above 9. `NotificationTile`: notice-card look; unread = gold badge, w600 title, `tertiary` dot; read = `primaryBackground` badge, w500.
- `AppListCard(rows)` / `AppListRow(icon, label, value?, onTap)` (`app_list_row.dart`, 2026-12-26): settings-style rows in one card, 56 dp, `tertiary` icon, w500 label, hairline between. Destructive action = `error` text button below, not a row.
- `PullToRefresh` — pull-down reload in theme gold, mouse drag on web.

## Driver Home + Events look (user approved, 2026-12-21)
- `lib/components/event_visuals.dart`: `brandNavy(context)` (dark surface behind white text, from `tertiary`),
  `EventPhoto(url, zoom)` (cover over a blue/gold racing backdrop = the no-photo look; zoom 1.3 only for
  decorative crops, 1 where the whole cover with sponsor logos must show), `EventPill(tone)` (status on a
  photo), `EventButton(kind)` (52 dp, 44 in sheets, radius 16: gold / glass on navy / outline), `BrandLogo`,
  `ShortcutGrid`/`ShortcutTile` (Home's Race Day only).
- Text not too bold (user 2026-12-22): titles and main buttons w600, other text w500 or lighter.
- Sheets (View Event, Register): `primaryBackground`, 28 top radius, as tall as the content and scrolling, slim
  buttons and never tiles. Register sheets use `lib/components/register_sheet.dart`.
- Radii: banner/header bottom 36/32, cards 22–24, tiles 18, buttons 16. Page margin 20. Page titles: Inter Tight
  w600 italic, white on navy.
- Banner photo drifts at 0.35 of the scroll; off when motion is reduced.

## Page template (reference UI, 2026-12-22)
**Every page restyled from now on is built on `AppPage`** (`lib/components/app_page.dart`), the Home/Events
look as a shell. First user: Track Info. Don't write a new AppBar/Scaffold for inner pages.
- `AppPage(title, subtitle?, bannerUrl?, onBack?, children)` — `Scaffold` on `primaryBackground`; one scroll
  view: `AppPageHeader` then the body, centred and capped at `kAppPageMaxWidth` 720, margin `kAppPageMargin` 20,
  gap `kAppPageGap` 16 between children (first 8 get `listEntrance`; skipped when motion is reduced).
- `AppPage.message(title, message:)` for empty/error (pass `AppEmptyState` / `EventInfoErrorState`);
  `AppPage.loading(title, skeleton:)` for loading (pass `EventInfoLoading()`). Header + back stay visible.
- `AppPage(showBack: false)` (2026-12-26): logo above the title instead of the back button, for pages you can't go back from.
- `AppPageHeader`: `brandNavy`, bottom radius 32, `AppBackButton` (48 dp, white glass circle, default
  `context.safePop()`), title Inter Tight w600 italic white 28, subtitle Inter w500 white 80%. With `bannerUrl`
  an `EventPhoto` sits behind the header, faded into the navy.
- Parts: `AppSectionHeading(text)` (titleMedium w600), `AppCard(child, padding 20)` (radius 22, `alternate`
  border), `AppInfoCard(icon, title, detail?, detailIcon?)` (identity: gold badge, w600 title), `AppStatTile(icon,
  label, value, tone?)` (radius 18, badge) in `AppStatGrid(tiles)` (2 across on phones, 3 from 480 dp, odd last tile full width).
- Reuse, don't duplicate: `EventButton` for actions, `AppEmptyState`, `AppSkeletonList`/`EventInfoLoading`,
  `showAppMessage`. Rules: tokens only, titles/main buttons w600, other text w500 or lighter, empty value = '-'.
- Track Info (`trackdetails_widget.dart`) is the example; old `track_stat` widget removed (replaced by `AppStatTile`).
- Schedule (`schedule_page_widget.dart`): `AppInfoCard` (event name) + one `AppCard` per schedule row (date badge
  heading, PDF clipped radius 14 with `alternate` border, or a tappable "not available" tile).
- Race Results (`race_results_widget.dart`): filters `AppCard` (full-width category/race dropdowns 52 dp, field
  skeleton while loading, gold "View Results" button) then a results `AppCard` of `ResultRowWidget`s (podium =
  top 3: gold badge + gold tint; others `alternate` badge on `primaryBackground`). `RaceCardWidget` is unused.

## Entry forms: event accent (2026-11-29)
- Fills follow the organiser's event colour (`events.event_pColour`, `widget.eventpColour`): buttons, progress
  bar, filled Submit, outlined borders. Use `eventAccent(context, css)` (fallback theme `primary`) and
  `onAccent(fill)` (black/white by luminance) from `lib/pages/user_pages/registration_form_helpers.dart`.
  Never replace event-colour fills with theme tokens.
- Text/icons on white must not use the event colour (JK events are `#ffed00`, unreadable): JK page titles and
  decorative accents use `kJkTitleMustard` (`#D4B91F`, `jk_form_helpers.dart`, user-approved). Real links and
  the "Step n of m" text stay `tertiary` blue.
- `StepProgressHeader(accentColor:)` colours the bar (default theme `primary`); JK and IAME pass the event accent.
- Card style (JK form): `secondaryBackground` fill, `alternate` 1dp border, radius 12, padding 16; 16 page
  margin, 12 between cards. Primary action = one filled event-colour button; secondary actions (Choose PDF,
  Preview, Save) outlined with white fill, `primaryText` text; destructive text button in `error`.
- Buttons 48dp high; no ad-hoc `font: GoogleFonts...` overrides, use `.override(color/weight)` only.
- Never drop a `font: GoogleFonts...` override whose weight (or italic style/family) differs from the base style's: google_fonts bakes the weight into the family and `override()` keeps the base family when `font:` is null, so the weight would silently revert. Only remove it when it equals the base (title/headline/display = InterTight w600, body/label = Inter normal).
- Dropdowns (`FlutterFlowDropDown`) in the entry form: `secondaryBackground` fill, `alternate` border 1dp, radius 8, margin 12 horizontal, `hidesUnderline: true`; no dark focus border.
- Entry-form status (submitted / approved / rejected): never a big coloured button; use `StatusChip` inside `Flexible`
  (info hourglass, success verified, error block), as IAME and MECO. Locked-form "Next" is accent-filled like the
  rest (no grey `secondaryText` button). Page-6 Save = white fill + accent 1.5 border, Submit = filled accent.
  Label "Save & Next" on a Next button that writes. Back/Cancel stay accent-filled (JK/IAME/MECO convention).
- Bottom sheet (other than the driver sheets above): 20dp top radius, 40x4 `alternate` drag handle, shadow from `tertiary` alpha 0.14.

## Motion (2026-12-08)
Light, purposeful, never heavier: no new deps, no assets, nothing loops after loading, all < 300 ms.
- Tokens/helpers: `lib/flutter_flow/app_motion.dart` — `AppMotion.fast 120 / normal 200 / slow 280 ms`,
  curves `enter` (easeOutCubic) / `standard` (easeInOut), `pressedScale 0.97`, `listStep 30 ms`,
  `listMaxAnimated 8`. `reduceMotion(context)` (MediaQuery.disableAnimations) and
  `motionDuration(context, d)`. **Every new animation must skip itself when `reduceMotion` is true.**
- Page transition: one default for all routes, set centrally via `ThemeData.pageTransitionsTheme`
  (`appPageTransitionsTheme` in `main.dart`): fade + 3% upward slide, 200 ms in / 120 ms out. iOS keeps the
  Cupertino slide (native swipe-back). Routes that pass their own `TransitionInfo` (login/create-account fade,
  engine seal, karting sealing bottom-to-top) keep it. (IAME `upload_document` deleted 2026-12-23, dead code.)
- Buttons: `FFButtonWidget` scales to 0.97 while pressed (Listener, so `onPressed` is never delayed); loading
  spinner unchanged. The Listener + AnimatedScale wrapper is always present (scale stays 1.0 when disabled or
  reduced) so the tree shape never changes and web hover state survives enable/disable.
- Skeleton: `AppSkeletonList(rows)` / `AppSkeletonRow` (`lib/components/app_skeleton.dart`) — card rows in
  `alternate` tones with one gold (`primary` alpha) shimmer sweep; static when motion reduced. Use instead of a
  spinner for list pages. Used in: entry list, notice board, results (`EventInfoLoading`, `skeleton: false` keeps
  the spinner for event details). Small dropdown loaders keep their spinner.
- Entrance: `widget.listEntrance(context, index)` — fade + 8% slide, 200 ms, 30 ms stagger, first 8 items only
  (never on long lists). Used in entry list, notice board, results rows. Only use it in lists that build all
  items at once (shrinkWrap inside a scroll view); in a lazy ListView.builder the first items would replay when
  scrolled back into view. `EventInfoLoading` defaults to the skeleton — non-list pages pass `skeleton: false`.
  Tests: `pumpAndSettle` never settles while a skeleton shimmer is on screen; pump past entrance stagger timers.
- Feedback: `widget.successPop(context)` (scale 0.6 -> 1, once), `widget.errorShake(context)` (short shake,
  once). Wired only into `showAppMessage` icons (success pops, error shakes). Available for forms later; not yet
  used in scrutiny/registration/sealing.
- Form feedback (`lib/flutter_flow/app_form_feedback.dart`, building blocks only; wired per form later):
  - Save tick: `AppSuccessTick` (ChangeNotifier, `show()` / `hide()`, 1 s) + `FFButtonWidget(successTick:)`.
    Label is swapped for a check (`successPop`, none under reduce motion; tick still shows) with the label kept
    invisible so the size is unchanged; the button stays tappable, `onPressed` untouched. Null = unchanged.
    Call `show()` only after the save really succeeded and the page stays (not before a navigation).
  - Refused save: wrap field/section in `AppShakeTarget(key: GlobalKey<AppShakeTargetState>())`;
    `revealFirstProblem(key, alsoShake: [...])` scrolls (`Scrollable.ensureVisible`, alignment 0.1, 200 ms, jump
    when reduced) then shakes once (280 ms, horizontal paint-time offset, none when reduced). Unbuilt key = no-op.
    `revealProblems(keysInFormOrder, hasProblem: ...)` picks the first failing one. Never touches validation,
    messages, focus or data.
  ```dart
  final _saveTick = AppSuccessTick();            // dispose() in the model/State dispose
  final _nameKey = GlobalKey<AppShakeTargetState>();
  // build: AppShakeTarget(key: _nameKey, child: nameField)
  //        FFButtonWidget(text: 'Save', successTick: _saveTick, onPressed: _save, ...)
  // refusal point, next to the existing message (message unchanged):
  //   showAppMessage(context, 'Enter name'); revealFirstProblem(_nameKey);
  // after a successful save that keeps the page open:  _saveTick.show();
  ```
- Rules: no blur, no animated shadows, no per-item animation beyond the cap, never delay navigation or saves.
  `assets/jsons/Speedometer.json` and its widget are off limits.

## Race history (HI1, 2026-12-13)
- `lib/pages/user_pages/race_history/race_history_widgets.dart`: `RaceHistoryCard` (white card, `alternate`
  border, radius 12, 5dp left stripe in event colour via `eventAccent` — accent only, never text/icons),
  `RaceHistorySeasonHeader` (titleMedium w600 `tertiary`), result `StatusChip`s, `PastEventTile`.
- `PastEventTile`: the info-tile pattern shared with Race Day (white, `alternate` border, radius 8, titleSmall 14,
  18dp icon) but 48dp high; Race Day's own 30dp tiles are left alone. Same icons as Race Day; 2 columns, 3 from 560dp.
- `PastRacesLink` (Race Day AppBar action): icon+label (tertiary, 48dp) normally; icon-only IconButton with
  tooltip when width < 400 or text scale > ~1.18, so it never crowds the 26pt title.
- Pages cap content at 720dp, 16 margin, 12 between cards.

## File upload (AppFileUpload, UP1, 2026-12-23)
- Every image/PDF upload uses `AppFileUpload(spec:, url:, localFile:, locked:, onUploaded:/onPicked:, onRemove:,
  runAction:, shakeKey:, accentColor:)` (`lib/components/app_file_upload.dart`) with its spot preset from
  `app_file_upload_presets.dart` (P1/P2 profile photo, J1/J2 JK, I1 IAME, S1 engine seal). Service:
  `lib/backend/app_upload.dart`. Don't write a new picker/upload block on a screen.
- Look: optional label (titleSmall w600) + helper (bodySmall `secondaryText`); preview = image thumb radius 12
  (circle with `alternate` ring for the profile photo; tap = full-screen view) or PDF tile (`primaryBackground`,
  `alternate` border, radius 12, `tertiary` PDF icon, file name, "View" in `tertiary` w600 → dialog radius 22,
  optional inline viewer); empty = `primaryBackground` box with `tertiary` icon + "No file yet · Image file";
  locked + empty = '-'. Uploading = 4 dp `primary` LinearProgressIndicator on `alternate` + bodySmall text.
  Failure = inline `error` line + `showAppMessage`. Buttons 48 dp radius 12: Choose = white fill, 1.5 border
  (`accentColor`, default `primary`), `primaryText` w600; Remove = white fill, `alternate` border, `error` text.
- Source sheet `showAppMediaSourceSheet`: 20 top radius, 40x4 `alternate` handle, "Choose Source" (mobile only),
  Gallery / Camera as slim 48 dp outline buttons side by side (white fill, `tertiary` border/icon/text w600,
  radius 16; 2026-12-23 per "Sheets use slim buttons, not tiles"); web shows Gallery only.
- `AppUploadSpec.replaceNotice` (opt-in, JK only): info `showAppMessage` when Choose is tapped over an existing file.
- Messages: texts per spot kept from today, shown with `showAppMessage` (no bare SnackBars).

## Spacing, radii, components, screen patterns
To be defined by `ui-designer` on its first design-system task (with user approval).
