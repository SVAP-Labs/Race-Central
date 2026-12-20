import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/event_cover_image.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'guest_events_helpers.dart';

/// Read-only events list for people who are not logged in (guest mode),
/// opened with "Skip" on the login screen.
///
/// App Review guideline 5.1.1(v): browsing public events must not require an
/// account. Guests see only each public event's cover image, name, dates and
/// place. Registering for an event needs an account, so every card
/// offers "Log in to register" instead of a registration button.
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

  /// Same filter and order as the logged-in "Upcoming Events" tab: public
  /// events only, earliest start date first.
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
      // Same banner header as the logged-in events list page.
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120.0),
        child: AppBar(
          backgroundColor: theme.primary,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            background: ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: Image.asset(
                'assets/images/Banner_Image.png',
                fit: BoxFit.fill,
              ),
            ),
          ),
          centerTitle: false,
          toolbarHeight: 80.0,
          elevation: 5.0,
        ),
      ),
      body: SafeArea(
        top: true,
        child: Column(
          children: [
            _GuestHeader(onLogin: _openLogin),
            Expanded(
              child: FutureBuilder<List<EventsRow>>(
                future: _eventsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return Center(
                      child: SpinKitWave(color: theme.primary, size: 40.0),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: SingleChildScrollView(
                        child: AppErrorState(onRetry: _refresh),
                      ),
                    );
                  }
                  final events = snapshot.data ?? const <EventsRow>[];
                  return PullToRefresh(
                    onRefresh: _refresh,
                    child: events.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16.0),
                            children: const [
                              AppEmptyState(
                                icon: Icons.event_available_rounded,
                                title: 'No events open right now',
                                message:
                                    'New events will appear here as soon as organisers publish them. Pull down to refresh.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16.0),
                            itemCount: events.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 16.0),
                            itemBuilder: (context, index) => GuestEventCard(
                              event: events[index],
                              onLoginToRegister: _openLogin,
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Heading under the banner: "List of events open" and a "Log in" link.
class _GuestHeader extends StatelessWidget {
  const _GuestHeader({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 8.0, 0.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'List of events open',
              style: theme.titleMedium.override(
                font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                color: theme.primaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onLogin,
            icon: Icon(Icons.login_rounded, size: 18.0, color: theme.tertiary),
            label: Text(
              'Log in',
              style: theme.titleSmall.override(
                color: theme.tertiary,
                letterSpacing: 0.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One event for guests. Matches the look of the logged-in events list card
/// (rounded card, 200 pt cover image, name, date and place rows) and adds a
/// metallic "Log in to register" button.
class GuestEventCard extends StatelessWidget {
  const GuestEventCard({
    super.key,
    required this.event,
    required this.onLoginToRegister,
  });

  final EventsRow event;
  final VoidCallback onLoginToRegister;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final dateLine = guestEventDateLine(
      event.eventStartDate,
      event.eventEndDate,
      (date) => dateTimeFormat('yMMMd', date),
    );
    final place = (event.raceEventLocation ?? '').trim();
    final detailStyle = theme.bodyMedium.override(
      font: GoogleFonts.inter(),
      color: theme.secondaryText,
      letterSpacing: 0.0,
    );

    return Card(
      clipBehavior: Clip.antiAliasWithSaveLayer,
      color: theme.secondaryBackground,
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: EventCoverImage(
              url: event.eventCoverImage,
              height: 200.0,
              fit: BoxFit.fill,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valueOrDefault<String>(event.eventName, 'Event'),
                  style: theme.titleLarge.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    fontSize: 16.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (dateLine != null)
                  _DetailRow(
                    icon: Icons.calendar_today,
                    text: dateLine,
                    style: detailStyle,
                    topPadding: 8.0,
                  ),
                if (place.isNotEmpty)
                  _DetailRow(
                    icon: Icons.location_on,
                    text: place,
                    style: detailStyle,
                    topPadding: 4.0,
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: _MetallicButton(
                    text: 'Log in to register',
                    icon: Icons.login_rounded,
                    onPressed: onLoginToRegister,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Brushed-metal button that matches the Race Central banner: silver face,
/// gold edge, dark label. Colours come from theme tokens only.
class _MetallicButton extends StatelessWidget {
  const _MetallicButton({
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  final String text;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final radius = BorderRadius.circular(12.0);
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: Ink(
          height: 46.0,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: theme.primary, width: 1.5),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.secondaryBackground,
                theme.alternate,
                theme.accent2.withValues(alpha: 0.55),
                theme.alternate,
                theme.secondaryBackground,
              ],
              stops: const [0.0, 0.35, 0.5, 0.75, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: theme.primary.withValues(alpha: 0.35),
                blurRadius: 6.0,
                offset: const Offset(0.0, 2.0),
              ),
            ],
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            splashColor: theme.primary.withValues(alpha: 0.25),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18.0, color: theme.accent3),
                const SizedBox(width: 8.0),
                Text(
                  text,
                  style: theme.titleSmall.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w700),
                    color: theme.accent3,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.text,
    required this.style,
    required this.topPadding,
  });

  final IconData icon;
  final String text;
  final TextStyle style;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Row(
        children: [
          Icon(icon, color: FlutterFlowTheme.of(context).accent2, size: 16.0),
          const SizedBox(width: 8.0),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
