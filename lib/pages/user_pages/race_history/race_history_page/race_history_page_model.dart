import '/backend/supabase/driver_race_history.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'race_history_page_widget.dart' show RaceHistoryPageWidget;
import 'package:flutter/material.dart';

class RaceHistoryPageModel extends FlutterFlowModel<RaceHistoryPageWidget> {
  /// The driver's past entries (HI1), keyed by the driver's Supabase id;
  /// reloaded on Retry and pull-down.
  final history = RaceHistoryLoader<List<RaceHistoryEntry>>(
    (driverId) => loadDriverRaceHistory(driverId: driverId),
  );

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
