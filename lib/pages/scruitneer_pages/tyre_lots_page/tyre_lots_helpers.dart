// TA1 tyre lots (scrutineer side + driver view): pure rules, no Supabase or
// Firebase calls, so every rule here is unit-tested
// (test/unit/pages/tyre_lots_helpers_test.dart).
//
// Ported from the organiser app's TyreLotsStore (logic only). The organiser
// app still writes the same tables, so the stored text formats must stay the
// same: lot_number / category trimmed, assigned_comp_no = entry_number as
// text without padding, allocation 'Race' | 'Practice'.

import 'package:flutter/foundation.dart';

import '/backend/supabase/supabase.dart';

// ---- Scope ------------------------------------------------------------------

/// Event types (`events."eventType"`) whose events use tyre lots. One
/// constant: expand here when other championships start using lots.
const Set<String> kTyreLotEventTypes = {'Karting', 'Karting_IAME'};

/// True when the event type uses tyre lots.
bool isTyreLotEvent(String? eventType) =>
    eventType != null && kTyreLotEventTypes.contains(eventType.trim());

/// Scrutineer "Tyres" button on the landing event card: tyre-lot events only,
/// and not on the native iPhone app (user 2026-12-06: scrutineers use Android
/// or the web; no camera permission text change on iOS). Web on an iPhone is
/// still web, so it keeps the button.
bool showScrutineerTyresButton({
  required String? eventType,
  required bool isWeb,
  required TargetPlatform platform,
}) =>
    isTyreLotEvent(eventType) && (isWeb || platform != TargetPlatform.iOS);

// ---- Limits and values -------------------------------------------------------

const int kMaxBatchesPerLot = 3;
const int kMaxTyresPerBatch = 4;
const String kAllocationRace = 'Race';
const String kAllocationPractice = 'Practice';
const List<String> kTyreAllocations = [kAllocationRace, kAllocationPractice];

/// Shown wherever a value is missing (never a placeholder name).
const String kTyreDash = '-';

// ---- Messages ----------------------------------------------------------------

const String kTyreNoEventMessage = 'No event selected.';
const String kTyreChooseCategoryMessage = 'Choose a category.';
const String kTyreEnterLotNumberMessage = 'Enter a lot number.';
const String kTyreAddBatchMessage = 'Add at least one batch.';
const String kTyreAddBatchFirstMessage =
    'Add a batch first — choose Race or Practice.';
const String kTyreAllBatchesFullMessage =
    'All $kMaxBatchesPerLot batches are full.';
const String kTyreSameBarcodeTwiceMessage =
    'The same barcode was scanned twice in this lot.';
const String kTyreBarcodeTakenMessage =
    'One of these barcodes is already registered for this event.';
const String kTyreSaveFailedMessage =
    'Could not save the lot. Please try again.';
const String kTyreLotSavedMessage = 'Tyre lot saved.';
const String kTyreLotAssignedElsewhereMessage =
    'This lot was just assigned to someone else. The list has been reloaded.';
const String kTyreAssignFailedMessage =
    'Could not assign the lot. Please try again.';
const String kTyreUnassignFailedMessage =
    'Could not remove the assignment. Please try again.';
const String kTyreDeleteAssignedMessage =
    'This lot is assigned to a driver and cannot be deleted.';
const String kTyreDeleteFailedMessage =
    'Could not delete the lot. Please try again.';
const String kTyreEnterCompNoMessage = 'Enter the comp no first.';
const String kTyreNoCompNoMessage = 'This entry has no competitor number.';

/// Driver Race Day "Allocated Tyres": nothing assigned (yet) to this entry.
const String kTyresNotAssignedTitle = 'Tyres Not Assigned Yet';
const String kTyresNotAssignedMessage =
    'No tyres have been assigned to you yet. Please check again later.';

/// Camera could not start (web needs https or localhost).
const String kTyreCameraUnavailableMessage =
    'The camera is not available here. Cameras only work on a secure '
    '(https) page and must not be in use by another app. You can still use '
    'a scanner gun or type the barcode.';
