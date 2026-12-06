// TA1 tyre lots: Supabase reads/writes for the scrutineer Tyres page and the
// driver's "Allocated Tyres" sheet. Rules live in tyre_lots_helpers.dart.
//
// Writes (same formats as the organiser app, which still writes these
// tables): insert tyre_lots + tyre_lot_tyres (rolled back on failure),
// assign / unassign / delete one lot by id.

import 'package:flutter/foundation.dart';

import '/backend/supabase/supabase.dart';
import '/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_helpers.dart'
    show chunked, uniqueIds;
import 'tyre_lots_helpers.dart';

/// Rows per page when reading a whole event (PostgREST caps a response at
/// 1000 rows; an event can have 2000+ tyres).
const int _kPageSize = 1000;

/// Ids per `in` filter (keeps the URL short).
const int _kInChunk = 100;

Future<List<T>> _readAll<T extends SupabaseDataRow>(
  SupabaseTable<T> table,
  PostgrestTransformBuilder Function(PostgrestFilterBuilder) queryFn,
) async {
  final all = <T>[];
  var offset = 0;
  while (true) {
    final page = await table.queryRowsPage(
      queryFn: queryFn,
      offset: offset,
      pageSize: _kPageSize,
    );
    all.addAll(page);
    if (page.length < _kPageSize) return all;
    offset += _kPageSize;
  }
}

/// PostgREST filters: the column is NULL or '' (both mean "unassigned", as
/// `TyreLot.isAssigned` treats blanks).
const String kTyreUnassignedCompNoFilter =
    'assigned_comp_no.is.null,assigned_comp_no.eq.';
const String kTyreUnassignedDriverFilter =
    'assigned_driver.is.null,assigned_driver.eq.';

/// All lots of the event with their tyres.
Future<List<TyreLot>> loadEventTyreLots(String eventId) async {
  final results = await Future.wait([
    _readAll<TyreLotsRow>(
      TyreLotsTable(),
      (q) => q.eq('event_id', eventId).order('id'),
    ),
    _readAll<TyreLotTyresRow>(
      TyreLotTyresTable(),
      (q) => q.eq('event_id', eventId).order('id'),
    ),
  ]);
  return buildTyreLots(
    results[0] as List<TyreLotsRow>,
    results[1] as List<TyreLotTyresRow>,
  );
}

/// The event's approved entries with driver names (from `app_users`).
Future<List<TyreEntry>> loadApprovedTyreEntries(String eventId) async {
  final regs = await EventRegistrationsTable().queryRows(
    queryFn: (q) => q
        .eq('event_id', eventId)
        .eq('status', 'approved')
        .order('entry_number', ascending: true),
  );
  final driverIds = uniqueIds(regs.map((r) => r.getField<String>('driver_id')));
  final names = <String, String>{};
  final pages = await Future.wait([
    for (final chunk in chunked(driverIds, _kInChunk))
      AppUsersTable()
          .queryRows(queryFn: (q) => q.inFilter('id', chunk))
          .catchError((Object e) {
        debugPrint('Tyre lots: error reading driver names: $e');
        return <AppUsersRow>[];
      }),
  ]);
  for (final rows in pages) {
    for (final u in rows) {
      final id = u.id;
      if (id != null) names[id] = (u.name ?? '').trim();
    }
  }
  return [
    for (final r in regs)
      TyreEntry(
        registrationId: r.id,
        entryNumber: r.entryNumber,
        category: r.category,
        driverName: names[r.getField<String>('driver_id')] ?? '',
      ),
  ];
}

/// Category names of the event in `category_order`.
Future<List<String>> loadTyreCategories(String eventId) async {
  final rows = await EventCategoriesTable().queryRows(
    queryFn: (q) =>
        q.eq('event_id', eventId).order('category_order', ascending: true),
  );
  final seen = <String>{};
  return [
    for (final r in rows)
      if ((r.getField<String>('category_name') ?? '').trim().isNotEmpty &&
          seen.add(normalizeTyreCategory(r.getField<String>('category_name'))))
        r.getField<String>('category_name')!.trim(),
  ];
}

/// Page state for the scrutineer Tyres page: the event's lots, approved
/// entries and categories, plus the writes. Reloads from the database after
/// every write (several scrutineers may work on one event).
class TyreLotsStore extends ChangeNotifier {
  TyreLotsStore(this.eventId);

  final String eventId;

  bool loading = false;
  bool loadFailed = false;
  bool loadedOnce = false;
  List<TyreLot> lots = const [];
  List<TyreEntry> entries = const [];
  List<String> categories = const [];

  bool _disposed = false;

  bool get hasEvent => eventId.trim().isNotEmpty;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Loads everything. On failure the previous data stays and [loadFailed]
  /// is set; returns false.
  Future<bool> load() async {
    if (!hasEvent) return false;
    loading = true;
    _notify();
    try {
      final results = await Future.wait([
        loadEventTyreLots(eventId),
        loadApprovedTyreEntries(eventId),
        loadTyreCategories(eventId).catchError((Object e) {
          debugPrint('Tyre lots: error reading categories: $e');
          return <String>[];
        }),
      ]);
      lots = results[0] as List<TyreLot>;
      entries = results[1] as List<TyreEntry>;
      final cats = results[2] as List<String>;
      categories = cats.isNotEmpty ? cats : _categoriesFromEntries(entries);
      loadFailed = false;
      loadedOnce = true;
      return true;
    } catch (e) {
      debugPrint('Tyre lots: load failed: $e');
      loadFailed = true;
      return false;
    } finally {
      loading = false;
      _notify();
    }
  }

