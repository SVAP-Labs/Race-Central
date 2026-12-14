import '/auth/firebase_auth/auth_util.dart';
import '/backend/supabase/driver_race_history.dart';
import '/backend/supabase/supabase.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/event_cover_image.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/pages/user_pages/race_history/race_history_widgets.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'past_event_page_model.dart';
export 'past_event_page_model.dart';

/// HI1 (2026-12-13): one past event of the driver, read-only. Shows the event,
/// the driver's entry and results, and the event info tiles of Race Day
/// (Schedule, Entry List, Race Results, Track Info, Notice Board,
/// Regulations). No scrutiny, tyres, live timing / stream, payment or
/// registration entry points.
class PastEventPageWidget extends StatefulWidget {
  const PastEventPageWidget({super.key, required this.registrationId});

  /// `event_registrations.id` of the driver's past entry (route param, so a
  /// browser refresh reloads the same entry).
  final String? registrationId;

  static String routeName = 'pastEventPage';
  static String routePath = '/past-event';

  @override
  State<PastEventPageWidget> createState() => _PastEventPageWidgetState();
}

class _PastEventPageWidgetState extends State<PastEventPageWidget> {
  late PastEventPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => PastEventPageModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await _model.entry.refresh();
      if (mounted) {
        safeSetState(() {});
      }
    } on Exception {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  Widget _scrollable(Widget child) => PullToRefresh(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 32.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720.0),
              child: child,
            ),
          ),
        ),
      );

  // ---- Tiles: the same navigation calls as Race Day's tiles. ---------------

  void _openSchedule(EventsRow event) {
    FFAppState().userChoosenEvent = event.eventUid!;
    safeSetState(() {});

    context.pushNamed(
      SchedulePageWidget.routeName,
      queryParameters: {
        'eventName': serializeParam(
          event.eventName,
          ParamType.String,
        ),
        'eventID': serializeParam(
          event.eventUid,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  void _openEntryList(RaceHistoryEntry entry) {
    context.pushNamed(
      OfEntryListPageWidget.routeName,
      queryParameters: {
        'eventID': serializeParam(
          entry.event.eventUid,
          ParamType.String,
        ),
        'eventName': serializeParam(
          entry.event.eventName,
          ParamType.String,
        ),
        'category': serializeParam(
          entry.registration.category,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  void _openResults(EventsRow event) {
    context.pushNamed(
      RaceResultsWidget.routeName,
      queryParameters: {
        'eventID': serializeParam(
          event.eventUid,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  void _openTrackInfo(EventsRow event) {
    context.pushNamed(
      TrackdetailsWidget.routeName,
      queryParameters: {
        'trackID': serializeParam(
          event.trackDetails,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  void _openNoticeBoard(EventsRow event) {
    context.pushNamed(
      NoticeBoardPageWidget.routeName,
      queryParameters: {
        'eventId': serializeParam(
          event.eventUid,
          ParamType.String,
        ),
        'eventName': serializeParam(
          event.eventName,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  void _openRegulations(EventsRow event) {
    context.pushNamed(
      RegulationsPageWidget.routeName,
      queryParameters: {
        'championshipId': serializeParam(
          event.eventChampionship,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  Widget _tile(String text, IconData icon, VoidCallback onPressed) =>
      PastEventTile(text: text, icon: icon, onPressed: onPressed);

  // Icons match Race Day's tiles.
  Widget _tiles(RaceHistoryEntry entry) {
    final event = entry.event;
    final tiles = [
      _tile('Schedule', Icons.event_rounded, () => _openSchedule(event)),
      _tile('Entry List', Icons.list_alt_rounded, () => _openEntryList(entry)),
      _tile('Race Results', Icons.emoji_events, () => _openResults(event)),
      _tile('Track Info', Icons.map_rounded, () => _openTrackInfo(event)),
      _tile('Notice Board', Icons.campaign, () => _openNoticeBoard(event)),
      _tile('Regulations', Icons.description_rounded,
          () => _openRegulations(event)),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final columns = constraints.maxWidth >= 560.0 ? 3 : 2;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final t in tiles) SizedBox(width: width, child: t),
        ],
      );
    });
  }

  Widget _header(RaceHistoryEntry entry) {
    final theme = FlutterFlowTheme.of(context);
    final event = entry.event;
    final championship = entry.championship?.chshipName?.trim() ?? '';
    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          EventCoverImage(url: event.eventCoverImage, height: 160.0),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  valueOrDash(event.eventName),
                  style: theme.titleLarge.override(
                    color: theme.primaryText,
                    letterSpacing: 0.0,
                  ),
                ),
                if (championship.isNotEmpty) ...[
                  const SizedBox(height: 2.0),
                  Text(
                    championship,
                    style: theme.bodyMedium.override(
                      color: theme.secondaryText,
                      letterSpacing: 0.0,
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                HistoryInfoLine(
                  icon: Icons.calendar_today,
                  text: historyDateRange(
                      event.eventStartDate, event.eventEndDate),
                ),
                const SizedBox(height: 4.0),
                HistoryInfoLine(
                  icon: Icons.location_on,
                  text: valueOrDash(event.raceEventLocation),
                ),
                const SizedBox(height: 12.0),
                HistoryEntryDetails(entry: entry),
                const SizedBox(height: 16.0),
                Text(
                  'Your Results',
                  style: theme.titleSmall.override(
                    color: theme.tertiary,
                    letterSpacing: 0.0,
                  ),
                ),
                const SizedBox(height: 8.0),
                HistoryResultsView(results: entry.results),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(RaceHistoryEntry entry) => _scrollable(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(entry),
          const SizedBox(height: 16.0),
          _tiles(entry),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final registrationId = widget.registrationId?.trim() ?? '';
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
          kPastEventTitle,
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
        // No id -> no query (E1 rule of the event info pages).
        child: !hasEventInfoId(registrationId)
            ? const EventInfoMessageBody(child: EventInfoMissingState())
            : AuthUserStreamWidget(
                builder: (context) => FutureBuilder<RaceHistoryEntry?>(
                  future: _model.entry.forKey(
                    '${valueOrDefault(currentUserDocument?.supaBaseUID, '')}'
                    '$kPastEventKeySeparator$registrationId',
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _scrollable(AppErrorState(
                        onRetry: () => safeSetState(_model.entry.retry),
                      ));
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const EventInfoLoading(skeleton: false);
                    }
                    final entry = snapshot.data;
                    // Not this driver's approved past entry -> nothing shown.
                    if (entry == null) {
                      return _scrollable(const EventInfoMissingState());
                    }
                    return _body(entry);
                  },
                ),
              ),
      ),
    );
  }
}