const String kTyreCameraDeniedMessage =
    'Camera access was denied. Allow the camera for this app or site, then '
    'open the scanner again. You can still use a scanner gun or type the '
    'barcode.';
const String kTyreCameraStuckMessage =
    'The camera is taking long to start. If the browser shows a camera '
    'prompt, tap Allow; otherwise allow the camera in the site settings and '
    'reload the page.';

/// The rollback of a failed save failed too: part of the lot may exist.
String tyreLotMaybeIncompleteMessage(String lotNumber) =>
    'Lot "${lotNumber.trim()}" could not be saved completely and may be '
    'incomplete. Please find it on the Lots tab and delete it, then register '
    'it again.';

String tyreBatchFullMessage(int batchNo) => batchNo < kMaxBatchesPerLot
    ? 'Batch $batchNo is full ($kMaxTyresPerBatch tyres) — add the next batch.'
    : kTyreAllBatchesFullMessage;

String tyreAlreadyInThisLotMessage(String code) =>
    'Tyre $code is already scanned into this lot.';

String tyreBelongsToLotMessage(String code, String lotNumber) =>
    'Tyre $code already belongs to lot "$lotNumber".';

String tyreLotExistsMessage(String lotNumber, String category) =>
    'Lot "$lotNumber" already exists in $category.';

String tyreBatchEmptyMessage(int batchNo) =>
    'Batch $batchNo has no tyres scanned.';

String tyreBatchAllocationMessage(int batchNo) =>
    'Choose Race or Practice for batch $batchNo.';

// ---- Text normalisation --------------------------------------------------------

/// Categories are compared trimmed and case-insensitively (the stored text is
/// shown as is).
String normalizeTyreCategory(String? category) =>
    (category ?? '').trim().toLowerCase();

bool sameTyreCategory(String? a, String? b) =>
    normalizeTyreCategory(a) == normalizeTyreCategory(b);

/// `assigned_comp_no` text for an entry number: the integer as text, no zero
/// padding ('7', '12', '123'); '' when the entry has no number.
String compNoForEntry(int? entryNumber) => entryNumber?.toString() ?? '';

/// A typed or stored comp no for comparing: trimmed; an all-digit value
/// loses its leading zeros ('07' -> '7', '000' -> '0'). Other text is only
/// trimmed.
String normalizeCompNo(String? compNo) {
  final t = (compNo ?? '').trim();
  if (t.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(t)) return t;
  final stripped = t.replaceFirst(RegExp(r'^0+'), '');
  return stripped.isEmpty ? '0' : stripped;
}

/// Same competitor number (after [normalizeCompNo]); blank never matches.
bool sameCompNo(String? a, String? b) {
  final na = normalizeCompNo(a);
  return na.isNotEmpty && na == normalizeCompNo(b);
}

/// Batch allocation for display; legacy rows have none.
String allocationLabel(String? allocation) {
  final a = (allocation ?? '').trim();
  return a.isEmpty ? kTyreDash : a;
}

/// Lot numbers sorted naturally: numbers by value, then text
/// case-insensitively.
int compareLotNumbers(String a, String b) {
  final na = int.tryParse(a.trim());
  final nb = int.tryParse(b.trim());
  if (na != null && nb != null) return na.compareTo(nb);
  if (na != null) return -1;
  if (nb != null) return 1;
  return a.trim().toLowerCase().compareTo(b.trim().toLowerCase());
}

// ---- Data -----------------------------------------------------------------------

/// One batch inside a lot: up to [kMaxTyresPerBatch] barcodes, 'Race' or
/// 'Practice' ('' on legacy rows).
class TyreBatch {
  const TyreBatch({
    required this.batchNo,
    required this.allocation,
    required this.barcodes,
  });

  final int batchNo;
  final String allocation;
  final List<String> barcodes;
}

/// A tyre lot of an event: lot number + category + batches, maybe assigned to
/// a competitor number.
class TyreLot {
  const TyreLot({
    required this.id,
    required this.lotNumber,
    required this.category,
    required this.batches,
    this.assignedCompNo,
    this.assignedDriver,
    this.assignedAt,
    this.createdAt,
  });

