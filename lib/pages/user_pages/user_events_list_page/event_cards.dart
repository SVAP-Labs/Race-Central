import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/supabase.dart';
import '/components/event_visuals.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/pages/user_pages/event_actions.dart';
import '/pages/user_pages/event_display.dart';
import '/pages/user_pages/event_registration_guard.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Events page, Upcoming tab: one public event.
class UpcomingEventCard extends StatelessWidget {
  const UpcomingEventCard({super.key, required this.event});

  final EventsRow event;

  @override
  Widget build(BuildContext context) {
    final open = eventRegistrationOpen(event);
    return EventCard(
      event: event,
      pill: EventPill(
        label: eventStatusLabel(event),
        tone: open ? EventPillTone.positive : EventPillTone.neutral,
      ),
      buttons: [
        if (open)
          EventButton(
            text: 'Register Now',
            kind: EventButtonKind.primary,
            onPressed: () => openEventRegistration(context, event),
          ),
        EventButton(
          text: 'View Event',
          kind: EventButtonKind.outline,
          onPressed: () => openEventDetails(context, event),
        ),
      ],
    );
  }
}

/// Events page, Registered tab: one of the driver's registrations. The status
/// decides the label and the one thing the driver can do.
class RegisteredEventCard extends StatelessWidget {
  const RegisteredEventCard({super.key, required this.entry});

  final DriverEntry entry;

  @override
  Widget build(BuildContext context) {
    final event = entry.event;
    // Guard: event row missing -> no card.
    if (event == null) {
      return const SizedBox.shrink();
    }
    final registration = entry.registration;

    final String label;
    final EventPillTone tone;
    Widget? button;
    if (registration.status == 'approved') {
      label = 'Approved';
      tone = EventPillTone.positive;
      button = EventButton(
        text: 'Go to Race Day',
        kind: EventButtonKind.primary,
        onPressed: () async => openRaceDay(context, event),
      );
    } else if (registration.status == 'submitted') {
      label = 'Submitted';
      tone = EventPillTone.positive;
      button = EventButton(
        text: 'View Registration',
        kind: EventButtonKind.outline,
        onPressed: () async =>
            openEntryForm(context, registration, event, readOnly: true),
      );
    } else if (registration.status == 'rejected') {
      label = 'Rejected / Withdrawn';
      tone = EventPillTone.negative;
    } else if (!eventRegistrationOpen(event)) {
      // Unfinished entry outside the registration dates: say why there is no
      // button.
      final opens = registrationOpensLabel(event);
      label = opens ?? kRegistrationClosedLabel;
      tone = opens == null ? EventPillTone.negative : EventPillTone.neutral;
    } else {
      label = 'Not Submitted Yet';
      tone = EventPillTone.attention;
      button = EventButton(
        text: 'Continue Registration',
        kind: EventButtonKind.primary,
        onPressed: () async =>
            openEntryForm(context, registration, event, readOnly: false),
      );
    }

    return EventCard(
      event: event,
      pill: EventPill(label: label, tone: tone),
      details: [
        (Icons.groups_rounded, registration.teamName),
        (Icons.category_rounded, registration.category),
      ],
      buttons: [if (button != null) button],
    );
  }
}

/// White card: the whole cover image with the status [pill] on it, then name, dates,
/// place, extra [details] and the [buttons] side by side.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    this.pill,
    required this.buttons,
    this.details = const [],
  });

  final EventsRow event;
  final Widget? pill;
  final List<Widget> buttons;
  final List<(IconData, String?)> details;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final rows = [
      (
        Icons.calendar_today_rounded,
        eventDateRange(event.eventStartDate, event.eventEndDate),
      ),
      (Icons.location_on_rounded, event.raceEventLocation),
      ...details,
    ].where((row) => (row.$2 ?? '').trim().isNotEmpty);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            blurRadius: 16.0,
            color: theme.tertiary.withValues(alpha: 0.10),
            offset: const Offset(0.0, 4.0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              // The covers' own shape, so sponsor logos are never cut off.
              AspectRatio(
                aspectRatio: 585 / 310,
                child: EventPhoto(url: event.eventCoverImage),
              ),
              if (pill != null)
                Positioned(
                  left: 14.0,
                  right: 14.0,
                  bottom: 14.0,
                  child: Align(alignment: Alignment.centerLeft, child: pill),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (event.eventName ?? '').trim().isEmpty
                      ? 'Event'
                      : event.eventName!,
                  style: theme.titleLarge.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    fontSize: 20.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                    lineHeight: 1.2,
                  ),
                ),
                for (final (icon, text) in rows)
                  Padding(
                    padding: const EdgeInsets.only(top: 10.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 18.0, color: theme.tertiary),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            text!,
                            style: theme.bodyMedium.override(
                              color: theme.secondaryText,
                              letterSpacing: 0.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (buttons.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Row(
                      children: [
                        for (var i = 0; i < buttons.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10.0),
                          Expanded(child: buttons[i]),
                        ],
                      ],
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
