import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/push/push_notifications.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/driver_events.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/event_visuals.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/components/driver_nav_bar/driver_nav_bar_widget.dart';
import '/pages/user_pages/event_display.dart';
import 'event_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'user_events_list_page_model.dart';
export 'user_events_list_page_model.dart';

/// The driver's Events page: the driver's own registrations (Registered,
/// first: Home already shows the events) and all events (Upcoming).
class UserEventsListPageWidget extends StatefulWidget {
  const UserEventsListPageWidget({super.key, this.showUpcoming = false});

  /// Opens on the Upcoming tab (Home's "See All") instead of Registered.
  final bool showUpcoming;

  static String routeName = 'userEventsListPage';
  static String routePath = '/user-events-list';

  @override
  State<UserEventsListPageWidget> createState() =>
      _UserEventsListPageWidgetState();
}

class _UserEventsListPageWidgetState extends State<UserEventsListPageWidget>
    with TickerProviderStateMixin {
  late UserEventsListPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => UserEventsListPageModel());

    _model.tabBarController = TabController(
      vsync: this,
      length: 2,
      initialIndex: widget.showUpcoming ? 1 : 0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      safeSetState(() {});
      if (currentUserDocument?.role == UserRole.Driver && mounted) {
        // N1: notification permission + device token (once per app start).
        unawaited(PushNotifications.setUpForDriver(context));
      }
    });
  }

  @override
  void didUpdateWidget(covariant UserEventsListPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Shown again (e.g. go back from a form reuses this State): reload the
    // entries so a just-submitted registration shows its new status.
    _model.entries.invalidate();
    if (widget.showUpcoming && !oldWidget.showUpcoming) {
      _model.tabBarController!.index = 1;
    }
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Pull-to-refresh (both tabs): re-subscribes the events list and reloads
  /// the driver's registrations; keeps the lists if reloading fails.
  Future<void> _refreshPage() async {
    try {
      await _model.entries.refresh();
      if (mounted) {
        safeSetState(() => _model.userEventsListPageSupabaseStream = null);
      }
    } on Exception {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  Stream<DriverEvents> _newEventsStream() => driverEventsStream(
        currentUserUid,
        codes: FFAppState().eventCodes,
        registeredEventIds: () => registeredEventIdsFrom(_model.entries
            .forDriver(valueOrDefault(currentUserDocument?.supaBaseUID, ''))
            .then((entries) => [for (final e in entries) e.registration])),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: theme.primaryBackground,
        body: Stack(
          children: [
            Column(
              children: [
                EventsHeader(controller: _model.tabBarController!),
                Expanded(
                  // Above the tabs: a tab is rebuilt from scratch when it is
                  // shown again, and the stream can only be listened to once.
                  child: StreamBuilder<DriverEvents>(
                    stream: _model.userEventsListPageSupabaseStream ??=
                        _newEventsStream(),
                    builder: (context, snapshot) => TabBarView(
                      controller: _model.tabBarController,
                      children: [
                        _registeredTab(context),
                        _upcomingTab(context, snapshot),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            wrapWithModel(
              model: _model.driverNavBarModel,
              updateCallback: () => safeSetState(() {}),
              child: const DriverNavBarWidget(current: DriverTab.events),
            ),
          ],
        ),
      ),
    );
  }

  Widget _spinner(BuildContext context) => Center(
        child: SpinKitWave(
          color: FlutterFlowTheme.of(context).primary,
          size: 40.0,
        ),
      );

  /// Pull-to-refresh list, phone-width on wide screens, clear of the bar.
  Widget _list(BuildContext context, List<Widget> children) => PullToRefresh(
        onRefresh: _refreshPage,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth > 640.0
                ? (constraints.maxWidth - 600.0) / 2
                : 20.0;
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                side,
                20.0,
                side,
                120.0 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: children.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16.0),
              itemBuilder: (context, index) => children[index],
            );
          },
        ),
      );

  Widget _upcomingTab(
      BuildContext context, AsyncSnapshot<DriverEvents> snapshot) {
    final events = snapshot.data?.events;
    if (events == null) {
      return snapshot.hasError
          ? _list(context, [
              AppErrorState(
                onRetry: () => safeSetState(
                    () => _model.userEventsListPageSupabaseStream = null),
              ),
            ])
          : _spinner(context);
    }
    if (events.isEmpty) {
      if (snapshot.data!.access.unlocked.isEmpty) {
        return _list(context, const [
          AppEmptyState(
            icon: Icons.lock_open_rounded,
            title: 'No events to show',
            message:
                'Enter the event code from your organiser on the Home page to see their events.',
          ),
        ]);
      }
      return _list(context, const [
        AppEmptyState(
          icon: Icons.event_available_rounded,
          title: 'No events open right now',
          message:
              'New events will appear here as soon as organisers publish them. Pull down to refresh.',
        ),
      ]);
    }
    return _list(context, [
      for (final event in currentEventsFirst(events))
        UpcomingEventCard(key: ValueKey(event.eventUid), event: event),
    ]);
  }

  Widget _registeredTab(BuildContext context) => AuthUserStreamWidget(
        builder: (context) => FutureBuilder<List<DriverEntry>>(
          future: _model.entries
              .forDriver(valueOrDefault(currentUserDocument?.supaBaseUID, '')),
          builder: (context, snapshot) {
            final entries = snapshot.data;
            if (entries == null) {
              return snapshot.hasError
                  ? _list(context, [
                      AppErrorState(
                        onRetry: () =>
                            safeSetState(() => _model.entries.invalidate()),
                      ),
                    ])
                  : _spinner(context);
            }
            if (entries.isEmpty) {
              return _list(context, const [
                AppEmptyState(
                  icon: Icons.how_to_reg_rounded,
                  title: "You haven't registered yet",
                  message: 'Find an event in Upcoming and tap Register Now.',
                ),
              ]);
            }
            return _list(context, [
              for (final entry in entries)
                if (entry.event != null) RegisteredEventCard(entry: entry),
            ]);
          },
        ),
      );
}

/// Navy page header with the Registered / Upcoming switch; the gold pill
/// slides with the tabs.
class EventsHeader extends StatelessWidget {
  const EventsHeader({super.key, required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final tabStyle = theme.titleSmall.override(
      font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
      fontSize: 15.0,
      letterSpacing: 0.0,
      fontWeight: FontWeight.w600,
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: brandNavy(context),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(32.0)),
      ),
      padding: EdgeInsets.fromLTRB(
          20.0, MediaQuery.paddingOf(context).top + 16.0, 20.0, 20.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Events',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.headlineLarge.override(
                        font: GoogleFonts.interTight(
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                        ),
                        color: Colors.white,
                        fontSize: 32.0,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const BrandLogo(),
                ],
              ),
              const SizedBox(height: 16.0),
              Container(
                height: 52.0,
                padding: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(26.0),
                ),
                child: TabBar(
                  controller: controller,
                  indicator: BoxDecoration(
                    color: theme.primary,
                    borderRadius: BorderRadius.circular(22.0),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  splashBorderRadius: BorderRadius.circular(22.0),
                  labelColor: theme.primaryText,
                  unselectedLabelColor: Colors.white,
                  labelStyle: tabStyle,
                  unselectedLabelStyle: tabStyle,
                  tabs: const [Tab(text: 'Registered'), Tab(text: 'Upcoming')],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