  final String? id;
  final String lotNumber;
  final String? category;
  final List<TyreBatch> batches;
  final String? assignedCompNo;
  final String? assignedDriver;
  final DateTime? assignedAt;
  final DateTime? createdAt;

  /// Every barcode of the lot, batch by batch.
  List<String> get barcodes => [for (final b in batches) ...b.barcodes];

  int get tyreCount => batches.fold(0, (n, b) => n + b.barcodes.length);

  /// Organiser rule: assigned when either the comp no or the driver is set.
  bool get isAssigned =>
      (assignedCompNo?.trim().isNotEmpty ?? false) ||
      (assignedDriver?.trim().isNotEmpty ?? false);

  String get categoryLabel {
    final c = (category ?? '').trim();
    return c.isEmpty ? kTyreDash : c;
  }
}

/// Groups the event's tyre rows into their lots. Tyres without a lot id or
/// barcode are skipped; lots without tyres keep an empty batch list; a NULL
/// batch_no counts as batch 1 and a NULL allocation as ''.
List<TyreLot> buildTyreLots(
  List<TyreLotsRow> lotRows,
  List<TyreLotTyresRow> tyreRows,
) {
  final byLot = <String, Map<int, List<(int, String, String)>>>{};
  for (final t in tyreRows) {
    final lotId = t.getField<String>('lot_id');
    final code = (t.getField<String>('barcode') ?? '').trim();
    if (lotId == null || code.isEmpty) continue;
    final batchNo = t.batchNo ?? 1;
    byLot.putIfAbsent(lotId, () => {}).putIfAbsent(batchNo, () => []).add(
      (t.position ?? 0, (t.allocation ?? '').trim(), code),
    );
  }
  final lots = <TyreLot>[];
  for (final r in lotRows) {
    final batchMap = byLot[r.id] ?? const {};
    final batchNos = batchMap.keys.toList()..sort();
    lots.add(TyreLot(
      id: r.id,
      lotNumber: (r.getField<String>('lot_number') ?? '').trim(),
      category: r.category,
      assignedCompNo: r.assignedCompNo,
      assignedDriver: r.assignedDriver,
      assignedAt: r.assignedAt,
      createdAt: r.createdAt,
      batches: [
        for (final n in batchNos)
          () {
            final tyres = [...batchMap[n]!]
              ..sort((a, b) => a.$1.compareTo(b.$1));
            final allocation = tyres
                .map((t) => t.$2)
                .firstWhere((a) => a.isNotEmpty, orElse: () => '');
            return TyreBatch(
              batchNo: n,
              allocation: allocation,
              barcodes: [for (final t in tyres) t.$3],
            );
          }(),
      ],
    ));
  }
  return lots;
}

/// An approved entry of the event (for assigning and checking).
class TyreEntry {
  const TyreEntry({
    required this.registrationId,
    required this.entryNumber,
    required this.category,
    required this.driverName,
  });

  final String? registrationId;
  final int? entryNumber;
  final String? category;

  /// Driver name from `app_users` ('' when unknown).
  final String driverName;

  String get compNo => compNoForEntry(entryNumber);

  String get driverLabel {
    final n = driverName.trim();
    return n.isEmpty ? kTyreDash : n;
  }

  String get categoryLabel {
    final c = (category ?? '').trim();
    return c.isEmpty ? kTyreDash : c;
  }
}

// ---- Register --------------------------------------------------------------------

/// The lot (if any) holding [barcode] (exact, trimmed match).
TyreLot? lotWithBarcode(List<TyreLot> lots, String barcode) {
  final code = barcode.trim();
  if (code.isEmpty) return null;
  for (final l in lots) {
    if (l.barcodes.contains(code)) return l;
  }
  return null;
}

/// Lot numbers are unique per category (trimmed, case-insensitive).
bool lotNumberExists(List<TyreLot> lots, String lotNumber, String category) {
  final n = lotNumber.trim().toLowerCase();
  return lots.any((l) =>
      l.lotNumber.trim().toLowerCase() == n &&
      sameTyreCategory(l.category, category));
}

