import '/backend/supabase/supabase.dart';

/// A driver's registration together with its event (null when the event row
/// is missing). Used by the Registered Events tab and Race Day.
class DriverEntry {
  const DriverEntry(this.registration, this.event);

  final EventRegistrationsRow registration;
  final EventsRow? event;
}

/// Pairs each registration with its event, keeping the registrations' order.
List<DriverEntry> pairEntriesWithEvents(
  List<EventRegistrationsRow> registrations,
  List<EventsRow> events,
) {
  final byUid = {
    for (final e in events)
      if (e.eventUid != null) e.eventUid!: e,
  };
  return [
    for (final r in registrations) DriverEntry(r, byUid[r.eventId]),
  ];
}

/// The driver's registrations for events not yet completed, each with its
/// event: two queries in total instead of one extra query per card.
/// [approvedOnly] keeps only entries with status `approved` (Race Day).
Future<List<DriverEntry>> loadDriverEntries({
  required String driverId,
  bool approvedOnly = false,
}) async {
  final registrations = await EventRegistrationsTable().queryRows(
    queryFn: (q) {
      var query =
          q.eqOrNull('driver_id', driverId).eqOrNull('isEventCompleted', false);
      if (approvedOnly) {
        query = query.eqOrNull('status', 'approved');
      }
      return query;
    },
  );
  final eventIds = registrations.map((r) => r.eventId).toSet().toList();
  final events = eventIds.isEmpty
      ? <EventsRow>[]
      : await EventsTable().queryRows(
          queryFn: (q) => q.inFilter('event_uid', eventIds),
        );
  return pairEntriesWithEvents(registrations, events);
}

/// Page-level cache for [loadDriverEntries]: loads once per driver id, not on
/// every rebuild, and reloads on pull-to-refresh.
class DriverEntriesLoader {
  DriverEntriesLoader({this.approvedOnly = false});

  final bool approvedOnly;
  String? _driverId;
  Future<List<DriverEntry>>? _future;

  Future<List<DriverEntry>> forDriver(String driverId) {
    if (_future == null || driverId != _driverId) {
      _driverId = driverId;
      _future = loadDriverEntries(
        driverId: driverId,
        approvedOnly: approvedOnly,
      );
    }
    return _future!;
  }

  /// Forgets the cached list so the next [forDriver] loads again. Called when
  /// the page is shown again (e.g. `go` back from a registration form reuses
  /// the page's State), so cards never show an out-of-date status.
  void invalidate() => _future = null;

  /// Reloads the list. On failure the previous list stays and the error is
  /// rethrown so the page can show a message.
  Future<void> refresh() async {
    final driverId = _driverId;
    if (driverId == null) {
      return;
    }
    final entries = await loadDriverEntries(
      driverId: driverId,
      approvedOnly: approvedOnly,
    );
    _future = Future.value(entries);
  }
}
