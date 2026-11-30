/// Helpers shared by ALL scrutiny forms — the vehicle / kart forms
/// (`01_vehicle_scrutiny_pages`) and the driver forms
/// (`02_driver_scruitny_pages`): "Scrutiny OK" seeding, signature sheet
/// result, check-date format, the 700 px content cap, the message page shown
/// instead of a form that can't be loaded, themed dialogs and the signature
/// image builders (moved here from vehicle_scrutiny_helpers.dart in PG 9,
/// 2026-11-29; that file forwards the old names).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '/flutter_flow/flutter_flow_theme.dart';

export '/pages/user_pages/registration_form_helpers.dart' show hasMatchId;

/// Shown when a save fails (network / backend error).
const kScrutinySaveFailedMessage =
    'Could not save. Please check your connection and try again.';

/// Date + time format of the read-only "Check Date" field (`mm` = minutes;
/// the old `h:MM` showed the month as minutes).
const kScrutinyCheckDateFormat = 'y-MMM-d h:mm a';

/// Max content width of the forms on web / tablet.
const double kScrutinyFormMaxWidth = 700.0;

/// Title of the message page when the caller gives none.
const kScrutinyMessagePageTitle = 'PRE - Event Scrutiny Check Sheet';

/// "Scrutiny OK" value once the saved row has loaded: an existing choice
/// (user toggled, or already seeded) wins; otherwise the row's `passed`.
/// Seeding at load (not when the switch is first built) keeps `passed` when
/// the scrutineer saves while the switch is hidden (empty remarks).
bool? seedScrutinyOk(bool? current, bool? savedPassed) =>
    current ?? savedPassed;

/// Signature after the signature sheet closes: a new non-empty URL replaces
/// the current one; a dismissed sheet (null / empty) keeps it.
String? signatureAfterSheet(String? current, dynamic returned) =>
    (returned is String && returned.isNotEmpty) ? returned : current;

// ---------------------------------------------------------------------------
// Scrutiny form rules (user decisions 2026-11-30, decisions.md)
// ---------------------------------------------------------------------------

/// Shown when the scrutineer saves "Scrutiny OK" without a signature (C2c).
const kScrutineerSignatureRequiredMessage =
    'Scrutineer signature is required to approve.';

/// Shown to the driver once the scrutineer has approved the row (C4).
const kScrutinyApprovedLockedMessage =
    'Approved by the scrutineer — this form can no longer be changed.';

/// Label of the scrutineer's "tick every check item" button (C2b).
const kScrutinyCheckAllLabel = 'Check all';

/// Whether a signature URL is set (same test as the saves: non-null and
/// non-empty).
bool hasScrutinySignature(String? url) => url != null && url != '';

/// C2c: true when the scrutineer's save must be refused — "Scrutiny OK" is on
/// and there is neither a signature drawn in this session nor one saved on
/// the row. Saving with "Scrutiny OK" off never needs a signature.
bool scrutineerSignatureMissingForApproval({
  required bool? passed,
  required String? drawnSignature,
  required String? savedSignature,
}) =>
    passed == true &&
    !hasScrutinySignature(drawnSignature) &&
    !hasScrutinySignature(savedSignature);

/// C4: the form is read-only for everyone but the scrutineer once the row is
/// approved (`passed == true` as loaded from the database), submitted or
/// not. The scrutineer can still edit / un-approve.
bool scrutinyLockedForDriver({
  required bool isScrutineer,
  required bool? savedPassed,
}) =>
    !isScrutineer && savedPassed == true;

/// Driver Save Draft / Submit are shown only while the row is not submitted
/// (as before) and not approved (C4).
bool showDriverScrutinyActions({
  required bool? isSubmited,
  required bool locked,
}) =>
    isSubmited == false && !locked;

/// Scrutineer button that ticks every check item of the form (C2b). It only
/// changes the boxes on screen; nothing is saved until the scrutineer's Save.
class ScrutinyCheckAllButton extends StatelessWidget {
  const ScrutinyCheckAllButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(Icons.done_all_rounded, color: theme.tertiary, size: 20.0),
      label: Text(
        kScrutinyCheckAllLabel,
        style: theme.titleSmall.override(
          color: theme.primaryText,
          letterSpacing: 0.0,
        ),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0.0, 44.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        backgroundColor: theme.secondaryBackground,
        side: BorderSide(color: theme.alternate, width: 1.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      ),
    );
  }
}