/// A batch being scanned on the Register tab.
class DraftTyreBatch {
  DraftTyreBatch(this.allocation, [List<String>? codes])
      : codes = codes ?? <String>[];

  final String allocation;
  final List<String> codes;

  bool get isFull => codes.length >= kMaxTyresPerBatch;
}

/// Every batch is open with room (no batch, or the last one has room).
bool draftCanScan(List<DraftTyreBatch> batches) =>
    batches.isNotEmpty && !batches.last.isFull;

/// 3 batches, all full: nothing more can be scanned.
bool draftLotFull(List<DraftTyreBatch> batches) =>
    batches.length >= kMaxBatchesPerLot && batches.last.isFull;

/// Another batch may be added (fewer than 3, and the last one has a tyre).
bool draftCanAddBatch(List<DraftTyreBatch> batches) =>
    batches.length < kMaxBatchesPerLot &&
    (batches.isEmpty || batches.last.codes.isNotEmpty);

/// Every batch has at least one tyre: the lot may be saved.
bool draftLotReady(List<DraftTyreBatch> batches) =>
    batches.isNotEmpty && batches.every((b) => b.codes.isNotEmpty);

/// Why [code] can't go into the open batch, or null when it can. Same order
/// as the organiser app: no batch, batch full, already in this lot, in
/// another lot of the event.
String? scanAddError({
  required List<DraftTyreBatch> batches,
  required String code,
  required List<TyreLot> lots,
}) {
  final c = code.trim();
  if (batches.isEmpty) return kTyreAddBatchFirstMessage;
  if (batches.last.isFull) return tyreBatchFullMessage(batches.length);
  if (batches.any((b) => b.codes.contains(c))) {
    return tyreAlreadyInThisLotMessage(c);
  }
  final other = lotWithBarcode(lots, c);
  if (other != null) return tyreBelongsToLotMessage(c, other.lotNumber);
  return null;
}

/// Final check before saving a lot (organiser `createLot` rules). Returns the
/// message, or null when the lot may be written.
String? registerLotError({
  required String eventId,
  required String lotNumber,
  required String? category,
  required List<DraftTyreBatch> batches,
  required List<TyreLot> lots,
}) {
  final lotNo = lotNumber.trim();
  final cat = (category ?? '').trim();
  if (eventId.trim().isEmpty) return kTyreNoEventMessage;
  if (cat.isEmpty) return kTyreChooseCategoryMessage;
  if (lotNo.isEmpty) return kTyreEnterLotNumberMessage;
  if (batches.isEmpty) return kTyreAddBatchMessage;
  if (batches.length > kMaxBatchesPerLot) {
    return 'A lot can hold at most $kMaxBatchesPerLot batches.';
  }
  final all = <String>[];
  for (var i = 0; i < batches.length; i++) {
    final codes = batches[i]
        .codes
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    if (codes.isEmpty) return tyreBatchEmptyMessage(i + 1);
    if (codes.length > kMaxTyresPerBatch) {
      return 'Batch ${i + 1} can hold at most $kMaxTyresPerBatch tyres.';
    }
    if (!kTyreAllocations.contains(batches[i].allocation.trim())) {
      return tyreBatchAllocationMessage(i + 1);
    }
    all.addAll(codes);
  }
  if (all.toSet().length != all.length) return kTyreSameBarcodeTwiceMessage;
  if (lotNumberExists(lots, lotNo, cat))
    return tyreLotExistsMessage(lotNo, cat);
  for (final c in all) {
    final other = lotWithBarcode(lots, c);
    if (other != null) return tyreBelongsToLotMessage(c, other.lotNumber);
  }
  return null;
}

/// `tyre_lots` insert for a new lot.
Map<String, dynamic> tyreLotInsertData({
  required String eventId,
  required String lotNumber,
  required String category,
}) =>
    {
      'event_id': eventId,
      'lot_number': lotNumber.trim(),
      'category': category.trim(),
    };

