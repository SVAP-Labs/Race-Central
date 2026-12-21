import '/components/app_nav_bar.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'driver_nav_bar_model.dart';
export 'driver_nav_bar_model.dart';

/// Driver tabs that are pages of their own (Profile is pushed, not a tab).
enum DriverTab { home, events, race }

class DriverNavBarWidget extends StatefulWidget {
  const DriverNavBarWidget({super.key, this.current});

  /// Tab of the page showing this bar; tapping it again does nothing.
  final DriverTab? current;

  @override
  State<DriverNavBarWidget> createState() => _DriverNavBarWidgetState();
}

class _DriverNavBarWidgetState extends State<DriverNavBarWidget> {
  late DriverNavBarModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => DriverNavBarModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppNavBar(
      currentIndex: widget.current?.index,
      tabs: [
        // Main tabs switch pages (go) instead of stacking them.
        AppNavTab(
          icon: Icons.home_rounded,
          label: 'Home',
          onSelect: (context) =>
              context.goNamed(DriverHomePageWidget.routeName),
        ),
        AppNavTab(
          icon: Icons.event_note_sharp,
          label: 'Events',
          onSelect: (context) =>
              context.goNamed(UserEventsListPageWidget.routeName),
        ),
        AppNavTab(
          icon: Icons.emoji_events_rounded,
          label: 'Race',
          onSelect: (context) => context.goNamed(
            UserHomePageWidget.routeName,
            queryParameters: {
              'eventUID': serializeParam(
                FFAppState().userChoosenEvent,
                ParamType.String,
              ),
            }.withoutNulls,
          ),
        ),
        // Profile keeps its back arrow, so it is pushed.
        AppNavTab(
          icon: Icons.person,
          label: 'Profile',
          onSelect: (context) =>
              context.pushNamed(UserProfilePageWidget.routeName),
        ),
      ],
    );
  }
}
