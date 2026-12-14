import '/auth/firebase_auth/auth_util.dart';
import '/backend/supabase/driver_race_history.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/app_skeleton.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/race_history/past_event_page/past_event_page_widget.dart';
import '/pages/user_pages/race_history/race_history_widgets.dart';
import 'package:flutter/material.dart';
import 'race_history_page_model.dart';
export 'race_history_page_model.dart';

/// HI1 (2026-12-13): the driver's past races, newest first, grouped by
/// season. Opened from Race Day only. Read-only: a card opens the past event
/// page, never a registration form.
class RaceHistoryPageWidget extends StatefulWidget {
  const RaceHistoryPageWidget({super.key});

  static String routeName = 'raceHistoryPage';
  static String routePath = '/race-history';

  @override
  State<RaceHistoryPageWidget> createState() => _RaceHistoryPageWidgetState();
}

class _RaceHistoryPageWidgetState extends State<RaceHistoryPageWidget> {
  late RaceHistoryPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RaceHistoryPageModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Pull-to-refresh: reloads; keeps the list if it fails.
  Future<void> _refresh() async {
    try {
      await _model.history.refresh();
      if (mounted) {
        safeSetState(() {});
      }
    } on Exception {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  void _openPastEvent(RaceHistoryEntry entry) {
    final id = entry.registration.id;
    if (id == null) {
      return;
    }
    context.pushNamed(
      PastEventPageWidget.routeName,
      queryParameters: {
        'registrationId': serializeParam(id, ParamType.String),
      }.withoutNulls,
    );
  }

  Widget _scrollable(Widget child) => PullToRefresh(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 32.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720.0),
              child: child,
            ),
          ),
        ),
      );

  Widget _list(List<RaceHistoryEntry> entries) {
    if (entries.isEmpty) {
      return _scrollable(const AppEmptyState(
        icon: Icons.history_rounded,
        title: kRaceHistoryEmptyTitle,
        message: kRaceHistoryEmptyMessage,
      ));
    }
    var index = 0;
    final children = <Widget>[];
    for (final season in groupRaceHistoryBySeason(entries)) {
      children.add(RaceHistorySeasonHeader(season: season.season));
      for (final entry in season.entries) {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: RaceHistoryCard(
            key: ValueKey(entry.registration.id),
            entry: entry,
            onTap: () => _openPastEvent(entry),
          ).listEntrance(context, index++),
        ));
      }
    }
    return _scrollable(Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: theme.primaryBackground,
      appBar: AppBar(
        backgroundColor: theme.secondaryBackground,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: theme.primaryText, size: 24.0),
          onPressed: () => context.safePop(),
        ),
        title: Text(
          kRaceHistoryTitle,
          style: theme.titleLarge.override(
            color: theme.primaryText,
            letterSpacing: 0.0,
          ),
        ),
        centerTitle: true,
        elevation: 2.0,
      ),
      body: SafeArea(
        top: true,
        child: AuthUserStreamWidget(
          builder: (context) => FutureBuilder<List<RaceHistoryEntry>>(
            future: _model.history
                .forKey(valueOrDefault(currentUserDocument?.supaBaseUID, '')),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _scrollable(AppErrorState(
                  onRetry: () => safeSetState(_model.history.retry),
                ));
              }
              if (!snapshot.hasData) {
                return const AppSkeletonList();
              }
              return _list(snapshot.data!);
            },
          ),
        ),
      ),
    );
  }
}