/// `tyre_lot_tyres` inserts for a new lot: position 1..n within each batch,
/// batch_no 1..3 in order, the batch's allocation on every tyre.
List<Map<String, dynamic>> tyreRowsInsertData({
  required String lotId,
  required String eventId,
  required List<DraftTyreBatch> batches,
}) {
  final rows = <Map<String, dynamic>>[];
  for (var b = 0; b < batches.length; b++) {
    final codes = batches[b]
        .codes
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    for (var i = 0; i < codes.length; i++) {
      rows.add({
        'lot_id': lotId,
        'event_id': eventId,
        'barcode': codes[i],
        'position': i + 1,
        'batch_no': b + 1,
        'allocation': batches[b].allocation.trim(),
      });
    }
  }
  return rows;
}

/// Friendly text for a failed lot save (no raw backend text).
String tyreSaveErrorMessage(Object error, String lotNumber, String category) {
  final msg = '$error';
  if (msg.contains('tyre_lot_tyres_event_id_barcode_key')) {
    return kTyreBarcodeTakenMessage;
  }
  if (msg.contains('tyre_lots_event_cat_lot_key')) {
    return tyreLotExistsMessage(lotNumber.trim(), category.trim());
  }
  if (msg.contains('duplicate key') || msg.contains('23505')) {
    return kTyreBarcodeTakenMessage;
  }
  return kTyreSaveFailedMessage;
}

// ---- Assign ------------------------------------------------------------------------

/// `tyre_lots` update for an assignment (UTC time, comp no without padding).
Map<String, dynamic> assignLotData({
  required String compNo,
  required String? driverName,
  required DateTime now,
}) {
  final name = driverName?.trim() ?? '';
  return {
    'assigned_comp_no': compNo.trim(),
    'assigned_driver': name.isEmpty ? null : name,
    'assigned_at': now.toUtc().toIso8601String(),
  };
}

/// `tyre_lots` update that removes an assignment.
const Map<String, dynamic> kUnassignLotData = {
  'assigned_comp_no': null,
  'assigned_driver': null,
  'assigned_at': null,
};

/// Approved entries grouped by category (categories in [categoryOrder] first,
/// then the rest alphabetically), each group sorted by entry number (entries
/// without a number last).
List<(String, List<TyreEntry>)> groupEntriesByCategory(
  List<TyreEntry> entries, {
  List<String> categoryOrder = const [],
}) {
  final groups = <String, List<TyreEntry>>{};
  final labels = <String, String>{};
  for (final e in entries) {
    final key = normalizeTyreCategory(e.category);
    groups.putIfAbsent(key, () => []).add(e);
    labels.putIfAbsent(key, () => e.categoryLabel);
  }
  final order = [for (final c in categoryOrder) normalizeTyreCategory(c)];
  final keys = groups.keys.toList()
    ..sort((a, b) {
      final ia = order.indexOf(a);
      final ib = order.indexOf(b);
      if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
      if (ia >= 0) return -1;
      if (ib >= 0) return 1;
      return a.compareTo(b);
    });
  return [
    for (final k in keys)
      (
        labels[k]!,
        groups[k]!
          ..sort((a, b) {
            final na = a.entryNumber;
            final nb = b.entryNumber;
            if (na == null && nb == null) return 0;
            if (na == null) return 1;
            if (nb == null) return -1;
            return na.compareTo(nb);
          }),
      ),
  ];
}

/// Lots assigned to [compNo] in [category] (an entry may hold several).
List<TyreLot> lotsForEntry(
  List<TyreLot> lots, {
  required String compNo,
  required String? category,
}) {
  if (normalizeCompNo(compNo).isEmpty) return const [];
  return lots
      .where((l) =>
          sameCompNo(l.assignedCompNo, compNo) &&
          sameTyreCategory(l.category, category))
      .toList()
    ..sort((a, b) => compareLotNumbers(a.lotNumber, b.lotNumber));
}

