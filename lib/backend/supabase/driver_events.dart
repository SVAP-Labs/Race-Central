import '/backend/review_demo.dart';
import '/backend/supabase/event_codes.dart';
import '/backend/supabase/supabase.dart';

/// The events a driver sees, and the event codes that decided it.
class DriverEvents {
  const DriverEvents(this.events, this.access);

  final List<EventsRow> events;
  final EventAccess access;
}

/// Public events this driver may see (event codes, see [EventAccess]),
/// earliest start date first, kept up to date by Supabase. Used by the
/// driver's Home and Events pages.
///
/// [registeredEventIds]: events the driver registered for stay visible
/// without a code.
///
/// Tester accounts also see the demo organiser's non-public events, without a
/// code (App Review / testing, task RL3). The demo organiser id and the codes
/// are read once per stream; build a new stream to read them again.
///
/// Errors after the first list are dropped (a lost live connection must not
/// replace a loaded page with an error).
Stream<DriverEvents> driverEventsStream(
  String firebaseUid, {
  required List<String> codes,
  required Future<Set<String>> Function() registeredEventIds,
}) {
  Future<String?>? demoOrganiserId;
  EventAccess? access;
  var loaded = false;
  return SupaFlow.client
      .from('events')
      .stream(primaryKey: ['event_uid'])
      .eqOrNull('is_public', true)
      .order('eventStartDate', ascending: true)
      .map((list) => list.map((item) => EventsRow(item)).toList())
      .asyncMap((publicEvents) async {
        final allowed = access ??= await loadEventAccess(codes);
        final events = allowed.visible(
          publicEvents,
          registeredEventIds: await registeredEventIds(),
        );
        final demoId =
            await (demoOrganiserId ??= reviewDemoOrganiserId(firebaseUid));
        final result = demoId == null
            ? events
            : mergeDemoEvents(
                events,
                await reviewDemoEvents(firebaseUid, demoOrganiserId: demoId),
                demoOrganiserId: demoId,
              );
        loaded = true;
        return DriverEvents(result, allowed);
      })
      .handleError((Object _) {}, test: (_) => loaded);
}

/// Event ids of the driver's registrations; empty when they can't be loaded
/// (the Registered tab shows that error itself).
Future<Set<String>> registeredEventIdsFrom(
    Future<List<EventRegistrationsRow>> registrations) async {
  try {
    return {for (final r in await registrations) r.eventId};
  } on Exception {
    return const {};
  }
}
