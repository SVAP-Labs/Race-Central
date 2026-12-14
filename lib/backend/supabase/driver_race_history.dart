import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/supabase.dart';

// HI1 (2026-12-13): a driver's race history. Approved registrations of events
// whose end date has passed (IST), each with its championship and the
// driver's own race results. Separate from `loadDriverEntries` (Race Day /
// Registered Events), which must stay unchanged. Read-only: no writes here.

/// India Standard Time offset (events are run in IST).
const Duration kIstOffset = Duration(hours: 5, minutes: 30);

/// Today's calendar date in IST (date only, no time). [now] is for tests.
DateTime istToday({DateTime? now}) {
  final ist = (now ?? DateTime.now()).toUtc().add(kIstOffset);
  return DateTime(ist.year, ist.month, ist.day);
}

/// True when an event that ended on [endDate] is over on [todayIst]: its last
/// day is strictly before today (an event ending today is still current). A
/// null end date is never past. Only the calendar date of [endDate] is used
/// (the `date` column is parsed as local midnight).
bool isPastEventEnd(DateTime? endDate, DateTime todayIst) {
  if (endDate == null) {
    return false;
  }
  final end = DateTime(endDate.year, endDate.month, endDate.day);
  final today = DateTime(todayIst.year, todayIst.month, todayIst.day);
  return end.isBefore(today);
}

/// Text for an entry number: '-' when missing or 0 (e.g. JK lot categories,
/// IAME numbers that could not be parsed).
String historyEntryNumberText(int? entryNumber) =>
    entryNumber == null || entryNumber <= 0 ? '-' : entryNumber.toString();

/// The team name to show, or null when there is none (never a placeholder).
String? historyTeamName(String? teamName) {
  final t = teamName?.trim() ?? '';
  return t.isEmpty ? null : t;
}

// ---- Results ---------------------------------------------------------------

/// `event_races.race_type` values that count as races on the history card
/// (lower case). Practice, qualifying, warm-up, heats, pre-finals etc. are
/// left out.
const Set<String> kHistoryRaceTypes = {'finals', 'race_1', 'race_2', 'race_3'};

/// True when [raceType] is one of [kHistoryRaceTypes] (case-insensitive).
bool isHistoryRaceType(String? raceType) =>
    kHistoryRaceTypes.contains(raceType?.trim().toLowerCase());

/// Short label for a race name as stored: 'Race 1' -> 'R1', 'Finals' /
/// 'Final' -> 'Final'; anything else is kept as stored (trimmed). When the
/// name is blank the race type is used ('race_2' -> 'R2', 'finals' -> 'Final').
String shortRaceLabel(String? raceName, {String? raceType}) {
  final name = raceName?.trim() ?? '';
  final source = name.isNotEmpty ? name : (raceType?.trim() ?? '');
  if (source.isEmpty) {
    return '-';
  }
  final race = RegExp(r'^race[\s_-]*(\d+)$', caseSensitive: false)
      .firstMatch(source);
  if (race != null) {
    return 'R${race.group(1)}';
  }
  if (RegExp(r'^finals?$', caseSensitive: false).hasMatch(source)) {
    return 'Final';
  }
  return source;
}

/// Status text for a result that has no finishing position to show:
/// DNS / DNF / DSQ (also for 'DQ' and 'Disqualified'), compared
/// case-insensitively; other statuses as stored; blank -> '-'.
String raceStatusText(String? status) {
  final s = status?.trim() ?? '';
  switch (s.toLowerCase()) {
    case '':
      return '-';
    case 'dns':
      return 'DNS';
    case 'dnf':
      return 'DNF';
    case 'dq':
    case 'dsq':
    case 'disqualified':
      return 'DSQ';
    case 'finished':
      return 'Finished';
  }
  return s;
}

/// Points without a needless '.0' (12.0 -> '12', 12.5 -> '12.5').
String formatPoints(double points) => points == points.roundToDouble()
    ? points.toInt().toString()
    : points.toString();

/// One race result of the driver, ready to show.
class HistoryRaceResult {
  const HistoryRaceResult({
    required this.label,
    required this.outcome,
    required this.finished,
  });

  /// Short race label ('R1', 'Final').
  final String label;

  /// 'P3 · 12 pts', 'P3', or a status ('DNF', 'DSQ', …).
  final String outcome;

  /// True when the driver finished with a position.
  final bool finished;

  /// Label and outcome in one line ('R1 P3 · 15 pts').
  String get text => '$label $outcome';
}