/// Lots the picker offers for an entry: not assigned, same category,
/// lot number containing [search] (case-insensitive), natural order.
List<TyreLot> assignableLots(
  List<TyreLot> lots, {
  required String? category,
  String search = '',
}) {
  final q = search.trim().toLowerCase();
  return lots
      .where((l) => !l.isAssigned)
      .where((l) => sameTyreCategory(l.category, category))
      .where((l) => q.isEmpty || l.lotNumber.toLowerCase().contains(q))
      .toList()
    ..sort((a, b) => compareLotNumbers(a.lotNumber, b.lotNumber));
}

/// Registered-lots list search: lot no, category, comp no, driver or any
/// barcode; assigned lots first, then by lot number.
List<TyreLot> searchTyreLots(List<TyreLot> lots, String query) {
  final q = query.trim().toLowerCase();
  final hits = q.isEmpty
      ? List.of(lots)
      : lots
          .where((l) =>
              l.lotNumber.toLowerCase().contains(q) ||
              (l.category ?? '').toLowerCase().contains(q) ||
              (l.assignedCompNo ?? '').toLowerCase().contains(q) ||
              (l.assignedDriver ?? '').toLowerCase().contains(q) ||
              l.barcodes.any((b) => b.toLowerCase().contains(q)))
          .toList();
  hits.sort((a, b) {
    if (a.isAssigned != b.isAssigned) return a.isAssigned ? -1 : 1;
    final byCat = normalizeTyreCategory(a.category)
        .compareTo(normalizeTyreCategory(b.category));
    if (byCat != 0) return byCat;
    return compareLotNumbers(a.lotNumber, b.lotNumber);
  });
  return hits;
}

/// Name to show for a lot's competitor: the stored `assigned_driver` text,
/// else the approved entry with that comp no + category, else '-'.
String driverNameForLot(TyreLot lot, List<TyreEntry> entries) {
  final stored = (lot.assignedDriver ?? '').trim();
  if (stored.isNotEmpty) return stored;
  final n = lot.assignedCompNo;
  if (normalizeCompNo(n).isEmpty) return kTyreDash;
  for (final e in entries) {
    if (sameCompNo(e.compNo, n) && sameTyreCategory(e.category, lot.category)) {
      return e.driverLabel;
    }
  }
  return kTyreDash;
}

// ---- Check -----------------------------------------------------------------------

/// Result of checking one tyre against the competitor being checked.
enum TyreCheckStatus {
  /// The tyre is in a lot assigned to this competitor.
  ok,

  /// The tyre's lot is assigned to another competitor.
  wrongCompetitor,

  /// The tyre's lot is not assigned to anyone yet.
  notAssigned,

  /// The barcode is not in any lot of this event.
  unknown,
}

class TyreCheckResult {
  const TyreCheckResult(this.status, this.barcode, [this.lot]);

  final TyreCheckStatus status;
  final String barcode;
  final TyreLot? lot;
}

/// Classifies a scanned tyre for competitor [compNo]. When [category] is set
/// the lot must be in that category too (comp nos may repeat across
/// categories). Wrong competitor only: no Practice/Race rule yet.
TyreCheckResult classifyTyreForCompetitor({
  required List<TyreLot> lots,
  required String barcode,
  required String compNo,
  String? category,
}) {
  final code = barcode.trim();
  final lot = lotWithBarcode(lots, code);
  if (lot == null) return TyreCheckResult(TyreCheckStatus.unknown, code);
  if (!lot.isAssigned) {
    return TyreCheckResult(TyreCheckStatus.notAssigned, code, lot);
  }
  final sameComp = sameCompNo(lot.assignedCompNo, compNo);
  final catOk = category == null ||
      category.trim().isEmpty ||
      sameTyreCategory(lot.category, category);
  return TyreCheckResult(
    sameComp && catOk ? TyreCheckStatus.ok : TyreCheckStatus.wrongCompetitor,
    code,
    lot,
  );
}

