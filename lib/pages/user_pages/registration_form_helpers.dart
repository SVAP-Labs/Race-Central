/// Helpers shared by the championship entry forms (IAME, JK, ...): the
/// view-only lock, which entries the form refuses, safe writes, stored phone
/// format, number options of a locked form and typed-text case.
library;

import 'package:flutter/material.dart';
import 'package:from_css_color/from_css_color.dart';

import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart' show FFStringExt;

/// Whether the entry form is view-only: every status except
/// `pending_submission` (and no registration row at all) locks all inputs
/// (user 2026-11-29).
bool registrationFormLocked(String? status) => status != 'pending_submission';

/// Approved and rejected entries never open the entry form (user 2026-11-29,
/// IAME and JK): the page shows a message and goes back instead.
bool registrationFormRefused(String? status) =>
    status == 'approved' || status == 'rejected';

/// Message shown when the page refuses an entry ([registrationFormRefused]).
const kRegistrationRefusedMessage = 'This entry can no longer be opened.';

/// Message shown when a save can't run because the row id is missing.
const kRegistrationMissingIdMessage =
    'Something went wrong. Please reopen the form.';

/// Message shown when a save or upload fails.
const kRegistrationSaveFailedMessage =
    'Could not save. Please check your connection and try again.';

/// Whether [id] can safely be used as the match value of an update.
/// `eqOrNull(col, null)` DROPS the filter (it would update every row), so a
/// write must never run with a null or empty id.
bool hasMatchId(String? id) => (id ?? '').trim().isNotEmpty;

/// Racing-number options for a LOCKED form. The number RPCs may not return the
/// driver's own saved number (e.g. rejected entries, numbers outside the
/// range, list not loaded yet), which would leave the disabled dropdown blank.
/// Adds [saved] for display only; '0', '-' and empty mean "not picked" and are
/// not added, so they stay blank exactly as before.
List<String> lockedNumberOptions(List<String> options, String? saved) {
  final value = saved?.trim() ?? '';
  if (value.isEmpty || value == '0' || value == '-') return options;
  if (options.contains(saved)) return options;
  return [...options, saved!];
}

/// Parses an RPC JSON value that should be a list into strings. Anything that
/// is not a list (null, map, error body) gives an empty list instead of a
/// crash; null items are dropped.
List<String> jsonStringList(dynamic value) => value is List
    ? value.where((e) => e != null).map((e) => e.toString()).toList()
    : <String>[];

/// Locked radios get Material's grey disabled colours; this keeps the brand
/// colours instead ([selected] / [unselected] = the radio's own
/// `radioButtonColor` / `inactiveRadioButtonColor`). Not locked → [child]
/// unchanged.
Widget keepRadioColoursWhenLocked({
  required bool locked,
  required Color selected,
  required Color unselected,
  required Widget child,
}) {
  if (!locked) return child;
  return Builder(
    builder: (context) => Theme(
      data: Theme.of(context).copyWith(
        radioTheme: Theme.of(context).radioTheme.copyWith(
              fillColor: WidgetStateProperty.resolveWith(
                (states) => !states.contains(WidgetState.disabled)
                    ? null
                    : states.contains(WidgetState.selected)
                        ? selected
                        : unselected,
              ),
            ),
      ),
      child: child,
    ),
  );
}

/// Splits a stored phone "<code>-<number>" at the FIRST "-" (codes may be any
/// length). Without a "-" the whole value is the number and the code is +91.
({String code, String number}) splitStoredPhone(String? stored) {
  final value = (stored ?? '').trim();
  final dash = value.indexOf('-');
  if (dash < 0) {
    return (code: '+91', number: value);
  }
  final code = value.substring(0, dash).trim();
  return (
    code: code.isEmpty ? '+91' : code,
    number: value.substring(dash + 1).trim(),
  );
}

/// Upper/Title-cases the text of [controller] like its keyboard hint [mode]
/// (the as-you-type formatter only runs on web/desktop), so the stored text is
/// the same on every platform. Null controller or unchanged text: no-op.
void normalizeControllerCase(
  TextEditingController? controller,
  TextCapitalization mode,
) {
  if (controller == null) {
    return;
  }
  final normalized = controller.text.toCapitalization(mode);
  if (normalized != controller.text) {
    controller.text = normalized;
  }
}

/// Accent colour of an entry form: the event's own colour
/// (`events.event_pColour`, set by the organiser) or the theme `primary` when
/// it is null, empty or not a valid colour.
Color eventAccent(BuildContext context, String? css) {
  final value = (css ?? '').trim();
  if (value.isNotEmpty) {
    try {
      return fromCssColor(value);
    } catch (_) {}
  }
  return FlutterFlowTheme.of(context).primary;
}

/// Readable content colour (text/icon) on a [fill]: black for light fills,
/// white for dark ones (luminance based, contrast >= 4.5:1 either way).
Color onAccent(Color fill) =>
    fill.computeLuminance() > 0.179 ? Colors.black : Colors.white;
