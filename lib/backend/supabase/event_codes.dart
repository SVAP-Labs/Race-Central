import '/backend/supabase/supabase.dart';

/// Event codes (EV1): an organiser gives drivers the championship's code,
/// `race_championship.org_code` (user 2026-12-22); entering it shows that
/// championship's public events. Codes are kept on the device
/// (`FFAppState.eventCodes`), several at a time.
///
/// Only keeps organisers' events apart in the lists; it protects no data. The
/// guest page shows every public event without a code.

/// Typed text as codes are stored: no spaces, capitals.
String normalizeEventCode(String typed) =>
    typed.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// What a code can look like (existing ones have 3 to 7 characters). Also
/// keeps query syntax and wildcards out of [_codeFilter].
bool isEventCodeFormat(String code) =>
    RegExp(r'^[A-Z0-9-]{2,20}$').hasMatch(code);

/// A championship the driver entered the code of.
class UnlockedChampionship {
  const UnlockedChampionship({
    required this.code,
    required this.championshipId,
    required this.name,
  });

  final String code;
  final String championshipId;
  final String name;
}

/// Which championships' events this driver may see in the lists.
class EventAccess {
  const EventAccess({
    required this.openChampionshipIds,
    required this.unlocked,
  });

  /// Championships without a code.
  final Set<String> openChampionshipIds;
  final List<UnlockedChampionship> unlocked;

  /// Events the driver may see: championship without a code, code entered,
  /// or already registered for the event.
  List<EventsRow> visible(
    List<EventsRow> events, {
    Set<String> registeredEventIds = const {},
  }) {
    final ids = {
      ...openChampionshipIds,
      for (final championship in unlocked) championship.championshipId,
    };
    return events
        .where((e) =>
            e.eventChampionship == null ||
            ids.contains(e.eventChampionship) ||
            registeredEventIds.contains(e.eventUid))
        .toList();
  }
}

/// `org_code` is one of [codes], in capitals or small letters.
String _codeFilter(Iterable<String> codes) =>
    codes.map((code) => 'org_code.ilike.$code').join(',');

/// Championships with one of [codes]. A code used for several championships
/// (or seasons) gives all of them.
Future<List<UnlockedChampionship>> findChampionships(
    Iterable<String> codes) async {
  final usable = codes.where(isEventCodeFormat).toList();
  if (usable.isEmpty) {
    return const [];
  }
  final rows = await SupaFlow.client
      .from('race_championship')
      .select('chship_id, chship_name, org_code')
      .or(_codeFilter(usable));
  return [
    for (final row in rows)
      UnlockedChampionship(
        code: normalizeEventCode(row['org_code'] as String),
        championshipId: row['chship_id'] as String,
        name: (row['chship_name'] as String? ?? '').trim(),
      ),
  ];
}

/// Loads the access for the entered [codes]. Throws when offline.
Future<EventAccess> loadEventAccess(List<String> codes) async {
  final open = await SupaFlow.client
      .from('race_championship')
      .select('chship_id')
      .or('org_code.is.null,org_code.eq.');
  return EventAccess(
    openChampionshipIds: {for (final row in open) row['chship_id'] as String},
    unlocked: await findChampionships(codes),
  );
}
