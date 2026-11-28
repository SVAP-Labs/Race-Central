import '/components/app_nav_bar.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'scruitneer_nav_bar_model.dart';
export 'scruitneer_nav_bar_model.dart';

/// Scrutineer tabs that are pages of their own (Profile is pushed, not a tab).
enum ScrutineerTab { scrutiny, sealing }

class ScruitneerNavBarWidget extends StatefulWidget {
  const ScruitneerNavBarWidget({super.key, this.current});

  /// Tab of the page showing this bar; tapping it again does nothing.
  final ScrutineerTab? current;

  @override
  State<ScruitneerNavBarWidget> createState() => _ScruitneerNavBarWidgetState();
}

class _ScruitneerNavBarWidgetState extends State<ScruitneerNavBarWidget> {
  late ScruitneerNavBarModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ScruitneerNavBarModel());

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
          icon: Icons.event_note_sharp,
          label: 'Scrutiny',
          onSelect: (context) =>
              context.goNamed(ScruitneerLandingWidget.routeName),
        ),
        AppNavTab(
          icon: Icons.sell,
          label: 'Sealing',
          onSelect: (context) => context.goNamed(SealingSearchWidget.routeName),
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
