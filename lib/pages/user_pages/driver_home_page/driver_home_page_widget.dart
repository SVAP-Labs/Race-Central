import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/push/push_notifications.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/driver_events.dart';
import '/backend/supabase/event_codes.dart';
import '/backend/supabase/supabase.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/pages/components/driver_nav_bar/driver_nav_bar_widget.dart';
import '/pages/user_pages/event_actions.dart';
import '/pages/user_pages/event_display.dart';
import 'driver_home_widgets.dart';
import 'event_code_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

/// The driver's Home: featured events banner, all events in a sideways row,
/// and shortcuts to the Race Day pages of the driver's approved event.
class DriverHomePageWidget extends StatefulWidget {
  const DriverHomePageWidget({super.key});

  static String routeName = 'driverHomePage';
  static String routePath = '/driver-home';

  @override
  State<DriverHomePageWidget> createState() => _DriverHomePageWidgetState();
}

class _DriverHomePageWidgetState extends State<DriverHomePageWidget> {
  final _scroll = ScrollController();
  final _entries = DriverEntriesLoader();
  late Stream<DriverEvents> _events = _newEventsStream();

  Stream<DriverEvents> _newEventsStream() => driverEventsStream(
        currentUserUid,
        codes: FFAppState().eventCodes,
        registeredEventIds: () => registeredEventIdsFrom(_entries
            .forDriver(valueOrDefault(currentUserDocument?.supaBaseUID, ''))
            .then((entries) => [for (final e in entries) e.registration])),
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (currentUserDocument?.role == UserRole.Driver && mounted) {
        // N1: notification permission + device token (once per app start).
        unawaited(PushNotifications.setUpForDriver(context));
      }
    });
  }

  @override
  void didUpdateWidget(covariant DriverHomePageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Shown again (this State is reused): the driver's entries may have
    // changed in a form.
    _entries.invalidate();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reloadEvents() => setState(() => _events = _newEventsStream());

  /// Checks a typed event code and saves it; returns the problem, if any.
  Future<String?> _addCode(String typed) async {
    final code = normalizeEventCode(typed);
    if (code.isEmpty) {
      return 'Please enter an event code.';
    }
    if (FFAppState().eventCodes.contains(code)) {
      return 'You have already added this code.';
    }
    const unknown =
        "This code isn't valid. Please check it with your organiser.";
    if (!isEventCodeFormat(code)) {
      return unknown;
    }
    final List<UnlockedChampionship> found;
    try {
      found = await findChampionships([code]);
    } on Exception {
      return "Couldn't check the code. Please check your connection.";
    }
    if (found.isEmpty) {
      return unknown;
    }
    FFAppState().eventCodes = [...FFAppState().eventCodes, code];
    if (mounted) {
      _reloadEvents();
      showAppMessage(context, 'Event code added.',
          type: AppMessageType.success);
    }
    return null;
  }

  void _removeCode(UnlockedChampionship championship) {
    FFAppState().eventCodes = [
      for (final code in FFAppState().eventCodes)
        if (code != championship.code) code,
    ];
    _reloadEvents();
  }

  /// The code box as a sheet; closes once a code was added or removed.
  Future<void> _openCodeSheet(EventAccess access) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              16.0,
              16.0,
              16.0,
              16.0 +
                  MediaQuery.viewInsetsOf(sheet).bottom +
                  MediaQuery.viewPaddingOf(sheet).bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560.0),
              child: EventCodeCard(
                unlocked: access.unlocked,
                onAdd: (typed) async {
                  final problem = await _addCode(typed);
                  if (problem == null && sheet.mounted) {
                    Navigator.pop(sheet);
                  }
                  return problem;
                },
                onRemove: (championship) {
                  _removeCode(championship);
                  Navigator.pop(sheet);
                },
              ),
            ),
          ),
        ),
      );

  Future<void> _refresh() async {
    try {
      await _entries.refresh();
      if (mounted) {
        _reloadEvents();
      }
    } on Exception {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      backgroundColor: theme.primaryBackground,
      body: Stack(
        children: [
          StreamBuilder<DriverEvents>(
            stream: _events,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) {
                return Center(
                  child: snapshot.hasError
                      ? SingleChildScrollView(
                          child: AppErrorState(onRetry: _reloadEvents),
                        )
                      : SpinKitWave(color: theme.primary, size: 40.0),
                );
              }
              return AnnotatedRegion<SystemUiOverlayStyle>(
                // Light status bar icons over the photo.
                value: SystemUiOverlayStyle.light,
                child: _content(context, data.events, data.access),
              );
            },
          ),
          const DriverNavBarWidget(current: DriverTab.home),
        ],
      ),
    );
  }

  Widget _content(
      BuildContext context, List<EventsRow> events, EventAccess access) {
    return PullToRefresh(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            FeaturedEventsBanner(
              events: featuredEvents(events),
              needsCode: events.isEmpty && access.unlocked.isEmpty,
              // With no events the box itself is right below the banner.
              onEventCode: events.isEmpty ? null : () => _openCodeSheet(access),
              scroll: _scroll,
              onRegister: (event) => openEventRegistration(context, event),
              onView: (event) => openEventDetails(context, event),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kDriverHomeMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (events.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 0.0),
                      child: EventCodeCard(
                        unlocked: access.unlocked,
                        onAdd: _addCode,
                        onRemove: _removeCode,
                      ),
                    )
                  else
                    ..._eventsRail(context, events),
                  _raceDay(context),
                ],
              ),
            ),
            // Room for the floating bottom bar.
            SizedBox(height: 120.0 + MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }

  List<Widget> _eventsRail(BuildContext context, List<EventsRow> events) {
    final ordered = currentEventsFirst(events);
    final textScale =
        (MediaQuery.textScalerOf(context).scale(16.0) / 16.0).clamp(1.0, 2.5);
    return [
      const SizedBox(height: 28.0),
      HomeSectionHeader(
        title: 'Events',
        subtitle: 'Your championships',
        linkLabel: 'See All',
        onLink: () => context.goNamed(
          UserEventsListPageWidget.routeName,
          queryParameters: {
            'upcoming': serializeParam(true, ParamType.bool),
          }.withoutNulls,
        ),
      ),
      const SizedBox(height: 16.0),
      SizedBox(
        height: 90.0 + 110.0 * textScale,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          itemCount: ordered.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14.0),
          itemBuilder: (context, index) => EventRailCard(
            event: ordered[index],
            onTap: () => openEventDetails(context, ordered[index]),
          ),
        ),
      ),
    ];
  }

  /// Hidden until the driver has an approved entry (nothing to open before).
  Widget _raceDay(BuildContext context) => AuthUserStreamWidget(
        builder: (context) => FutureBuilder<List<DriverEntry>>(
          future: _entries
              .forDriver(valueOrDefault(currentUserDocument?.supaBaseUID, '')),
          builder: (context, snapshot) {
            final entry = raceDayEntry(
              snapshot.data ?? const [],
              chosenEventId: FFAppState().userChoosenEvent,
            );
            if (entry == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                const SizedBox(height: 28.0),
                HomeSectionHeader(
                  title: 'Race Day',
                  subtitle: entry.event!.eventName ?? '',
                  linkLabel: 'Open',
                  onLink: () => openRaceDay(context, entry.event!),
                ),
                const SizedBox(height: 16.0),
                RaceDayShortcutGrid(
                  onOpen: (shortcut) =>
                      openRaceDayShortcut(context, shortcut, entry),
                ),
              ],
            ).listEntrance(context, 0);
          },
        ),
      );
}
