import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/event_visuals.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/pages/user_pages/event_display.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'event_details_model.dart';
export 'event_details_model.dart';

/// "View Event" sheet: the event's name, cover and dates, with links to its
/// info pages. As tall as its content; scrolls when the window is too short.
class EventDetailsWidget extends StatefulWidget {
  const EventDetailsWidget({
    super.key,
    required this.pEventUD,
    required this.pChmpshipID,
    required this.eventpColour,
    required this.eventpText,
  });

  final String? pEventUD;
  final String? pChmpshipID;
  final String? eventpColour;
  final String? eventpText;

  @override
  State<EventDetailsWidget> createState() => _EventDetailsWidgetState();
}

class _EventDetailsWidgetState extends State<EventDetailsWidget> {
  late EventDetailsModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  /// Event row, loaded once (E7); replaced by Retry.
  Future<List<EventsRow>>? _eventFuture;

  Future<List<EventsRow>> _loadEvent() => EventsTable().queryRows(
        queryFn: (q) => q.eq('event_uid', widget.pEventUD!),
        limit: 1,
      );

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => EventDetailsModel());
    if (hasEventInfoId(widget.pEventUD)) {
      _eventFuture = _loadEvent();
    }
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).primaryBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
      ),
      // E1: no event id -> no query (a null id would drop the filter).
      child: _eventFuture == null
          ? const EventInfoMessageBody(child: EventInfoMissingState())
          : FutureBuilder<List<EventsRow>>(
              future: _eventFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EventInfoMessageBody(
                    child: EventInfoErrorState(
                      onRetry: () =>
                          safeSetState(() => _eventFuture = _loadEvent()),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const SizedBox(
                    height: 320.0,
                    child: EventInfoLoading(skeleton: false),
                  );
                }
                // Event not found (deleted, or the lookup failed): a message
                // instead of a null crash further down.
                if (snapshot.data!.isEmpty) {
                  return const EventInfoMessageBody(
                    child: AppEmptyState(
                      icon: Icons.event_busy_rounded,
                      title: 'Event not available',
                      message:
                          'This event could not be loaded. Please try again later.',
                    ),
                  );
                }
                return EventDetailsContent(event: snapshot.data!.first);
              },
            ),
    );
  }
}

/// The loaded sheet: whole cover, name, dates, then two columns of slim
/// buttons (user 2026-12-22: no tiles here).
class EventDetailsContent extends StatelessWidget {
  const EventDetailsContent({super.key, required this.event});

  final EventsRow event;

  void _open(BuildContext context, String route, Map<String, String?> params) =>
      context.pushNamed(
        route,
        queryParameters: {
          for (final MapEntry(:key, :value) in params.entries)
            key: serializeParam(value, ParamType.String),
        }.withoutNulls,
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final eventId = {'eventID': event.eventUid};
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20.0, 20.0, 20.0, 24.0 + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24.0),
            // The covers' own shape, so sponsor logos are never cut off.
            child: AspectRatio(
              aspectRatio: 585 / 310,
              child: EventPhoto(url: event.eventCoverImage),
            ),
          ),
          const SizedBox(height: 10.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 9.0),
                  child: SelectionArea(
                    child: Text(
                      valueOrDash(event.eventName),
                      style: theme.headlineSmall.override(
                        font:
                            GoogleFonts.interTight(fontWeight: FontWeight.w600),
                        color: theme.tertiary,
                        fontSize: 22.0,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w600,
                        lineHeight: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close',
                style: IconButton.styleFrom(
                  backgroundColor: theme.secondaryBackground,
                  side: BorderSide(color: theme.alternate),
                  minimumSize: const Size.square(44.0),
                ),
                icon: Icon(Icons.close_rounded, color: theme.primaryText),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 20.0, color: theme.tertiary),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  eventDateRange(event.eventStartDate, event.eventEndDate) ??
                      kMissingValue,
                  style: theme.bodyLarge.override(
                    font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _LinkButton(
                      icon: Icons.event_rounded,
                      label: 'Schedule',
                      onTap: () => _open(context, SchedulePageWidget.routeName,
                          {'eventName': event.eventName, ...eventId}),
                    ),
                    _LinkButton(
                      icon: Icons.emoji_events,
                      label: 'Race Results',
                      onTap: () =>
                          _open(context, RaceResultsWidget.routeName, eventId),
                    ),
                    _LinkButton(
                      icon: Icons.live_tv,
                      label: 'Live Stream',
                      onTap: () => _open(
                          context, StreamingPageWidget.routeName, eventId),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  children: [
                    _LinkButton(
                      icon: Icons.map_rounded,
                      label: 'Track Info',
                      onTap: () => _open(context, TrackdetailsWidget.routeName,
                          {'trackID': event.trackDetails}),
                    ),
                    _LinkButton(
                      icon: Icons.description_rounded,
                      label: 'Regulations',
                      onTap: () => _open(
                          context,
                          RegulationsPageWidget.routeName,
                          {'championshipId': event.eventChampionship}),
                    ),
                    if (kShowLiveTimingInEventDetails &&
                        (event.eventLiveTimingLink ?? '').isNotEmpty)
                      _LinkButton(
                        icon: Icons.timer_sharp,
                        label: 'Live Timing',
                        onTap: () => _open(
                            context, LiveTimingViewWidget.routeName, eventId),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Slim white button with the icon beside the text.
class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18.0, color: theme.tertiary),
        // Shrinks instead of breaking a word on a narrow phone.
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: theme.titleSmall.override(
              font: GoogleFonts.interTight(fontWeight: FontWeight.w500),
              color: theme.primaryText,
              fontSize: 14.0,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.secondaryBackground,
          surfaceTintColor: Colors.transparent,
          shadowColor: theme.tertiary.withValues(alpha: 0.35),
          elevation: 3.0,
          minimumSize: const Size(double.infinity, 40.0),
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          side: BorderSide(color: theme.alternate),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.0),
          ),
        ),
      ),
    );
  }
}