  static List<String> _categoriesFromEntries(List<TyreEntry> entries) {
    final seen = <String>{};
    return [
      for (final e in entries)
        if ((e.category ?? '').trim().isNotEmpty &&
            seen.add(normalizeTyreCategory(e.category)))
          e.category!.trim(),
    ];
  }

  /// Saves a new lot. Returns an error message, or null on success.
  Future<String?> createLot({
    required String lotNumber,
    required String? category,
    required List<DraftTyreBatch> batches,
  }) async {
    // Fresh data first: another scrutineer may have registered these tyres.
    await load();
    final err = registerLotError(
      eventId: eventId,
      lotNumber: lotNumber,
      category: category,
      batches: batches,
      lots: lots,
    );
    if (err != null) return err;
    final cat = category!.trim();
    String? lotId;
    try {
      final lotRow = await TyreLotsTable().insert(tyreLotInsertData(
        eventId: eventId,
        lotNumber: lotNumber,
        category: cat,
      ));
      lotId = lotRow.id;
      if (lotId == null) throw StateError('tyre_lots insert returned no id');
      await SupaFlow.client.from('tyre_lot_tyres').insert(tyreRowsInsertData(
            lotId: lotId,
            eventId: eventId,
            batches: batches,
          ));
    } catch (e) {
      debugPrint('Tyre lots: save failed: $e');
      // Roll back a half-written lot (its tyres cascade-delete).
      final id = lotId;
      var rollbackFailed = false;
      if (id != null) {
        try {
          await TyreLotsTable().delete(matchingRows: (q) => q.eq('id', id));
        } catch (rollbackError) {
          debugPrint('Tyre lots: rollback failed: $rollbackError');
          rollbackFailed = true;
        }
      }
      await load();
      return rollbackFailed
          ? tyreLotMaybeIncompleteMessage(lotNumber)
          : tyreSaveErrorMessage(e, lotNumber, cat);
    }
    await load();
    return null;
  }

  /// Assigns [lot] to [entry]. Only while the lot is still unassigned in the
  /// database; returns an error message, or null on success.
  Future<String?> assignLot(TyreLot lot, TyreEntry entry) async {
    final id = lot.id;
    if (id == null) return kTyreAssignFailedMessage;
    final compNo = entry.compNo;
    if (compNo.isEmpty) return kTyreNoCompNoMessage;
    try {
      final rows = await TyreLotsTable().update(
        data: assignLotData(
          compNo: compNo,
          driverName: entry.driverName,
          now: DateTime.now(),
        ),
        matchingRows: (q) => q.eq('id', id).or(kTyreUnassignedCompNoFilter),
        returnRows: true,
      );
      if (rows.isEmpty) {
        await load();
        return kTyreLotAssignedElsewhereMessage;
      }
    } catch (e) {
      debugPrint('Tyre lots: assign failed: $e');
      return kTyreAssignFailedMessage;
    }
    await load();
    return null;
  }

  /// Removes [lot]'s assignment. Returns an error message, or null.
  Future<String?> unassignLot(TyreLot lot) async {
    final id = lot.id;
    if (id == null) return kTyreUnassignFailedMessage;
    try {
      await TyreLotsTable().update(
        data: kUnassignLotData,
        matchingRows: (q) => q.eq('id', id),
      );
    } catch (e) {
      debugPrint('Tyre lots: unassign failed: $e');
      return kTyreUnassignFailedMessage;
    }
    await load();
    return null;
  }

  /// Deletes an unassigned lot (its tyres cascade). Blocked once assigned,
  /// also when the database says it was assigned meanwhile.
  Future<String?> deleteLot(TyreLot lot) async {
    if (lot.isAssigned) return kTyreDeleteAssignedMessage;
    final id = lot.id;
    if (id == null) return kTyreDeleteFailedMessage;
    try {
      final rows = await TyreLotsTable().delete(
        matchingRows: (q) => q
            .eq('id', id)
            .or(kTyreUnassignedCompNoFilter)
            .or(kTyreUnassignedDriverFilter),
        returnRows: true,
      );
      if (rows.isEmpty) {
        await load();
        return kTyreDeleteAssignedMessage;
      }
    } catch (e) {
      debugPrint('Tyre lots: delete failed: $e');
      return kTyreDeleteFailedMessage;
    }
    await load();
    return null;
  }
}

/// The driver's own lots for one approved entry (Race Day sheet): lots of the
/// event assigned to the entry's number, same category, with their tyres.
Future<List<TyreLot>> loadDriverTyreLots({
  required String eventId,
  required int? entryNumber,
  required String? category,
}) async {
  if (eventId.trim().isEmpty || entryNumber == null) return const [];
  final lotRows = await TyreLotsTable().queryRows(
    queryFn: (q) => q
        .eq('event_id', eventId)
        .eq('assigned_comp_no', compNoForEntry(entryNumber)),
  );
  final mine =
      lotRows.where((r) => sameTyreCategory(r.category, category)).toList();
  final lotIds = uniqueIds(mine.map((r) => r.id));
  final tyres = <TyreLotTyresRow>[];
  for (final chunk in chunked(lotIds, _kInChunk)) {
    tyres.addAll(await TyreLotTyresTable()
        .queryRows(queryFn: (q) => q.inFilter('lot_id', chunk)));
  }
  return driverTyreLots(
    buildTyreLots(mine, tyres),
    entryNumber: entryNumber,
    category: category,
  );
}