/// Approved entries whose comp no is exactly [compNo] (one per category).
List<TyreEntry> entriesWithCompNo(List<TyreEntry> entries, String compNo) {
  if (normalizeCompNo(compNo).isEmpty) return const [];
  return entries.where((e) => sameCompNo(e.compNo, compNo)).toList();
}

/// "Choose the category for comp X." (comp no in several categories).
String tyreChooseCompCategoryMessage(String compNo) =>
    'Choose the category for comp ${normalizeCompNo(compNo)}.';

/// The comp no exists in 2+ categories and no matching category is picked:
/// scanning must wait until the scrutineer picks one.
bool checkNeedsCategory(
  List<TyreEntry> entries, {
  required String compNo,
  required String? category,
}) {
  final m = entriesWithCompNo(entries, compNo);
  if (m.length < 2) return false;
  return category == null ||
      category.trim().isEmpty ||
      !m.any((e) => sameTyreCategory(e.category, category));
}

/// "Who has this": an exact barcode first (one lot), otherwise every lot with
/// that lot number (case-insensitive; the same number may exist in several
/// categories).
List<TyreLot> lookupTyreCode(List<TyreLot> lots, String query) {
  final q = query.trim();
  if (q.isEmpty) return const [];
  final byBarcode = lotWithBarcode(lots, q);
  if (byBarcode != null) return [byBarcode];
  final n = q.toLowerCase();
  return lots.where((l) => l.lotNumber.trim().toLowerCase() == n).toList()
    ..sort((a, b) => normalizeTyreCategory(a.category)
        .compareTo(normalizeTyreCategory(b.category)));
}

/// Quick "Scan to check" answer for one scanned tyre.
enum TyreScanStatus { assigned, notAssigned, notRegistered }

class TyreScanInfo {
  const TyreScanInfo(this.status, this.barcode, {this.lot, this.driverName});

  final TyreScanStatus status;
  final String barcode;
  final TyreLot? lot;
  final String? driverName;

  /// Batch of the scanned tyre inside its lot (null when unknown).
  TyreBatch? get batch {
    final l = lot;
    if (l == null) return null;
    for (final b in l.batches) {
      if (b.barcodes.contains(barcode)) return b;
    }
    return null;
  }
}

TyreScanInfo describeScannedTyre({
  required List<TyreLot> lots,
  required List<TyreEntry> entries,
  required String barcode,
}) {
  final code = barcode.trim();
  final lot = lotWithBarcode(lots, code);
  if (lot == null) return TyreScanInfo(TyreScanStatus.notRegistered, code);
  if (!lot.isAssigned) {
    return TyreScanInfo(TyreScanStatus.notAssigned, code, lot: lot);
  }
  return TyreScanInfo(
    TyreScanStatus.assigned,
    code,
    lot: lot,
    driverName: driverNameForLot(lot, entries),
  );
}

/// Ignores a code seen again within [window] (a barcode held in front of the
/// camera fires on every frame).
class ScanCooldown {
  ScanCooldown({this.window = const Duration(seconds: 2)});

  final Duration window;
  final Map<String, DateTime> _seenAt = {};

  /// True when [code] should be handled now.
  bool accept(String code, DateTime now) {
    final c = code.trim();
    if (c.isEmpty) return false;
    final last = _seenAt[c];
    _seenAt[c] = now;
    return last == null || now.difference(last) >= window;
  }
}

// ---- Driver view -------------------------------------------------------------------

/// The driver's own lots for one approved entry: assigned to the entry's
/// number (as text) in the same category. Never other competitors' lots.
List<TyreLot> driverTyreLots(
  List<TyreLot> lots, {
  required int? entryNumber,
  required String? category,
}) {
  if (entryNumber == null) return const [];
  return lotsForEntry(lots,
      compNo: compNoForEntry(entryNumber), category: category);
}

// ---- Scan answers (texts for the scan dialog and the Check tab) -----------------

/// Colour family of a scan answer (theme success / accent4 / error / blue).
enum TyreScanTone { neutral, success, warning, error }

/// What is shown for one scanned or looked-up code.
class TyreScanFeedback {
  const TyreScanFeedback({
    required this.tone,
    required this.title,
    this.lines = const [],
  });