/// The outcome text of one result row. Finished (status 'finished', or no
/// status but a position) with a position -> 'P3', plus ' · 12 pts' when
/// points are stored. Otherwise the status text; never 'P0' or 'null'.
HistoryRaceResult historyRaceResult(RaceResultsRow result, EventRacesRow race) {
  final status = result.status?.trim().toLowerCase() ?? '';
  final position = result.finishPosition;
  final finished = (status == 'finished' || status.isEmpty) &&
      position != null &&
      position > 0;
  final label = shortRaceLabel(
    result.race,
    raceType: race.getField<String>('race_type'),
  );
  if (!finished) {
    return HistoryRaceResult(
      label: label,
      outcome: raceStatusText(result.status),
      finished: false,
    );
  }
  final points = result.points;
  return HistoryRaceResult(
    label: label,
    outcome: points == null ? 'P$position' : 'P$position · ${formatPoints(points)} pts',
    finished: true,
  );
}

/// The driver's race results for one registration: only rows of race-type
/// races ([kHistoryRaceTypes]) whose race row is known, ordered by
/// `race_order` (missing order last, then by label). Empty = results not
/// published. Points are never summed.
List<HistoryRaceResult> historyRaceResults(
  Iterable<RaceResultsRow> results,
  Map<String, EventRacesRow> racesById,
) {
  final rows = <(RaceResultsRow, EventRacesRow)>[
    for (final r in results)
      if (racesById[r.raceId] case final race?)
        if (isHistoryRaceType(race.getField<String>('race_type'))) (r, race),
  ];
  rows.sort((a, b) {
    final oa = a.$2.raceOrder;
    final ob = b.$2.raceOrder;
    if (oa != ob) {
      if (oa == null) return 1;
      if (ob == null) return -1;
      return oa.compareTo(ob);
    }
    return shortRaceLabel(a.$1.race).compareTo(shortRaceLabel(b.$1.race));
  });
  return [for (final (r, race) in rows) historyRaceResult(r, race)];
}

/// Text shown on a card when there are no race results.
const String kResultsNotPublishedText = 'Results not published';

// ---- Entries + seasons -----------------------------------------------------

/// One past registration (one card): a driver in two categories of an event
/// has two entries.
class RaceHistoryEntry {
  const RaceHistoryEntry({
    required this.registration,
    required this.event,
    this.championship,
    this.results = const [],
  });

  final EventRegistrationsRow registration;
  final EventsRow event;
  final RaceChampionshipRow? championship;
  final List<HistoryRaceResult> results;

  /// Season label: the championship year, else the year the event ended.
  String get season => raceHistorySeason(championship, event);
}

/// The season an entry belongs to: `race_championship.chship_year` when set,
/// else the year of `eventEndDate` ('-' when neither is known).
String raceHistorySeason(RaceChampionshipRow? championship, EventsRow event) {
  final year = championship?.chshipYear?.trim() ?? '';
  if (year.isNotEmpty) {
    return year;
  }
  return event.eventEndDate?.year.toString() ?? '-';
}

/// Newest first: by `eventEndDate` descending, then event name, then
/// category (stable order for entries of the same event).
List<RaceHistoryEntry> sortRaceHistory(Iterable<RaceHistoryEntry> entries) {
  final list = entries.toList();
  list.sort((a, b) {
    final ea = a.event.eventEndDate;
    final eb = b.event.eventEndDate;
    if (ea != eb) {
      if (ea == null) return 1;
      if (eb == null) return -1;
      return eb.compareTo(ea);
    }
    final byName =
        (a.event.eventName ?? '').compareTo(b.event.eventName ?? '');
    if (byName != 0) return byName;
    return (a.registration.category ?? '')
        .compareTo(b.registration.category ?? '');
  });
  return list;
}

/// One season header with its entries.
class RaceHistorySeason {
  const RaceHistorySeason(this.season, this.entries);

  final String season;
  final List<RaceHistoryEntry> entries;
}

/// Groups entries by [RaceHistoryEntry.season]. Entries are sorted newest
/// first and seasons follow in the order of their newest entry.
List<RaceHistorySeason> groupRaceHistoryBySeason(
  Iterable<RaceHistoryEntry> entries,
) {
  final bySeason = <String, List<RaceHistoryEntry>>{};
  for (final e in sortRaceHistory(entries)) {
    bySeason.putIfAbsent(e.season, () => []).add(e);
  }
  return [
    for (final s in bySeason.entries) RaceHistorySeason(s.key, s.value),
  ];
}

/// Builds the history entries from already-loaded rows (pure): keeps
/// registrations whose event exists and ended before [todayIst], attaches the
/// championship and the race results, and sorts newest first.
List<RaceHistoryEntry> buildRaceHistory({
  required List<EventRegistrationsRow> registrations,
  required List<EventsRow> events,
  required DateTime todayIst,
  List<RaceChampionshipRow> championships = const [],
  List<RaceResultsRow> results = const [],
  List<EventRacesRow> races = const [],
}) {
  final champById = {
    for (final c in championships)
      if (c.chshipId != null) c.chshipId!: c,
  };
  final racesById = {
    for (final r in races)
      if (r.id != null) r.id!: r,
  };
  final resultsByReg = <String, List<RaceResultsRow>>{};
  for (final r in results) {
    final regId = r.registrationId;
    if (regId != null) {
      resultsByReg.putIfAbsent(regId, () => []).add(r);
    }
  }
  return sortRaceHistory([
    for (final e in pastDriverEntries(registrations, events, todayIst))
      RaceHistoryEntry(
        registration: e.registration,
        event: e.event!,
        championship: champById[e.event!.eventChampionship],
        results: historyRaceResults(
          resultsByReg[e.registration.id] ?? const [],
          racesById,
        ),
      ),
  ]);
}

