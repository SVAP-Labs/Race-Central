import '/backend/supabase/supabase.dart';
import '/components/driver_weight_row_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import 'weight_check_widget.dart' show WeightCheckWidget;
import 'package:flutter/material.dart';

class WeightCheckModel extends FlutterFlowModel<WeightCheckWidget> {
  ///  Local state fields for this page.

  List<RaceResultsRow> drivers = [];
  void addToDrivers(RaceResultsRow item) => drivers.add(item);
  void removeFromDrivers(RaceResultsRow item) => drivers.remove(item);
  void removeAtIndexFromDrivers(int index) => drivers.removeAt(index);
  void insertAtIndexInDrivers(int index, RaceResultsRow item) =>
      drivers.insert(index, item);
  void updateDriversAtIndex(int index, Function(RaceResultsRow) updateFn) =>
      drivers[index] = updateFn(drivers[index]);

  bool? raceSelected = false;

  ///  State fields for stateful widgets in this page.

  // State field(s) for CategoryDropdown widget.
  String? categoryDropdownValue;
  FormFieldController<String>? categoryDropdownValueController;
  // State field(s) for RaceDropdown widget.
  String? raceDropdownValue;
  FormFieldController<String>? raceDropdownValueController;
  // Stores action output result for [Backend Call - Query Rows] action in GoButton widget.
  List<RaceResultsRow>? weighDrivers;
  // Models for DriverWeightRow.
  late FlutterFlowDynamicModels<DriverWeightRowModel> driverWeightRowModels;

  @override
  void initState(BuildContext context) {
    driverWeightRowModels =
        FlutterFlowDynamicModels(() => DriverWeightRowModel());
  }

  @override
  void dispose() {
    driverWeightRowModels.dispose();
  }
}
