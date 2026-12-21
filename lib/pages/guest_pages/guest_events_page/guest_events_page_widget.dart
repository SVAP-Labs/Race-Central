import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/event_visuals.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/pages/user_pages/driver_home_page/driver_home_widgets.dart';
import '/pages/user_pages/event_display.dart';
import '/pages/user_pages/user_events_list_page/event_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';

const _kLoginToRegister = 'Log in to Register';

/// Read-only events list for people who are not logged in (guest mode),
/// opened with "Skip" on the login screen. Same look as the driver's Home.
///
/// App Review guideline 5.1.1(v): browsing public events must not require an
/// account. Guests see EVERY public event (no event code; user 2026-12-22):
/// its cover image, name, dates and place. Registering needs an account, so
/// every event offers "Log in to Register" and shows no registration status.
class GuestEventsPageWidget extends StatefulWidget {
  const GuestEventsPageWidget({super.key});

  static String routeName = 'guestEvents';
  static String routePath = '/guest-events';

  @override
  State<GuestEventsPageWidget> createState() => _GuestEventsPageWidgetState();
}

class _GuestEventsPageWidgetState extends State<GuestEventsPageWidget> {
  late Future<List<EventsRow>> _eventsFuture;

  @override
  void initState() {
    super.initState();
    _eventsFuture = _loadEvents();
  }

  /// Public events only, earliest start date first.
  Future<List<EventsRow>> _loadEvents() async {
    final rows = await SupaFlow.client
        .from('events')
        .select()
        .eq('is_public', true)
        .order('eventStartDate', ascending: true);
    return rows.map((row) => EventsRow(row)).toList();
  }

  Future<void> _refresh() async {
    final future = _loadEvents();
    setState(() => _eventsFuture = future);
    await future.catchError((_) => <EventsRow>[]);
  }

  /// Back to the login screen this page was opened from with "Skip"; opens
  /// login fresh when there is nothing to go back to (e.g. a direct web link).
  void _openLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(Auth2LoginWidget.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      backgroundColor: theme.primaryBackground,
      body: FutureBuilder<List<EventsRow>>(
        future: _eventsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done &&
              !snapshot.hasData) {
            return Center(
              child: SpinKitWave(color: theme.primary, size: 40.0),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppErrorState(onRetry: _refresh),
                    TextButton(
                      onPressed: _openLogin,
                      child: const Text('Log in'),
                    ),
                  ],
                ),
              ),
            );
          }
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: PullToRefresh(
              onRefresh: _refresh,
              child: GuestEventsContent(
                events: snapshot.data ?? const [],
                onLogin: _openLogin,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The scrolling page: banner of current events, then every public event.
class GuestEventsContent extends StatefulWidget {
  const GuestEventsContent({
    super.key,
    required this.events,
    required this.onLogin,
  });

  final List<EventsRow> events;
  final VoidCallback onLogin;

  @override
  State<GuestEventsContent> createState() => _GuestEventsContentState();
}

class _GuestEventsContentState extends State<GuestEventsContent> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final events = currentEventsFirst(widget.events);
    return SingleChildScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          FeaturedEventsBanner(
            events: featuredEvents(widget.events),
            scroll: _scroll,
            loginLabel: _kLoginToRegister,
            onLogin: widget.onLogin,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640.0),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.0, 28.0, 20.0,
                  28.0 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'All Events',
                    style: theme.headlineSmall.override(
                      font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                      color: theme.tertiary,
                      fontSize: 22.0,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (events.isEmpty)
                    const AppEmptyState(
                      icon: Icons.event_available_rounded,
                      title: 'No events yet',
                      message:
                          'New events will appear here as soon as organisers publish them. Pull down to refresh.',
                    ),
                  for (var i = 0; i < events.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: EventCard(
                        event: events[i],
                        buttons: [
                          EventButton(
                            text: _kLoginToRegister,
                            kind: EventButtonKind.primary,
                            onPressed: () async => widget.onLogin(),
                          ),
                        ],
                      ),
                    ).listEntrance(context, i),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
