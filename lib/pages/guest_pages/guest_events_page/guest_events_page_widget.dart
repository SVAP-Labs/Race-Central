import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/event_cover_image.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'guest_events_helpers.dart';

/// Read-only events list for people who are not logged in (guest mode).
///
/// App Review guideline 5.1.1(v): browsing public events must not require an
/// account. Guests see only each public event's cover image, name, type,
/// dates and place. Registering for an event needs an account, so every card
/// offers "Log in to register" instead of a registration button.
class GuestEventsPageWidget extends StatefulWidget {
  const GuestEventsPageWidget({super.key});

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

  void _openLogin() => context.pushNamed(Auth2LoginWidget.routeName);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      backgroundColor: theme.primaryBackground,
      appBar: AppBar(
        backgroundColor: theme.primary,
        automaticallyImplyLeading: false,
        title: Text(
          'Race Central',
          style: theme.titleLarge.override(
            font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
            color: theme.info,
            letterSpacing: 0.0,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _openLogin,
            child: Text(
              'Log in',
              style: theme.titleSmall.override(
                color: theme.info,
                letterSpacing: 0.0,
              ),
            ),
          ),
        ],
        centerTitle: false,
        elevation: 2.0,
      ),
      body: SafeArea(
        top: true,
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
    );
  }
}

/// One event for guests. Matches the look of the logged-in events list card
/// (rounded card, 200 pt cover image, name, date and place rows) and adds the
/// event type plus a "Log in to register" button.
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
    final typeLabel = guestEventTypeLabel(event.eventType);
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
                if (typeLabel != null)
                  _DetailRow(
                    icon: Icons.sports_motorsports_rounded,
                    text: typeLabel,
                    style: detailStyle,
                    topPadding: 8.0,
                  ),
                if (dateLine != null)
                  _DetailRow(
                    icon: Icons.calendar_today,
                    text: dateLine,
                    style: detailStyle,
                    topPadding: typeLabel == null ? 8.0 : 4.0,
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
                  child: FFButtonWidget(
                    onPressed: onLoginToRegister,
                    text: 'Log in to register',
                    icon: const Icon(Icons.login_rounded, size: 18.0),
                    options: FFButtonOptions(
                      width: double.infinity,
                      height: 44.0,
                      padding: EdgeInsets.zero,
                      iconColor: theme.info,
                      color: theme.primary,
                      textStyle: theme.titleSmall.override(
                        color: theme.info,
                        letterSpacing: 0.0,
                      ),
                      elevation: 0.0,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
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
