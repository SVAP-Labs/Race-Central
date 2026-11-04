import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'driver_weight_row_widget.dart' show DriverWeightRowWidget;
import 'package:flutter/material.dart';

class DriverWeightRowModel extends FlutterFlowModel<DriverWeightRowWidget> {
  ///  Local state fields for this component.

  String? savedWeight = '';

  ///  State fields for stateful widgets in this component.

  // State field(s) for weightInput widget.
  FocusNode? weightInputFocusNode;
  TextEditingController? weightInputTextController;
  String? Function(BuildContext, String?)? weightInputTextControllerValidator;
  // Stores action output result for [Backend Call - Update Row(s)] action in weightInput widget.
  List<RaceResultsRow>? rows;
  // Stores action output result for [Backend Call - Update Row(s)] action in weightInput widget.
  List<RaceResultsRow>? rows2;
  // Stores action output result for [Backend Call - Update Row(s)] action in SaveWeightButton widget.
  List<RaceResultsRow>? rows3;
  // Stores action output result for [Backend Call - Update Row(s)] action in SaveWeightButton widget.
  List<RaceResultsRow>? rows4;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    weightInputFocusNode?.dispose();
    weightInputTextController?.dispose();
  }
}
