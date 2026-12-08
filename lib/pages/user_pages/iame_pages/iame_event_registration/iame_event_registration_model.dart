import '/backend/supabase/supabase.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import 'iame_event_registration_widget.dart' show IameEventRegistrationWidget;
import 'package:flutter/material.dart';

class IameEventRegistrationModel
    extends FlutterFlowModel<IameEventRegistrationWidget> {
  ///  Local state fields for this component.

  bool? psIsUserAlreadyRegistered;

  /// Problem shown inline above the buttons (a SnackBar would be hidden
  /// behind the bottom sheet).
  String? formError;

  /// Shake targets for a refused Register (form feedback, 2026-12-09).
  final categoryShakeKey = GlobalKey<AppShakeTargetState>();
  final teamNameShakeKey = GlobalKey<AppShakeTargetState>();

  ///  State fields for stateful widgets in this component.

  final formKey = GlobalKey<FormState>();
  // State field(s) for category widget.
  String? categoryValue;
  FormFieldController<String>? categoryValueController;
  // State field(s) for teamName widget.
  String? teamNameValue;
  FormFieldController<String>? teamNameValueController;
  // Stores action output result for [Backend Call - Query Rows] action in Button widget.
  List<EventRegistrationsRow>? queryExistingApplication;
  // Stores action output result for [Backend Call - Insert Row] action in Button widget.
  EventRegistrationsRow? entryApplicationCreated;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
