import '/backend/supabase/supabase.dart';
import 'package:flutter/foundation.dart';
import 'scrutiny_hub_helpers.dart';

/// Filters picked on the hub (null = ALL).
class ScrutinyHubFilter {
  const ScrutinyHubFilter({
    required this.eventId,
    this.team,
    this.scrutineerOK,
    this.category,
  });

  final String? eventId;
  final String? team;
  final bool? scrutineerOK;
  final String? category;

  @override
  bool operator ==(Object other) =>
      other is ScrutinyHubFilter &&
      other.eventId == eventId &&
      other.team == team &&
      other.scrutineerOK == scrutineerOK &&
      other.category == category;

  @override
  int get hashCode => Object.hash(eventId, team, scrutineerOK, category);
}

/// The hub list plus each card's texts.
class ScrutinyHubData {
  const ScrutinyHubData(this.entries, this.details);

  final List<EventRegistrationsRow> entries;
  final Map<String, HubCardDetails> details;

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
        .eqOrNull('isScrutineerOK', filter.scrutineerOK)
        .eqOrNull('category', filter.category)
        .order('entry_number', ascending: true),
  );

  final registrationIds = uniqueIds(entries.map((e) => e.id));
  final driverIds =
      uniqueIds(entries.map((e) => e.getField<String>('driver_id')));

  final lookups = await Future.wait([
    _lookup<AppUsersRow>(
      AppUsersTable(),
      'id',
      driverIds,
      (r) => r.id,
      (r) => r.name,
    ),
    _lookup<DriverScrutinyRow>(
      DriverScrutinyTable(),
      'registration_id',
      registrationIds,
      (r) => r.getField<String>('registration_id'),
      (r) => r.remarks,
    ),
    _lookup<KartScrutinyCheckRow>(
      KartScrutinyCheckTable(),
      'registration_id',
      registrationIds,
      (r) => r.getField<String>('registration_id'),
      (r) => r.remarks,
    ),
  ]);

  final details = buildHubCardDetails(
    entries: [
      for (final e in entries)
        (
          registrationId: e.id,
          driverId: e.getField<String>('driver_id'),
        ),
    ],
    driverNameById: lookups[0],
    driverRemarksByRegistrationId: lookups[1],
    vehicleRemarksByRegistrationId: lookups[2],
  );
  return ScrutinyHubData(entries, details);
}

/// Teams mapped (`championship_teams`) to the championship categories of the
/// event's categories. Empty when no category is linked or no team is mapped.
Future<List<ChampionshipTeamsRow>> loadHubTeams(
    Future<List<EventCategoriesRow>> eventCategories) async {
  final ids = uniqueIds(
      (await eventCategories).map((c) => c.championshipCategoryId));
  if (ids.isEmpty) {
    return [];
  }
  return ChampionshipTeamsTable().queryRows(
    queryFn: (q) => q.inFilter('championship_category_id', ids),
  );
}

/// `column in ids` on [table] → key → value. Errors give an empty map for
/// that chunk (the cards then show '-').
Future<Map<String, String?>> _lookup<T extends SupabaseDataRow>(
  SupabaseTable<T> table,
  String column,
  List<String> ids,
  String? Function(T row) keyOf,
  String? Function(T row) valueOf,
) async {
  final result = <String, String?>{};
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
        result.putIfAbsent(key, () => valueOf(row));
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
