import '/flutter_flow/flutter_flow_util.dart';
import 'tyre_lots_data.dart';
import 'tyre_lots_page_widget.dart' show TyreLotsPageWidget;
import 'package:flutter/material.dart';

class TyreLotsPageModel extends FlutterFlowModel<TyreLotsPageWidget> {
  /// The event's lots, approved entries and categories (set by the page in
  /// initState: it needs the event id).
  TyreLotsStore? store;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    store?.dispose();
  }
}