/// Registrations (paired with their events) whose event exists and ended
/// before [todayIst]. Missing events / end dates are left out.
List<DriverEntry> pastDriverEntries(
  List<EventRegistrationsRow> registrations,
  List<EventsRow> events,
  DateTime todayIst,
) =>
    [
      for (final e in pairEntriesWithEvents(registrations, events))
        if (e.event != null &&
            isPastEventEnd(e.event!.eventEndDate, todayIst))
          e,
    ];

// ---- Loading (Supabase, read-only) -----------------------------------------

/// The driver's race history: approved registrations of past events, newest
/// first. Does not use `isEventCompleted` (the date decides).
Future<List<RaceHistoryEntry>> loadDriverRaceHistory({
  required String driverId,
}) async {
  if (driverId.trim().isEmpty) {
    return [];
  }
  final registrations = await EventRegistrationsTable().queryRows(
    queryFn: (q) => q.eq('driver_id', driverId).eq('status', 'approved'),
  );
  return _historyFor(registrations);
}

/// One past entry of the driver for the past-event page, or null when the
/// registration is not the driver's, not approved, or its event is not over.
Future<RaceHistoryEntry?> loadPastRaceEntry({
  required String driverId,
  required String registrationId,
}) async {
  if (driverId.trim().isEmpty || registrationId.trim().isEmpty) {
    return null;
  }
  final registrations = await EventRegistrationsTable().queryRows(
    queryFn: (q) => q
        .eq('id', registrationId)
        .eq('driver_id', driverId)
        .eq('status', 'approved'),
    limit: 1,
  );
  final entries = await _historyFor(registrations);
  return entries.isEmpty ? null : entries.first;
}

Future<List<RaceHistoryEntry>> _historyFor(
  List<EventRegistrationsRow> registrations,
) async {
  if (registrations.isEmpty) {
    return [];
  }
  final today = istToday();
  final eventIds = registrations.map((r) => r.eventId).toSet().toList();
  final events = await EventsTable().queryRows(
    queryFn: (q) => q.inFilter('event_uid', eventIds),
  );
  final past = pastDriverEntries(registrations, events, today);
  if (past.isEmpty) {
    return [];
  }
  final regIds = {
    for (final e in past)
      if (e.registration.id != null) e.registration.id!,
  }.toList();
  final champIds = {
    for (final e in past)
      if ((e.event!.eventChampionship ?? '').trim().isNotEmpty)
        e.event!.eventChampionship!,
  }.toList();

  final loaded = await Future.wait<List<SupabaseDataRow>>([
    regIds.isEmpty
        ? Future.value(<RaceResultsRow>[])
        : RaceResultsTable().queryRows(
            queryFn: (q) => q.inFilter('registration_id', regIds),
          ),
    champIds.isEmpty
        ? Future.value(<RaceChampionshipRow>[])
        : RaceChampionshipTable().queryRows(
            queryFn: (q) => q.inFilter('chship_id', champIds),
          ),
  ]);
  final results = loaded[0].cast<RaceResultsRow>();
  final championships = loaded[1].cast<RaceChampionshipRow>();

  final raceIds = results.map((r) => r.raceId).toSet().toList();
  final races = raceIds.isEmpty
      ? <EventRacesRow>[]
      : await EventRacesTable().queryRows(
          queryFn: (q) => q.inFilter('id', raceIds),
        );

  return buildRaceHistory(
    registrations: [for (final e in past) e.registration],
    events: [for (final e in past) e.event!],
    todayIst: today,
    championships: championships,
    results: results,
    races: races,
  );
}

/// Page-level cache: loads once per key (driver id, or driver + registration
/// id), reloads on Retry ([retry]) and on pull-to-refresh ([refresh]).
class RaceHistoryLoader<T> {
  RaceHistoryLoader(this._load);

  final Future<T> Function(String key) _load;
  String? _key;
  Future<T>? _future;

  Future<T> forKey(String key) {
    if (_future == null || key != _key) {
      _key = key;
      _future = _load(key);
    }
    return _future!;
  }

  /// Forgets the cached result (e.g. after an error) so the next [forKey]
  /// loads again.
  void retry() => _future = null;

  /// Reloads. On failure the previous result stays and the error is rethrown
  /// so the page can show a message.
  Future<void> refresh() async {
    final key = _key;
    if (key == null) {
      return;
    }
    final value = await _load(key);
    _future = Future.value(value);
  }
}
