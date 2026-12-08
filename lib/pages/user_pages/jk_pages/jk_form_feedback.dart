/// JK entry form feedback (2026-12-09): which field a refused "Save & Next"
/// or Submit points at. Uses the shared building blocks in
/// `app_form_feedback.dart`; never changes validators, messages or data.
library;

import 'package:flutter/widgets.dart';

import '/flutter_flow/app_form_feedback.dart';

/// A shake target and whether its field currently fails.
typedef JkShakeField = (GlobalKey<AppShakeTargetState> key, bool fails);

/// Whether a text field's validator rejects the field's current text — the
/// same check `Form.validate()` runs (a null validator never fails).
bool jkTextFieldFails(
  BuildContext context,
  String? Function(BuildContext, String?)? validator,
  TextEditingController? controller,
) =>
    validator != null && validator(context, controller?.text) != null;

/// The failing targets of [fields], in the given (form) order. Targets that
/// are not built ([isBuilt] false; default: no context, e.g. a field the
/// category does not show) are skipped, so the first one returned is one
/// that can be scrolled to.
List<GlobalKey<AppShakeTargetState>> failingJkShakeTargets(
  List<JkShakeField> fields, {
  bool Function(GlobalKey<AppShakeTargetState> key)? isBuilt,
}) {
  final built = isBuilt ?? (key) => key.currentContext != null;
  return [
    for (final (key, fails) in fields)
      if (fails && built(key)) key,
  ];
}

/// Refused `formKey.validate()`: scrolls to the first failing field of
/// [fields] (form order) and shakes every failing one. No-op when none
/// fails.
Future<void> revealFailingJkFields(List<JkShakeField> fields) {
  final failing = failingJkShakeTargets(fields);
  if (failing.isEmpty) return Future.value();
  return revealFirstProblem(failing.first, alsoShake: failing.skip(1));
}

/// Touring Basic refusal ("make/model and tyre size"): true when the
/// make/model part of the existing check fails ('' or 'NA'), so the make
/// field is shown; otherwise the tyre size dropdown is.
bool jkTouringMakeMissing(String? make) =>
    make == null || make == '' || make == 'NA';
