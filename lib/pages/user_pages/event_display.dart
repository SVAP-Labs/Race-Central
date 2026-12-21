import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/driver_race_history.dart' show istToday;
import '/backend/supabase/supabase.dart';
import '/pages/user_pages/event_registration_guard.dart';
import 'package:intl/intl.dart';

/// Pure helpers that decide what the driver's Home and Events pages show.
/// Display only: what a driver may do is decided by event_registration_guard.

/// "9 – 10 Jan 2027", "30 Jan – 2 Feb 2027", "31 Dec 2026 – 2 Jan 2027".
/// One day (or no end date) shows one date; no start date gives null.
String? eventDateRange(DateTime? start, DateTime? end) {
  if (start == null) {
    return null;
  }
  final full = DateFormat('d MMM yyyy');
  final sameDay = end == null ||
      (start.year == end.year &&
          start.month == end.month &&
          start.day == end.day);
  if (sameDay) {
    return full.format(start);
  }
  final from = start.year != end.year
      ? full.format(start)
      : start.month != end.month
          ? DateFormat('d MMM').format(start)
          : '${start.day}';
  return '$from – ${full.format(end)}';
}

/// True once the event's last day (IST) is over. No dates = not over.
bool eventFinished(EventsRow event, {DateTime? now}) {
  final last = event.eventEndDate ?? event.eventStartDate;
  if (last == null) {
    return false;
  }
  return DateTime(last.year, last.month, last.day).isBefore(istToday(now: now));
}

/// Short sport label for an event type; null for a type the app doesn't know.
String? eventSportLabel(String? eventType) => switch (eventType) {
      'Karting' || 'Karting_IAME' => 'Karting',
      'Racing' => 'Racing',
      _ => null,
    };

const kEventCompletedLabel = 'Completed';
const kRegistrationOpenLabel = 'Registration Open';

/// Status of an event card, by the same rule as the Register button.
String eventStatusLabel(EventsRow event, {DateTime? now}) {
  if (eventRegistrationOpen(event, now: now)) {
    return kRegistrationOpenLabel;
  }
  return eventFinished(event, now: now)
      ? kEventCompletedLabel
      : registrationOpensLabel(event, now: now) ??
          kUpcomingRegistrationClosedLabel;
}

/// "Registration Opens 22 Dec 2026" before the opening date; null when it has
/// started, or can't open any more because the end date is over.
String? registrationOpensLabel(EventsRow event, {DateTime? now}) =>
    registrationNotStarted(event.eventRegStartDate, now: now) &&
            registrationOpen(event.eventRegEndDate, now: now)
        ? 'Registration Opens ${eventDateRange(event.eventRegStartDate, null)}'
        : null;

/// Home banner: events not over yet, open registration first, then by start
/// date (the order of [events]). At most [limit].
List<EventsRow> featuredEvents(
  List<EventsRow> events, {
  DateTime? now,
  int limit = 5,
}) {
  final current = events.where((e) => !eventFinished(e, now: now)).toList();
  bool open(EventsRow e) => eventRegistrationOpen(e, now: now);
  return [
    ...current.where(open),
    ...current.where((e) => !open(e)),
  ].take(limit).toList();
}

/// Events in the order drivers need them: current ones first (as given, by
/// start date), then finished ones, latest first. Nothing is left out.
List<EventsRow> currentEventsFirst(List<EventsRow> events, {DateTime? now}) => [
      ...events.where((e) => !eventFinished(e, now: now)),
      ...events.where((e) => eventFinished(e, now: now)).toList().reversed,
    ];

/// The approved entry the Home page's Race Day shortcuts open: the event the
/// driver last chose, else the next one not over yet, else the latest. Null
/// when the driver has no approved entry.
DriverEntry? raceDayEntry(
  List<DriverEntry> entries, {
  String? chosenEventId,
  DateTime? now,
}) {
  final approved = entries
      .where((e) => e.registration.status == 'approved' && e.event != null)
      .toList();
  if (approved.isEmpty) {
    return null;
  }
  for (final entry in approved) {
    if (entry.event!.eventUid == chosenEventId &&
        !eventFinished(entry.event!, now: now)) {
      return entry;
    }
  }
  final far = DateTime(9999);
  approved.sort((a, b) => (a.event!.eventStartDate ?? far)
      .compareTo(b.event!.eventStartDate ?? far));
  return approved.firstWhere(
    (e) => !eventFinished(e.event!, now: now),
    orElse: () => approved.last,
  );
}