/// Short info line shown to the driver when the form is locked (C4).
class ScrutinyApprovedNotice extends StatelessWidget {
  const ScrutinyApprovedNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: theme.tertiary, size: 20.0),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(
              kScrutinyApprovedLockedMessage,
              style: theme.bodyMedium.override(letterSpacing: 0.0),
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen width capped at [kScrutinyFormMaxWidth] (use instead of
/// `MediaQuery.sizeOf(context).width` inside the capped form).
double scrutinyFormWidth(BuildContext context) =>
    math.min(MediaQuery.sizeOf(context).width, kScrutinyFormMaxWidth);

/// Centres the form content and caps it at [kScrutinyFormMaxWidth].
class ScrutinyFormWidthCap extends StatelessWidget {
  const ScrutinyFormWidthCap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kScrutinyFormMaxWidth),
          child: child,
        ),
      );
}

/// Full page shown instead of the form when it can't be loaded (missing id or
/// missing row): app bar with back arrow + styled message card.
class ScrutinyMessagePage extends StatelessWidget {
  const ScrutinyMessagePage({
    super.key,
    required this.message,
    required this.onBack,
    this.title = kScrutinyMessagePageTitle,
  });

  final String message;
  final VoidCallback onBack;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      backgroundColor: theme.primaryBackground,
      appBar: AppBar(
        backgroundColor: theme.secondaryBackground,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.primaryText, size: 24.0),
          tooltip: 'Back',
          onPressed: onBack,
        ),
        title: Text(
          title,
          style: theme.headlineMedium.override(
            fontSize: 18.0,
            letterSpacing: 0.0,
          ),
        ),
        centerTitle: true,
        elevation: 10.0,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480.0),
              padding: const EdgeInsets.fromLTRB(24.0, 28.0, 24.0, 24.0),
              decoration: BoxDecoration(
                color: theme.secondaryBackground,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: theme.alternate),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      color: theme.error, size: 40.0),
                  const SizedBox(height: 12.0),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.bodyMedium.override(letterSpacing: 0.0),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Themed confirm dialog (Cancel → false, confirm → true, dismissed → false).
Future<bool> showScrutinyConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelText = 'Cancel',
  String confirmText = 'Confirm',
}) async {
  final theme = FlutterFlowTheme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.secondaryBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(title, style: theme.titleMedium.override(letterSpacing: 0.0)),
      content:
          Text(message, style: theme.bodyMedium.override(letterSpacing: 0.0)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(
            cancelText,
            style: theme.bodyMedium
                .override(color: theme.secondaryText, letterSpacing: 0.0),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(
            confirmText,
            style: theme.titleSmall.override(
              color: theme.tertiary,
              letterSpacing: 0.0,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Themed information dialog with one OK button.
Future<void> showScrutinyInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
  String okText = 'OK',
}) async {
  final theme = FlutterFlowTheme.of(context);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.secondaryBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(title, style: theme.titleMedium.override(letterSpacing: 0.0)),
      content:
          Text(message, style: theme.bodyMedium.override(letterSpacing: 0.0)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            okText,
            style: theme.titleSmall.override(
              color: theme.tertiary,
              letterSpacing: 0.0,
            ),
          ),
        ),
      ],
    ),
  );
}

/// `Image.network` loadingBuilder for signature images: spinner while loading.
Widget scrutinySignatureLoading(
  BuildContext context,
  Widget child,
  ImageChunkEvent? progress,
) {
  if (progress == null) {
    return child;
  }
  return Center(
    child: SizedBox(
      width: 28.0,
      height: 28.0,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: FlutterFlowTheme.of(context).primary,
      ),
    ),
  );
}

/// `Image.network` errorBuilder for signature images: short styled text.
Widget scrutinySignatureError(
  BuildContext context,
  Object error,
  StackTrace? stackTrace,
) {
  final theme = FlutterFlowTheme.of(context);
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined,
              color: theme.secondaryText, size: 20.0),
          const SizedBox(width: 8.0),
          Flexible(
            child: Text(
              'Signature could not be loaded.',
              style: theme.bodyMedium
                  .override(color: theme.secondaryText, letterSpacing: 0.0),
            ),
          ),
        ],
      ),
    ),
  );
}