  final TyreScanTone tone;
  final String title;
  final List<String> lines;
}

/// "Lot 12 · MicroMAX · Batch 1 (Race)" style detail line.
String tyreLotLine(TyreLot lot, [TyreBatch? batch]) {
  final parts = [
    'Lot ${lot.lotNumber.isEmpty ? kTyreDash : lot.lotNumber}',
    lot.categoryLabel,
    if (batch != null)
      'Batch ${batch.batchNo} (${allocationLabel(batch.allocation)})',
  ];
  return parts.join(' · ');
}

/// "Comp no 7 · driver name" line for an assigned lot.
String tyreCompLine(String? compNo, String driverName) {
  final n = (compNo ?? '').trim();
  return 'Comp no ${n.isEmpty ? kTyreDash : n} · $driverName';
}

/// Quick "Scan to check": which lot, category, comp no and driver a tyre
/// belongs to.
TyreScanFeedback quickScanFeedback(TyreScanInfo info) {
  final lot = info.lot;
  switch (info.status) {
    case TyreScanStatus.notRegistered:
      return TyreScanFeedback(
        tone: TyreScanTone.error,
        title: 'Tyre ${info.barcode}: not registered for this event',
      );
    case TyreScanStatus.notAssigned:
      return TyreScanFeedback(
        tone: TyreScanTone.warning,
        title: 'Tyre ${info.barcode}: not assigned yet',
        lines: [tyreLotLine(lot!, info.batch)],
      );
    case TyreScanStatus.assigned:
      return TyreScanFeedback(
        tone: TyreScanTone.success,
        title:
            'Tyre ${info.barcode}: ${tyreCompLine(lot!.assignedCompNo, info.driverName ?? kTyreDash)}',
        lines: [tyreLotLine(lot, info.batch)],
      );
  }
}

/// Cross-check answer for one tyre against the competitor being checked.
TyreScanFeedback checkFeedback(
  TyreCheckResult result,
  List<TyreEntry> entries,
) {
  final lot = result.lot;
  TyreBatch? batch;
  if (lot != null) {
    for (final b in lot.batches) {
      if (b.barcodes.contains(result.barcode)) batch = b;
    }
  }
  switch (result.status) {
    case TyreCheckStatus.ok:
      return TyreScanFeedback(
        tone: TyreScanTone.success,
        title: 'OK: tyre ${result.barcode}',
        lines: [tyreLotLine(lot!, batch)],
      );
    case TyreCheckStatus.wrongCompetitor:
      return TyreScanFeedback(
        tone: TyreScanTone.error,
        title: 'WRONG: tyre ${result.barcode} belongs to another competitor',
        lines: [
          tyreLotLine(lot!, batch),
          tyreCompLine(lot.assignedCompNo, driverNameForLot(lot, entries)),
        ],
      );
    case TyreCheckStatus.notAssigned:
      return TyreScanFeedback(
        tone: TyreScanTone.error,
        title: 'WRONG: tyre ${result.barcode} is in a lot not assigned yet',
        lines: [tyreLotLine(lot!, batch)],
      );
    case TyreCheckStatus.unknown:
      return TyreScanFeedback(
        tone: TyreScanTone.warning,
        title:
            'UNKNOWN: tyre ${result.barcode} is not registered for this event',
      );
  }
}

/// "Race", "Practice", "Race / Practice" (batch order) or '-' for a lot.
String lotAllocationSummary(TyreLot lot) {
  final seen = <String>[];
  for (final b in lot.batches) {
    final a = b.allocation.trim();
    if (a.isNotEmpty && !seen.contains(a)) seen.add(a);
  }
  return seen.isEmpty ? kTyreDash : seen.join(' / ');
}

/// "3 batches · 12 tyres" (singular aware).
String lotSizeSummary(TyreLot lot) {
  final b = lot.batches.length;
  final t = lot.tyreCount;
  return '$b ${b == 1 ? 'batch' : 'batches'} · $t ${t == 1 ? 'tyre' : 'tyres'}';
}
