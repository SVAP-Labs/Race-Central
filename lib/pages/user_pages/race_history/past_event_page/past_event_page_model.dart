import '/backend/supabase/driver_race_history.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'past_event_page_widget.dart' show PastEventPageWidget;
import 'package:flutter/material.dart';

/// Separates the driver id and the registration id in the loader key.
const String kPastEventKeySeparator = '|';

class PastEventPageModel extends FlutterFlowModel<PastEventPageWidget> {
  /// One past entry of the driver (HI1), keyed by
  /// '<driverId>|<registrationId>'; null when it is not a past, approved
  /// entry of this driver.
  final entry = RaceHistoryLoader<RaceHistoryEntry?>((key) {
    final i = key.indexOf(kPastEventKeySeparator);
    return loadPastRaceEntry(
      driverId: key.substring(0, i),
      registrationId: key.substring(i + 1),
    );
  });

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
