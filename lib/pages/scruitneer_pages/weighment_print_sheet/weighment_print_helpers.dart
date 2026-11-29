// Pure rules for the weighment print sheet (no Supabase / Firebase).

/// No race ticked (WS2).
const String kWeighmentSelectRaceMessage = 'Select at least one race.';

/// Ticked races not found for the event (the action printed nothing).
const String kWeighmentNothingToPrintMessage =
    "The selected races couldn't be found. Please refresh and try again.";

/// Making the sheet failed.
const String kWeighmentFailedMessage =
    "Couldn't create the weighment sheet. Please try again.";

/// True when at least one usable race id is ticked — same rule as
/// `generateWeighmentSheet` (trimmed, non-empty).
bool hasSelectedRace(List<String>? selectedRaceIds) =>
    (selectedRaceIds ?? const []).any((id) => id.trim().isNotEmpty);
