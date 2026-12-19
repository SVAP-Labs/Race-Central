import '/backend/supabase/supabase.dart';
import 'package:flutter/foundation.dart';
import 'scrutiny_hub_helpers.dart';

/// Filters picked on the hub (null = ALL).
class ScrutinyHubFilter {
  const ScrutinyHubFilter({
    required this.eventId,
    this.team,
    this.status,
    this.category,
  });

  final String? eventId;
  final String? team;

  /// OK / In Progress / Pending (2026-12-19); null = any status.
  final HubScrutinyStatus? status;
  final String? category;

  @override
  bool operator ==(Object other) =>
      other is ScrutinyHubFilter &&
      other.eventId == eventId &&
      other.team == team &&
      other.status == status &&
      other.category == category;

  @override
  int get hashCode => Object.hash(eventId, team, status, category);
}

/// The hub list plus each card's texts.
class ScrutinyHubData {
  const ScrutinyHubData(this.entries, this.details, {this.counts = const {}});

  final List<EventRegistrationsRow> entries;
  final Map<String, HubCardDetails> details;

  /// OK / In Progress / Pending counts for the chosen team + category, before
  /// the status filter (2026-12-20).
  final Map<HubScrutinyStatus, int> counts;

  HubCardDetails detailsFor(EventRegistrationsRow row) =>
      details[row.id] ?? HubCardDetails.missing;
}

/// Max ids per `in` filter (keeps the request URL short).
const int _kInFilterChunk = 100;

/// Approved entries of the event (status 'approved', SH2/H1), filtered and
/// ordered like before, then the drivers' names and the scrutiny remarks in
/// one batched query per table. A failing detail lookup shows '-' (like the
/// old per-card `querySingleRow`, which swallowed errors); a failing entry
/// query throws.
Future<ScrutinyHubData> loadScrutinyHub(ScrutinyHubFilter filter) async {
  final entries = await EventRegistrationsTable().queryRows(
    queryFn: (q) => q
        .eqOrNull('event_id', filter.eventId)
        .eqOrNull('status', 'approved')
        .eqOrNull('teamName', filter.team)
        .inFilterOrNull('isScrutineerOK', [false, true])
        .eqOrNull('category', filter.category)
        .order('entry_number', ascending: true),
  );

  final registrationIds = uniqueIds(entries.map((e) => e.id));
  final driverIds =
      uniqueIds(entries.map((e) => e.getField<String>('driver_id')));

  final results = await Future.wait<Map<String, SupabaseDataRow>>([
    _rowsBy<AppUsersRow>(AppUsersTable(), 'id', driverIds, (r) => r.id),
    _rowsBy<DriverScrutinyRow>(
      DriverScrutinyTable(),
      'registration_id',
      registrationIds,
      (r) => r.getField<String>('registration_id'),
    ),
    _rowsBy<KartScrutinyCheckRow>(
      KartScrutinyCheckTable(),
      'registration_id',
      registrationIds,
      (r) => r.getField<String>('registration_id'),
    ),
  ]);
  final users = results[0].cast<String, AppUsersRow>();
  final driverRows = results[1].cast<String, DriverScrutinyRow>();
  final kartRows = results[2].cast<String, KartScrutinyCheckRow>();
  // In Progress: a scrutineer saved either check (only their saves write
  // scrutinised_at; the column has no default).
  final started = <String>{
    for (final e in driverRows.entries)
      if (e.value.scrutinisedAt != null) e.key,
    for (final e in kartRows.entries)
      if (e.value.scrutinisedAt != null) e.key,
  };
  // Status of every entry: counted before the status filter, which is
  // applied here (OK included) so the counts never depend on it.
  final statusOf = {
    for (final e in entries)
      e.id: hubEntryStatus(
        isScrutineerOK: e.isScrutineerOK,
        started: started.contains(e.id),
      ),
  };
  final shown = [
    for (final e in entries)
      if (filter.status == null || statusOf[e.id] == filter.status) e,
  ];

  final details = buildHubCardDetails(
    entries: [
      for (final e in shown)
        (
          registrationId: e.id,
          driverId: e.getField<String>('driver_id'),
        ),
    ],
    driverNameById: users.map((k, r) => MapEntry(k, r.name)),
    driverRemarksByRegistrationId:
        driverRows.map((k, r) => MapEntry(k, r.remarks)),
    vehicleRemarksByRegistrationId:
        kartRows.map((k, r) => MapEntry(k, r.remarks)),
    startedRegistrationIds: started,
  );
  return ScrutinyHubData(
    shown,
    details,
    counts: hubStatusCounts(statusOf.values),
  );
}

/// Teams of the event's championship (`championship_teams`, one row per team
/// and category). No championship id → empty, no query (`eqOrNull` would drop
/// the filter and return every team).
Future<List<ChampionshipTeamsRow>> loadHubTeams(String? championshipId) async {
  if (championshipId == null || championshipId.trim().isEmpty) {
    return [];
  }
  return ChampionshipTeamsTable().queryRows(
    queryFn: (q) => q.eqOrNull('chship_id', championshipId),
  );
}

/// `column in ids` on [table] → key → first row. Errors give an empty map for
/// that chunk (the cards then show '-' and the entry counts as not started).
Future<Map<String, T>> _rowsBy<T extends SupabaseDataRow>(
  SupabaseTable<T> table,
  String column,
  List<String> ids,
  String? Function(T row) keyOf,
) async {
  final result = <String, T>{};
  if (ids.isEmpty) {
    return result;
  }
  final pages = await Future.wait([
    for (final chunk in chunked(ids, _kInFilterChunk))
      table
          .queryRows(queryFn: (q) => q.inFilter(column, chunk))
          .catchError((Object e) {
        debugPrint('Scrutiny hub: error querying $column rows: $e');
        return <T>[];
      }),
  ]);
  for (final rows in pages) {
    for (final row in rows) {
      final key = keyOf(row);
      if (key != null) {
        result.putIfAbsent(key, () => row);
      }
    }
  }
  return result;
}

/// Page-level cache: loads once per filter (not on every rebuild / dropdown
/// tap) and reloads on demand (return from a form, pull-to-refresh).
class ScrutinyHubLoader {
  ScrutinyHubFilter? _filter;
  Future<ScrutinyHubData>? _future;

  Future<ScrutinyHubData> forFilter(ScrutinyHubFilter filter) {
    if (_future == null || filter != _filter) {
      _filter = filter;
      _future = loadScrutinyHub(filter);
    }
    return _future!;
  }

  /// Reloads the current filter. On failure the previous list stays and the
  /// error is rethrown so the page can show a message.
  Future<void> refresh() async {
    final filter = _filter;
    if (filter == null) {
      return;
    }
    final data = await loadScrutinyHub(filter);
    if (filter == _filter) {
      _future = Future.value(data);
    }
  }
}
