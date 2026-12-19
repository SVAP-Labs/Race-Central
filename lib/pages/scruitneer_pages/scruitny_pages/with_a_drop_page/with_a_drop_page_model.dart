import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'scrutiny_hub_data.dart';
import 'scrutiny_hub_helpers.dart';
import 'with_a_drop_page_widget.dart' show WithADropPageWidget;
import 'package:flutter/material.dart';

class WithADropPageModel extends FlutterFlowModel<WithADropPageWidget> {
  ///  Local state fields for this page.

  bool? psDriver;

  bool? psKart;

  String? psSelectedTeam;

  /// Status filter (OK / In Progress / Pending); null = any.
  HubScrutinyStatus? psSelectedStatus;

  String? psCategory;

  ///  Cached loads (SH2/H8): fetched once, not on every rebuild.

  // Entry list + card texts, per filter; reloaded on return from a form and
  // on pull-to-refresh.
  final hub = ScrutinyHubLoader();
  // Team / category dropdown options.
  Future<List<ChampionshipTeamsRow>>? teamsFuture;
  Future<List<EventCategoriesRow>>? categoriesFuture;
  // True while a scrutiny sheet (PDF / Xls) is being made (double-tap guard).
  bool sheetBusy = false;

  ///  State fields for stateful widgets in this page.

  // State field(s) for TeamDropdown widget.
  String? teamDropdownValue;
  FormFieldController<String>? teamDropdownValueController;
  // State field(s) for CategoryDropDown widget.
  String? categoryDropDownValue;
  FormFieldController<String>? categoryDropDownValueController;
  // State field(s) for statusDropdown widget.
  String? statusDropdownValue;
  FormFieldController<String>? statusDropdownValueController;
  // Stores action output result for [Backend Call - Query Rows] action in Button widget.
  List<EventCategoriesRow>? queriedEventCategory;
  // Stores action output result for [Backend Call - Query Rows] action in Button widget.
  List<EventCategoriesRow>? queriedEventCategoryVheicle;
  // Stores action output result for [Custom Action - generateScrutinySheetExcel] action in Button widget.
  FFUploadedFile? scruitnyexcel;
  // Stores action output result for [Custom Action - generateScrutinySheetPdf] action in Button widget.
  FFUploadedFile? scrutinyPDF;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
