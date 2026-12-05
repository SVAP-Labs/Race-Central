import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import 'event_registration_component_widget.dart'
    show EventRegistrationComponentWidget;
import 'package:flutter/material.dart';

class EventRegistrationComponentModel
    extends FlutterFlowModel<EventRegistrationComponentWidget> {
  ///  Local state fields for this component.

  bool? psIsUserAlreadyRegistered;

  /// Problem shown inline above the buttons (a SnackBar would be hidden
  /// behind the bottom sheet), as in the IAME sheet (M4).
  String? formError;

  /// Categories of the event, queried once (M8).
  Future<List<EventCategoriesRow>>? categoriesFuture;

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
