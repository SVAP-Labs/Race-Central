/// Helpers shared by the JK vehicle scrutiny forms (touring, open wheel / F4,
/// one-make 4W, two-wheeler): id guards, "Scrutiny OK" seeding, the
/// allowed-car prefill rule, signature sheet result, themed dialogs, the
/// content width cap and the signature image builders (PG 8b, 2026-11-29).
/// The generic parts forward to `scrutiny_form_helpers.dart` (PG 9).
library;

import 'package:flutter/material.dart';

import '/flutter_flow/app_form_feedback.dart';
import '/pages/user_pages/scrutiny_form_helpers.dart';

// Generic scrutiny-form helpers now live in scrutiny_form_helpers.dart
// (shared with the driver forms, PG 9); the names below forward to them.
export '/pages/user_pages/scrutiny_form_helpers.dart'
    show
        hasMatchId,
        kScrutinyCheckDateFormat,
        seedScrutinyOk,
        signatureAfterSheet,
        // Scrutiny form rules (2026-11-30): C2b / C2c / C4.
        kScrutineerSignatureRequiredMessage,
        kScrutinyApprovedLockedMessage,
        kScrutinyCheckAllLabel,
        hasScrutinySignature,
        scrutineerSignatureMissingForApproval,
        scrutinyLockedForDriver,
        showDriverScrutinyActions,
        ScrutinyCheckAllButton,
        ScrutinyApprovedNotice;

/// Whether the form may load and save: both the `kart_scrutiny_check` id and
/// the `event_registrations` id must be set. `eqOrNull('id', null)` DROPS the
/// filter, so a query or update with a missing id would hit any / every row.
bool vehicleScrutinyIdsOk({
  required String? kartScrutinyId,
  required String? eventRegistrationId,
}) =>
    hasMatchId(kartScrutinyId) && hasMatchId(eventRegistrationId);

/// Shown (instead of the form) when a needed id is missing.
const kVehicleScrutinyMissingIdsMessage =
    'This scrutiny form could not be opened because its entry link is missing. '
    'Please go back and open it again from the list.';

/// Shown (instead of the form) when the `kart_scrutiny_check` row is missing.
const kVehicleScrutinyRowMissingMessage =
    'The vehicle scrutiny record for this entry was not found. '
    'Please go back and try again, or contact the organiser.';

/// Shown when a save fails (network / backend error).
const kVehicleScrutinySaveFailedMessage = kScrutinySaveFailedMessage;

/// Max content width of the forms on web / tablet.
const double kVehicleFormMaxWidth = kScrutinyFormMaxWidth;

/// Value of [field] in the first row of the `get_allowed_cars_for_category`
/// RPC result, or null when there is no row / no value (never the text
/// "null").
String? allowedCarField(dynamic jsonBody, String field) {
  if (jsonBody is! List || jsonBody.isEmpty) {
    return null;
  }
  final first = jsonBody.first;
  if (first is! Map) {
    return null;
  }
  final value = first[field];
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  return (text.isEmpty || text == 'null') ? null : text;
}

/// Whether a prefill target counts as empty. A stored literal "null" (written
/// by the old prefill when the RPC had no row) counts as empty.
bool isPrefillTargetEmpty(String? text) {
  final t = (text ?? '').trim();
  return t.isEmpty || t == 'null';
}

/// New text for a prefill target, or null = leave the field as it is. Fills
/// ONLY an empty field and only with a real value (V4, user 2026-11-29).
String? prefillIfEmpty(String? current, String? candidate) =>
    (isPrefillTargetEmpty(current) && candidate != null && candidate.isNotEmpty)
        ? candidate
        : null;

/// Screen width capped at [kVehicleFormMaxWidth].
double vehicleFormWidth(BuildContext context) => scrutinyFormWidth(context);

/// Centres the form content and caps it at [kVehicleFormMaxWidth].
typedef VehicleFormWidthCap = ScrutinyFormWidthCap;

/// Full page shown instead of the form when it can't be loaded (title
/// "PRE - Event Scrutiny Check Sheet").
typedef VehicleScrutinyMessagePage = ScrutinyMessagePage;

/// Themed confirm dialog (Cancel → false, confirm → true, dismissed → false).
Future<bool> showVehicleConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelText = 'Cancel',
  String confirmText = 'Confirm',
}) =>
    showScrutinyConfirmDialog(
      context,
      title: title,
      message: message,
      cancelText: cancelText,
      confirmText: confirmText,
    );

/// Themed information dialog with one OK button.
Future<void> showVehicleInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
  String okText = 'OK',
}) =>
    showScrutinyInfoDialog(context,
        title: title, message: message, okText: okText);

/// `Image.network` loadingBuilder for signature images.
Widget vehicleSignatureLoading(
  BuildContext context,
  Widget child,
  ImageChunkEvent? progress,
) =>
    scrutinySignatureLoading(context, child, progress);

/// `Image.network` errorBuilder for signature images.
Widget vehicleSignatureError(
  BuildContext context,
  Object error,
  StackTrace? stackTrace,
) =>
    scrutinySignatureError(context, error, stackTrace);

/// One refused-Submit target: its shake key and whether it fails right now
/// (form feedback, 2026-12-08).
typedef VehicleShakeField = (GlobalKey<AppShakeTargetState>, bool);

/// Whether a text field's validator rejects the field's current text — the
/// same check `Form.validate()` runs (a null validator never fails).
bool vehicleTextFieldFails(
  BuildContext context,
  String? Function(BuildContext, String?)? validator,
  TextEditingController? controller,
) =>
    validator != null && validator(context, controller?.text) != null;

/// The failing targets of [fields], in the given (form) order. Targets that
/// are not built ([isBuilt] false; default: no context) are skipped, so the
/// first one returned is one that can be scrolled to.
List<GlobalKey<AppShakeTargetState>> failingVehicleShakeTargets(
  List<VehicleShakeField> fields, {
  bool Function(GlobalKey<AppShakeTargetState> key)? isBuilt,
}) {
  final built = isBuilt ?? (key) => key.currentContext != null;
  return [
    for (final (key, fails) in fields)
      if (fails && built(key)) key,
  ];
}

/// Refused Submit: scrolls to the first failing field of [fields] (form
/// order) and shakes every failing one. No-op when none fails. Never changes
/// validation, messages or data.
Future<void> revealFailingVehicleFields(List<VehicleShakeField> fields) {
  final failing = failingVehicleShakeTargets(fields);
  if (failing.isEmpty) {
    return Future.value();
  }
  return revealFirstProblem(failing.first, alsoShake: failing.skip(1));
}
