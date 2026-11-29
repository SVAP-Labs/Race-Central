/// JK entry form rules (PG-JK, user 2026-11-29): team page, stored team name
/// and unchosen racing-number options.
library;

import 'package:flutter/painting.dart' show Color;

import '/backend/supabase/database/tables/event_categories.dart';

/// One-make categories (Levitas Cup 4W, Royal Enfield 2W) have no teams; the
/// team page is skipped for them.
bool jkIsOneMake(String? categoryType) =>
    categoryType == 'onemake_4w' || categoryType == 'onemake_2w';

/// Every category that is NOT one-make must choose a team (incl. a missing
/// `category_type`, which behaves like F4).
bool jkNeedsTeam(String? categoryType) => !jkIsOneMake(categoryType);

/// Placeholder the old form put in its team state; never a real team.
const kJkTeamPlaceholder = 'Team Name';

/// Stored `teamName` → the team actually chosen, or null when none was
/// (null, empty or the old 'Team Name' placeholder).
String? jkChosenTeamName(String? stored) {
  final value = stored?.trim() ?? '';
  if (value.isEmpty || value == kJkTeamPlaceholder) return null;
  return stored;
}

/// Team dropdown value (team id) for a saved team NAME: the dropdown offers
/// ids and shows names, but the row stores the name. Null when the name is not
/// (or no longer) one of [teams] (id → name).
String? jkTeamIdForName(Map<String, String> teams, String? name) {
  final chosen = jkChosenTeamName(name);
  if (chosen == null) return null;
  for (final entry in teams.entries) {
    if (entry.value == chosen) return entry.key;
  }
  return null;
}

/// Value stored for a racing-number option: the chosen number, or '-' when
/// none was chosen (options 2 and 3, user 2026-11-29).
String jkNumberOptionValue(String? chosen) {
  final value = chosen?.trim() ?? '';
  return value.isEmpty ? '-' : chosen!;
}

/// Whether the entrant-team page (PageView index 3) is skipped for [category]:
/// the category has no team names, or is one-make (user 2026-11-29). The
/// one-make check is kept so every existing category behaves as before; a
/// missing row or type still gets the team page.
bool jkSkipsTeamPage(EventCategoriesRow? category) =>
    category?.noTeamName == true || jkIsOneMake(category?.categoryType);

/// PageView index of the entrant-team page.
const kJkTeamPage = 3;

/// Step-header titles of the JK entry form (PageView pages 0–4). Without the
/// team page there are four steps; with a racing number drawn by lot the
/// number page says so.
List<String> jkStepTitles({required bool skipTeam, required bool numberByLot}) =>
    [
      'Vehicle',
      numberByLot ? 'Racing number (by lot)' : 'Racing number',
      'Address & emergency',
      if (!skipTeam) 'Entrant team',
      'Documents & submit',
    ];

/// 0-based step for PageView [page]. When the team page is skipped, pages
/// 0, 1, 2, 4 are steps 0–3 (page 3, only passed through while animating
/// between 2 and 4, shows as step 2).
int jkStepIndex(int page, {required bool skipTeam}) {
  if (!skipTeam || page < kJkTeamPage) return page;
  return page - 1;
}

/// Mustard used for the JK form's page titles and decorative text/icons on white
/// (user-approved 2026-11-29; the event colour `#ffed00` is unreadable as text).
/// Fills (buttons, progress bar) use the event colour via `eventAccent`.
const kJkTitleMustard = Color(0xFFD4B91F);
