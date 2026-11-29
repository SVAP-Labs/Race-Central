import '/flutter_flow/flutter_flow_util.dart';
import 'weighment_print_sheet_widget.dart' show WeighmentPrintSheetWidget;
import 'package:flutter/material.dart';

class WeighmentPrintSheetModel
    extends FlutterFlowModel<WeighmentPrintSheetWidget> {
  ///  Local state fields for this component.

  List<String> selectedRaceIds = [];
  void addToSelectedRaceIds(String item) => selectedRaceIds.add(item);
  void removeFromSelectedRaceIds(String item) => selectedRaceIds.remove(item);
  void removeAtIndexFromSelectedRaceIds(int index) =>
      selectedRaceIds.removeAt(index);
  void insertAtIndexInSelectedRaceIds(int index, String item) =>
      selectedRaceIds.insert(index, item);
  void updateSelectedRaceIdsAtIndex(int index, Function(String) updateFn) =>
      selectedRaceIds[index] = updateFn(selectedRaceIds[index]);

  // True while the weighment sheet is being made (Print double-tap guard).
  bool printing = false;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
