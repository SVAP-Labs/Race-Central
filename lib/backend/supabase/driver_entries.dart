import 'package:flutter/foundation.dart';

import '/backend/supabase/supabase.dart';
import '/components/scrutiny_status_badge.dart';

/// A driver's registration together with its event (null when the event row
/// is missing). Used by the Registered Events tab and Race Day.
class DriverEntry {
  const DriverEntry(this.registration, this.event, {this.scrutiny});

  final EventRegistrationsRow registration;
  final EventsRow? event;

  /// Race Day only: the scrutiny status shown to the driver (null when not
  /// loaded, e.g. Registered Events, or the lookup failed).
  final RaceDayScrutiny? scrutiny;
}

/// Driver-facing scrutiny status of one entry (2026-12-20): Vehicle and
/// Driver, each OK / In Progress / Pending like the scrutineer's hub, plus
/// the scrutineer's remarks.
class RaceDayScrutiny {
  const RaceDayScrutiny({
    required this.vehicle,
    required this.driver,
    this.vehicleRemarks = '',
    this.driverRemarks = '',
  });

  final HubScrutinyStatus vehicle;
  final HubScrutinyStatus driver;
  final String vehicleRemarks;
  final String driverRemarks;
}

/// One check's status: OK when the registration flag is set, else In
/// Progress once a scrutineer saved the check (`scrutinised_at`), else
/// Pending.
HubScrutinyStatus scrutinyPartStatus({
  required bool? ok,
  required DateTime? scrutinisedAt,
}) {
  if (ok == true) {
    return HubScrutinyStatus.ok;
  }
  return scrutinisedAt != null
      ? HubScrutinyStatus.inProgress
      : HubScrutinyStatus.pending;
}

/// Builds the [RaceDayScrutiny] of [registration] from its driver and
/// vehicle scrutiny rows (either may be missing).
RaceDayScrutiny buildRaceDayScrutiny(
  EventRegistrationsRow registration, {
  DriverScrutinyRow? driverRow,
  KartScrutinyCheckRow? vehicleRow,
}) =>
    RaceDayScrutiny(
      vehicle: scrutinyPartStatus(
        ok: registration.kartOK,
        scrutinisedAt: vehicleRow?.scrutinisedAt,
      ),
      driver: scrutinyPartStatus(
        ok: registration.driverOK,
        scrutinisedAt: driverRow?.scrutinisedAt,
      ),
      vehicleRemarks: vehicleRow?.remarks?.trim() ?? '',
      driverRemarks: driverRow?.remarks?.trim() ?? '',
    );

/// Pairs each registration with its event, keeping the registrations' order.
List<DriverEntry> pairEntriesWithEvents(
  List<EventRegistrationsRow> registrations,
  List<EventsRow> events, {
  Map<String, RaceDayScrutiny>? scrutinyByRegistrationId,
}) {
  final byUid = {
    for (final e in events)
      if (e.eventUid != null) e.eventUid!: e,
  };
  return [
    for (final r in registrations)
      DriverEntry(
        r,
        byUid[r.eventId],
        scrutiny: scrutinyByRegistrationId?[r.id],
      ),
  ];
}

/// The driver's registrations for events not yet completed, each with its
/// event: two queries in total instead of one extra query per card.
/// [approvedOnly] keeps only entries with status `approved` (Race Day) and
/// also loads their scrutiny status (two more queries, run alongside).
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
  final eventsFuture = eventIds.isEmpty
      ? Future.value(<EventsRow>[])
      : EventsTable().queryRows(
          queryFn: (q) => q.inFilter('event_uid', eventIds),
        );
  final scrutinyFuture = approvedOnly && registrations.isNotEmpty
      ? _loadRaceDayScrutiny(registrations)
      : Future.value(null);
  final events = await eventsFuture;
  return pairEntriesWithEvents(
    registrations,
    events,
    scrutinyByRegistrationId: await scrutinyFuture,
  );
}

/// Scrutiny status per registration id. Never throws: on error the cards
/// just show no scrutiny panel (null).
Future<Map<String, RaceDayScrutiny>?> _loadRaceDayScrutiny(
  List<EventRegistrationsRow> registrations,
) async {
  final ids = registrations.map((r) => r.id).whereType<String>().toSet();
  try {
    final (driverList, vehicleList) = await (
      DriverScrutinyTable().queryRows(
          queryFn: (q) => q.inFilter('registration_id', ids.toList())),
      KartScrutinyCheckTable().queryRows(
          queryFn: (q) => q.inFilter('registration_id', ids.toList())),
    ).wait;
    final driverRows = <String, DriverScrutinyRow>{};
    for (final row in driverList) {
      final key = row.getField<String>('registration_id');
      if (key != null) {
        driverRows.putIfAbsent(key, () => row);
      }
    }
    final vehicleRows = <String, KartScrutinyCheckRow>{};
    for (final row in vehicleList) {
      final key = row.getField<String>('registration_id');
      if (key != null) {
        vehicleRows.putIfAbsent(key, () => row);
      }
    }
    return {
      for (final r in registrations)
        if (r.id != null)
          r.id!: buildRaceDayScrutiny(
            r,
            driverRow: driverRows[r.id],
            vehicleRow: vehicleRows[r.id],
          ),
    };
  } catch (e) {
    debugPrint('Race Day: error loading scrutiny status: $e');
    return null;
  }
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
