# Tyre lots module — source bundle (Race Manage Pro)

Flutter (web-first) + Supabase. Tyre lot registration (scanner gun / camera), batch Race/Practice allocation, driver assignment and race-day lookup — plus engine seals (up to 2 numbered seals per competitor, captured in the Entry List next to tyre lots and answered by the same "Find Assignment" lookup).

## pubspec.yaml (relevant dependencies)
```yaml
  mobile_scanner: ^7.4.0
  flutter_riverpod: ^2.6.1
  supabase_flutter: 2.9.0
  # package:web (used by camera_probe_web.dart) is not listed directly; it comes in through mobile_scanner
```

## docs/db/tyre_lots.sql
```sql
-- Race Manage Pro — Tyre Lots module.
-- A lot is 4 tyres (one set), identified by a lot number, scoped to an event.
-- Each tyre carries a barcode; a barcode may appear only once per event, and a
-- lot number may be used only once per event. Lots are later assigned to a
-- driver (assignment fields exist now; the assignment UI is a later phase).
-- Run in the Supabase SQL editor (project rapbhkvgkjmcmlbamwlz).
-- Mirrors: lib/backend/supabase/database/tables/{tyre_lots,tyre_lot_tyres}.dart

create table if not exists public.tyre_lots (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  event_id    uuid not null,
  lot_number  text not null,
  -- driver assignment (later phase)
  assigned_comp_no text,
  assigned_driver  text,
  assigned_at      timestamptz,
  unique (event_id, lot_number)
);
create index if not exists tyre_lots_event_id_idx on public.tyre_lots (event_id);

create table if not exists public.tyre_lot_tyres (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  lot_id      uuid not null references public.tyre_lots (id) on delete cascade,
  event_id    uuid not null,
  barcode     text not null,
  position    int  not null default 1,  -- 1..4 within the lot (scan order)
  unique (event_id, barcode)
);
create index if not exists tyre_lot_tyres_lot_id_idx on public.tyre_lot_tyres (lot_id);
create index if not exists tyre_lot_tyres_event_id_idx on public.tyre_lot_tyres (event_id);

-- RLS: app talks to Supabase with the ANON key (auth is Firebase-side), so
-- policies apply to public — same as the other app-writable tables.
alter table public.tyre_lots      enable row level security;
alter table public.tyre_lot_tyres enable row level security;
drop policy if exists "tyre_lots rw"      on public.tyre_lots;
drop policy if exists "tyre_lot_tyres rw" on public.tyre_lot_tyres;
create policy "tyre_lots rw" on public.tyre_lots
  for all using (true) with check (true);
create policy "tyre_lot_tyres rw" on public.tyre_lot_tyres
  for all using (true) with check (true);

```

## docs/db/tyre_lots_batches.sql
```sql
-- Tyre lots are organised into batches: up to 3 batches per lot, up to 4
-- tyres per batch (max 12 tyres per lot). Each batch is allocated to
-- 'Race' or 'Practice' when it is added. Stored denormalised on the tyre
-- rows (all tyres of a batch share batch_no + allocation).
-- Existing tyres become batch 1 with no allocation. Idempotent.
alter table public.tyre_lot_tyres add column if not exists batch_no   int not null default 1;
alter table public.tyre_lot_tyres add column if not exists allocation text;

-- Lot numbers are unique per CATEGORY (the same lot number may repeat in
-- other categories of the event).
alter table public.tyre_lots drop constraint if exists tyre_lots_event_id_lot_number_key;
create unique index if not exists tyre_lots_event_cat_lot_key
  on public.tyre_lots (event_id, category, lot_number);

```

## docs/db/tyre_lots_category.sql
```sql
-- Tyre lots belong to an event category (mandatory in the app when
-- registering a lot). Idempotent — safe to re-run.
alter table public.tyre_lots add column if not exists category text;

```

## lib/backend/supabase/database/tables/tyre_lots.dart
```dart
import '../database.dart';

/// A tyre lot: one set of exactly 4 tyres for an event, identified by a lot
/// number (unique per event). The 4 tyres live in `tyre_lot_tyres`. The
/// assigned_* fields are filled when the lot is allocated to a driver
/// (later phase). See docs/db/tyre_lots.sql.
class TyreLotsTable extends SupabaseTable<TyreLotsRow> {
  @override
  String get tableName => 'tyre_lots';

  @override
  TyreLotsRow createRow(Map<String, dynamic> data) => TyreLotsRow(data);
}

class TyreLotsRow extends SupabaseDataRow {
  TyreLotsRow(super.data);

  @override
  SupabaseTable get table => TyreLotsTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);

  String? get eventId => getField<String>('event_id');
  set eventId(String? value) => setField<String>('event_id', value);

  String? get lotNumber => getField<String>('lot_number');
  set lotNumber(String? value) => setField<String>('lot_number', value);

  String? get category => getField<String>('category');
  set category(String? value) => setField<String>('category', value);

  String? get assignedCompNo => getField<String>('assigned_comp_no');
  set assignedCompNo(String? value) =>
      setField<String>('assigned_comp_no', value);

  String? get assignedDriver => getField<String>('assigned_driver');
  set assignedDriver(String? value) =>
      setField<String>('assigned_driver', value);

  DateTime? get assignedAt => getField<DateTime>('assigned_at');
  set assignedAt(DateTime? value) => setField<DateTime>('assigned_at', value);
}

```

## lib/backend/supabase/database/tables/tyre_lot_tyres.dart
```dart
import '../database.dart';

/// One tyre in a tyre lot — a scanned barcode. Exactly 4 rows per lot
/// (enforced app-side); a barcode is unique per event (enforced by the DB).
/// See docs/db/tyre_lots.sql.
class TyreLotTyresTable extends SupabaseTable<TyreLotTyresRow> {
  @override
  String get tableName => 'tyre_lot_tyres';

  @override
  TyreLotTyresRow createRow(Map<String, dynamic> data) => TyreLotTyresRow(data);
}

class TyreLotTyresRow extends SupabaseDataRow {
  TyreLotTyresRow(super.data);

  @override
  SupabaseTable get table => TyreLotTyresTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);

  String? get lotId => getField<String>('lot_id');
  set lotId(String? value) => setField<String>('lot_id', value);

  String? get eventId => getField<String>('event_id');
  set eventId(String? value) => setField<String>('event_id', value);

  String? get barcode => getField<String>('barcode');
  set barcode(String? value) => setField<String>('barcode', value);

  int? get position => getField<int>('position');
  set position(int? value) => setField<int>('position', value);

  int? get batchNo => getField<int>('batch_no');
  set batchNo(int? value) => setField<int>('batch_no', value);

  /// Batch allocation: 'Race' or 'Practice'.
  String? get allocation => getField<String>('allocation');
  set allocation(String? value) => setField<String>('allocation', value);
}

```

## lib/state/tyre_lots_store.dart
```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/backend/supabase/supabase.dart';

/// One batch inside a tyre lot: up to [TyreLotsStore.maxTyresPerBatch]
/// scanned tyres, allocated to 'Race' or 'Practice'.
class TyreBatch {
  TyreBatch({
    required this.batchNo,
    required this.allocation,
    required this.barcodes,
  });

  int batchNo;
  String allocation; // 'Race' | 'Practice' ('' for pre-batch legacy rows)
  List<String> barcodes;
}

/// A tyre lot for an event: a lot number + up to
/// [TyreLotsStore.maxBatchesPerLot] batches of tyres, in a category.
/// Later assigned to a driver.
class TyreLot {
  TyreLot({
    this.id,
    required this.lotNumber,
    required this.batches,
    this.category,
    this.assignedCompNo,
    this.assignedDriver,
    this.createdAt,
  });

  String? id;
  String lotNumber;
  List<TyreBatch> batches;
  String? category;
  String? assignedCompNo;
  String? assignedDriver;
  DateTime? createdAt;

  /// All barcodes across batches (scan order).
  List<String> get barcodes => [for (final b in batches) ...b.barcodes];

  bool get isAssigned =>
      (assignedCompNo?.trim().isNotEmpty ?? false) ||
      (assignedDriver?.trim().isNotEmpty ?? false);
}

/// Event-scoped tyre lots: a lot is a lot number + category + up to
/// [maxBatchesPerLot] batches (each allocated Race/Practice, each holding up
/// to [maxTyresPerBatch] scanned barcodes). Barcodes are unique per event;
/// lot numbers are unique per category — checked here for a friendly error,
/// and enforced by DB unique constraints as backstop.
class TyreLotsStore extends ChangeNotifier {
  static const int maxBatchesPerLot = 3;
  static const int maxTyresPerBatch = 4;
  static const List<String> kAllocations = ['Race', 'Practice'];

  String? _loadedEventId;
  bool loading = false;
  String? loadError;

  final List<TyreLot> lots = [];

  bool isLoadedFor(String eventId) => _loadedEventId == eventId;

  String get _eventId => _loadedEventId ?? '';

  Future<void> loadFor(String eventId) async {
    _loadedEventId = eventId;
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final lotRows = await TyreLotsTable().queryRows(
        queryFn: (q) => q.eqOrNull('event_id', eventId).order('created_at'),
      );
      final tyreRows = await TyreLotTyresTable().queryRows(
        queryFn: (q) => q
            .eqOrNull('event_id', eventId)
            .order('batch_no', ascending: true)
            .order('position', ascending: true),
      );
      // lot id → batch no → batch
      final byLot = <String, Map<int, TyreBatch>>{};
      for (final t in tyreRows) {
        final lotId = t.lotId;
        final code = t.barcode?.trim() ?? '';
        if (lotId == null || code.isEmpty) continue;
        final bn = t.batchNo ?? 1;
        final batch = byLot
            .putIfAbsent(lotId, () => {})
            .putIfAbsent(
                bn,
                () => TyreBatch(
                    batchNo: bn,
                    allocation: t.allocation ?? '',
                    barcodes: []));
        batch.barcodes.add(code);
      }
      lots
        ..clear()
        ..addAll(lotRows.map((r) {
          final batchMap = byLot[r.id] ?? {};
          final nos = batchMap.keys.toList()..sort();
          return TyreLot(
            id: r.id,
            lotNumber: r.lotNumber ?? '',
            batches: [for (final n in nos) batchMap[n]!],
            category: r.category,
            assignedCompNo: r.assignedCompNo,
            assignedDriver: r.assignedDriver,
            createdAt: r.createdAt,
          );
        }));
    } catch (e) {
      lots.clear();
      loadError = '$e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// The lot (if any) that already contains [barcode] in this event.
  TyreLot? lotWithBarcode(String barcode) {
    final code = barcode.trim();
    if (code.isEmpty) return null;
    for (final l in lots) {
      if (l.barcodes.contains(code)) return l;
    }
    return null;
  }

  /// Lot numbers are unique per CATEGORY — the same number may exist in
  /// different categories of the event.
  bool lotNumberExists(String lotNumber, String category) {
    final n = lotNumber.trim().toLowerCase();
    final c = category.trim().toLowerCase();
    return lots.any((l) =>
        l.lotNumber.trim().toLowerCase() == n &&
        (l.category ?? '').trim().toLowerCase() == c);
  }

  /// Create a lot from 1–[maxBatchesPerLot] batches (each 1–
  /// [maxTyresPerBatch] barcodes, allocated Race/Practice) in a category.
  /// Returns an error message, or null on success.
  Future<String?> createLot(
      String lotNumber, String? category, List<TyreBatch> batches) async {
    final lotNo = lotNumber.trim();
    final cat = (category ?? '').trim();
    if (_eventId.isEmpty) return 'No event selected.';
    if (cat.isEmpty) return 'Choose a category.';
    if (lotNo.isEmpty) return 'Enter a lot number.';
    if (batches.isEmpty) return 'Add at least one batch.';
    if (batches.length > maxBatchesPerLot) {
      return 'A lot can hold at most $maxBatchesPerLot batches.';
    }
    final clean = <TyreBatch>[];
    for (var i = 0; i < batches.length; i++) {
      final codes = batches[i]
          .barcodes
          .map((b) => b.trim())
          .where((b) => b.isNotEmpty)
          .toList();
      final alloc = batches[i].allocation.trim();
      if (codes.isEmpty) return 'Batch ${i + 1} has no tyres scanned.';
      if (codes.length > maxTyresPerBatch) {
        return 'Batch ${i + 1} can hold at most $maxTyresPerBatch tyres.';
      }
      if (!kAllocations.contains(alloc)) {
        return 'Choose Race or Practice for batch ${i + 1}.';
      }
      clean.add(TyreBatch(batchNo: i + 1, allocation: alloc, barcodes: codes));
    }
    final all = [for (final b in clean) ...b.barcodes];
    if (all.toSet().length != all.length) {
      return 'The same barcode was scanned twice in this lot.';
    }
    if (lotNumberExists(lotNo, cat)) {
      return 'Lot "$lotNo" already exists in $cat.';
    }
    for (final c in all) {
      final other = lotWithBarcode(c);
      if (other != null) {
        return 'Tyre $c is already in lot "${other.lotNumber}".';
      }
    }

    TyreLotsRow? lotRow;
    try {
      lotRow = await TyreLotsTable().insert({
        'event_id': _eventId,
        'lot_number': lotNo,
        'category': cat,
      });
      for (final b in clean) {
        for (var i = 0; i < b.barcodes.length; i++) {
          await TyreLotTyresTable().insert({
            'lot_id': lotRow.id,
            'event_id': _eventId,
            'barcode': b.barcodes[i],
            'position': i + 1,
            'batch_no': b.batchNo,
            'allocation': b.allocation,
          });
        }
      }
    } catch (e) {
      // Roll back a half-written lot (tyres cascade-delete with it).
      final id = lotRow?.id;
      if (id != null) {
        try {
          await TyreLotsTable()
              .delete(matchingRows: (q) => q.eqOrNull('id', id));
        } catch (_) {}
      }
      final msg = '$e';
      if (msg.contains('tyre_lot_tyres_event_id_barcode_key') ||
          msg.contains('duplicate key')) {
        return 'One of these barcodes is already registered for this event.';
      }
      return 'Could not save the lot: $e';
    }

    lots.add(TyreLot(
      id: lotRow.id,
      lotNumber: lotNo,
      batches: clean,
      category: cat,
      createdAt: lotRow.createdAt,
    ));
    notifyListeners();
    return null;
  }

  /// Lots assigned to a competitor number.
  List<TyreLot> lotsForComp(String compNo) {
    final n = compNo.trim();
    return lots.where((l) => (l.assignedCompNo ?? '').trim() == n).toList();
  }

  /// Lots not yet assigned to anyone.
  List<TyreLot> get unassignedLots =>
      lots.where((l) => !l.isAssigned).toList();

  /// Find a lot by its lot number (case-insensitive).
  TyreLot? lotByNumber(String lotNumber) {
    final n = lotNumber.trim().toLowerCase();
    if (n.isEmpty) return null;
    for (final l in lots) {
      if (l.lotNumber.trim().toLowerCase() == n) return l;
    }
    return null;
  }

  /// Assign a lot to a competitor. Returns an error message or null.
  Future<String?> assignLot(TyreLot lot,
      {required String compNo, String? driverName}) async {
    final id = lot.id;
    if (id == null) return 'Lot has no id.';
    final n = compNo.trim();
    if (n.isEmpty) return 'No competitor number.';
    try {
      await TyreLotsTable().update(
        data: {
          'assigned_comp_no': n,
          'assigned_driver': driverName?.trim(),
          'assigned_at': DateTime.now().toUtc().toIso8601String(),
        },
        matchingRows: (q) => q.eqOrNull('id', id),
      );
    } catch (e) {
      return 'Could not assign the lot: $e';
    }
    lot.assignedCompNo = n;
    lot.assignedDriver = driverName?.trim();
    notifyListeners();
    return null;
  }

  /// Remove a lot's driver assignment. Returns an error message or null.
  Future<String?> unassignLot(TyreLot lot) async {
    final id = lot.id;
    if (id == null) return 'Lot has no id.';
    try {
      await TyreLotsTable().update(
        data: {
          'assigned_comp_no': null,
          'assigned_driver': null,
          'assigned_at': null,
        },
        matchingRows: (q) => q.eqOrNull('id', id),
      );
    } catch (e) {
      return 'Could not unassign the lot: $e';
    }
    lot.assignedCompNo = null;
    lot.assignedDriver = null;
    notifyListeners();
    return null;
  }

  /// Delete a lot (blocked once assigned to a driver).
  Future<String?> deleteLot(TyreLot lot) async {
    if (lot.isAssigned) {
      return 'This lot is assigned to a driver and cannot be deleted.';
    }
    final id = lot.id;
    if (id == null) return 'Lot has no id.';
    try {
      await TyreLotsTable().delete(matchingRows: (q) => q.eqOrNull('id', id));
    } catch (e) {
      return 'Could not delete the lot: $e';
    }
    lots.remove(lot);
    notifyListeners();
    return null;
  }
}

final tyreLotsStoreProvider =
    ChangeNotifierProvider<TyreLotsStore>((ref) => TyreLotsStore());

```

## lib/pages/tyre_lots/tyre_lots_model.dart
```dart
import '/core/app_exports.dart';
import '/pages/fully_functional_horizontal/fully_functional_horizontal_widget.dart';
import 'tyre_lots_widget.dart' show TyreLotsWidget;
import 'package:flutter/material.dart';

class TyreLotsModel extends AppModel<TyreLotsWidget> {
  // Model for FullyFunctionalHorizontal component.
  late FullyFunctionalHorizontalModel fullyFunctionalHorizontalModel;

  @override
  void initState(BuildContext context) {
    fullyFunctionalHorizontalModel =
        createModel(context, () => FullyFunctionalHorizontalModel());
  }

  @override
  void dispose() {
    fullyFunctionalHorizontalModel.dispose();
  }
}

```

## lib/pages/tyre_lots/tyre_lots_widget.dart
```dart
import 'dart:async';

import '/backend/supabase/supabase.dart';
import '/theme/app_theme.dart';
import '/core/app_exports.dart';
import '/pages/fully_functional_horizontal/fully_functional_horizontal_widget.dart';
import '/widgets/app_scaffold.dart';
import '/widgets/app_nav_drawer.dart';
import '/state/engine_seals_store.dart';
import '/state/tyre_lots_store.dart';
import '/utils/race_order.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '/state/app_state_provider.dart';
import 'camera_probe_stub.dart'
    if (dart.library.js_interop) 'camera_probe_web.dart';
import 'tyre_lots_model.dart';
export 'tyre_lots_model.dart';

/// Tyre Lots — register tyre lots for the event. Choose the category and a
/// lot number, then add up to 3 batches (each allocated Race or Practice as
/// it is added) and scan up to 4 tyre barcodes into each (scanner gun,
/// camera, or typed + Enter). Barcodes are unique per event; lot numbers are
/// unique per category. Lots are assigned to drivers from the Entry List —
/// assigned lots cannot be deleted.
class TyreLotsWidget extends ConsumerStatefulWidget {
  const TyreLotsWidget({super.key, this.view = 'register'});

  /// 'register' (Tyre Lots page) or 'lookup' (Find Assignment page) — each
  /// has its own route and left-menu entry.
  final String view;

  static String routeName = 'TyreLots';
  static String routePath = '/tyreLots';
  static String lookupRouteName = 'FindAssignment';
  static String lookupRoutePath = '/findAssignment';

  @override
  ConsumerState<TyreLotsWidget> createState() => _TyreLotsWidgetState();
}

class _TyreLotsWidgetState extends ConsumerState<TyreLotsWidget> {
  late TyreLotsModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  final _lotNoCtrl = TextEditingController();
  final _scanCtrl = TextEditingController();
  final _scanFocus = FocusNode();
  final List<_DraftBatch> _batches = [];
  String? _scanError;
  bool _saving = false;
  String _search = '';

  /// Event categories — a lot must belong to one.
  List<String> _categoryOptions = [];
  String? _lotCategory;

  /// 'register' — create lots; 'lookup' — race-day lot → competitor lookup.
  /// Fixed per page: /tyreLots registers, /findAssignment looks up.
  late final String _view = widget.view;
  final _lookupCtrl = TextEditingController();
  final _lookupFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => TyreLotsModel());
    if (_view == 'lookup') {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _lookupFocus.requestFocus());
    }
    final eid = AppState().choosenEventID;
    if (eid.isNotEmpty && !ref.read(tyreLotsStoreProvider).isLoadedFor(eid)) {
      ref.read(tyreLotsStoreProvider).loadFor(eid);
    }
    // Engine seals feed the assignment lookup alongside tyre barcodes.
    if (eid.isNotEmpty &&
        !ref.read(engineSealsStoreProvider).isLoadedFor(eid)) {
      ref.read(engineSealsStoreProvider).loadFor(eid);
    }
    _loadCategories(eid);
    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  Future<void> _loadCategories(String eventId) async {
    if (eventId.isEmpty) return;
    try {
      final rows = await EventCategoriesTable().queryRows(
        queryFn: (q) => q.eqOrNull('event_id', eventId).order('category_order', ascending: true),
      );
      if (mounted) {
        setState(() => _categoryOptions = rows
            .map((r) => r.categoryName)
            .where((n) => n.isNotEmpty)
            .toList()
          ..sort(compareCategories));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _lotNoCtrl.dispose();
    _scanCtrl.dispose();
    _scanFocus.dispose();
    _lookupCtrl.dispose();
    _lookupFocus.dispose();
    _model.dispose();
    super.dispose();
  }

  int get _tyreCount => _batches.fold(0, (n, b) => n + b.codes.length);

  _DraftBatch? get _active => _batches.isEmpty ? null : _batches.last;

  bool get _activeFull =>
      _active != null &&
      _active!.codes.length >= TyreLotsStore.maxTyresPerBatch;

  /// 3 batches, all full — nothing more can be scanned.
  bool get _lotFull =>
      _batches.length >= TyreLotsStore.maxBatchesPerLot && _activeFull;

  /// A batch is open with room for more tyres.
  bool get _canScan => _active != null && !_activeFull;

  /// Every batch has at least one tyre — the lot may be saved.
  bool get _lotReady =>
      _batches.isNotEmpty && _batches.every((b) => b.codes.isNotEmpty);

  /// Validate a barcode against this lot + the event, and add it when OK.
  /// Shared by the keyboard-wedge field and the camera scanner.
  /// Returns the error message, or null when the tyre was added.
  String? _tryAdd(TyreLotsStore store, String code) {
    String? err;
    if (_batches.isEmpty) {
      err = 'Add a batch first — choose Race or Practice.';
    } else if (_activeFull) {
      err = _batches.length < TyreLotsStore.maxBatchesPerLot
          ? 'Batch ${_batches.length} is full '
              '(${TyreLotsStore.maxTyresPerBatch} tyres) — add the next batch.'
          : 'All ${TyreLotsStore.maxBatchesPerLot} batches are full.';
    } else if (_batches.any((b) => b.codes.contains(code))) {
      err = 'Tyre $code is already scanned into this lot.';
    } else {
      final other = store.lotWithBarcode(code);
      if (other != null) {
        err = 'Tyre $code already belongs to lot "${other.lotNumber}".';
      }
    }
    setState(() {
      _scanError = err;
      if (err == null) _active!.codes.add(code);
    });
    return err;
  }

  /// Add a batch (max 3): the operator picks the allocation as they add it.
  Future<void> _addBatch() async {
    if (_batches.length >= TyreLotsStore.maxBatchesPerLot) return;
    final theme = AppTheme.of(context);
    final alloc = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.secondaryBackground,
        title: Text('Batch ${_batches.length + 1} — allocation'),
        content: Row(
          children: TyreLotsStore.kAllocations
              .map((a) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(ctx, a),
                        style: FilledButton.styleFrom(
                          backgroundColor: a == 'Race'
                              ? theme.primary
                              : theme.info,
                          foregroundColor: theme.onPrimary,
                          padding:
                              const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: Icon(
                            a == 'Race'
                                ? Icons.sports_score_rounded
                                : Icons.settings_backup_restore_rounded,
                            size: 18),
                        label: Text(a.toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6)),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
    if (alloc == null) return;
    setState(() {
      _batches.add(_DraftBatch(alloc));
      _scanError = null;
    });
    _scanFocus.requestFocus();
  }

  void _onScan(TyreLotsStore store, String raw) {
    final code = raw.trim();
    _scanCtrl.clear();
    if (code.isNotEmpty) _tryAdd(store, code);
    _scanFocus.requestFocus();
  }

  /// Live camera scanner dialog. Detected barcodes go through [_tryAdd] —
  /// same duplicate/limit rules as the keyboard path. Auto-closes when the
  /// lot reaches 4 tyres.
  Future<void> _openCameraScanner(TyreLotsStore store) async {
    final theme = AppTheme.of(context);
    final controller = MobileScannerController();
    String? flash;
    bool flashIsError = false;
    // Per-code cooldown: a barcode held in frame fires every poll; only act
    // on a code again after it has been out of the picture for a while.
    final seenAt = <String, DateTime>{};
    // Cameras normally start in 2-3s. If we're still waiting well past that,
    // the browser is almost always sitting on a hidden permission prompt —
    // tell the user where to unblock it instead of spinning forever.
    bool stuckHint = false;
    Timer? stuckTimer;
    String? probeResult;
    void Function(void Function())? dialogSetState;
    // Independent raw camera request — its verdict names the real blocker
    // when the scanner itself just hangs.
    unawaited(probeCamera().then((r) {
      probeResult = r;
      if (!r.startsWith('OK')) stuckHint = true;
      try {
        dialogSetState?.call(() {});
      } catch (_) {}
    }));
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          dialogSetState = setDialogState;
          stuckTimer ??= Timer(const Duration(seconds: 8), () {
            if (!controller.value.isInitialized) {
              stuckHint = true;
              try {
                setDialogState(() {});
              } catch (_) {}
            }
          });

          void handleDetect(BarcodeCapture capture) {
            if (_lotFull) return;
            final now = DateTime.now();
            // Process EVERY code in the frame — an already-scanned tyre
            // still in view must not mask the new one next to it.
            for (final b in capture.barcodes) {
              final raw = (b.rawValue ?? '').trim();
              if (raw.isEmpty) continue;
              final last = seenAt[raw];
              if (last != null &&
                  now.difference(last) < const Duration(seconds: 2)) {
                continue;
              }
              seenAt[raw] = now;
              if (_batches.any((b) => b.codes.contains(raw))) {
                // Already in this lot: gentle nudge, keep scanning.
                setDialogState(() {
                  flash = 'Tyre $raw is already in this lot — '
                      'scan the next tyre.';
                  flashIsError = true;
                });
                continue;
              }
              final err = _tryAdd(store, raw);
              setDialogState(() {
                flash = err ??
                    'Batch ${_batches.length} · tyre '
                        '${_active?.codes.length ?? 0} added — $raw';
                flashIsError = err != null;
              });
              if (_lotFull) {
                Future.delayed(const Duration(milliseconds: 900), () {
                  if (ctx.mounted && Navigator.of(ctx).canPop()) {
                    Navigator.of(ctx).pop();
                  }
                });
                break;
              }
            }
          }

          return Dialog(
            backgroundColor: theme.secondaryBackground,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.qr_code_scanner_rounded,
                            color: theme.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('SCAN TYRES',
                              style: theme.titleMedium.override(
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryText,
                                  letterSpacing: 0.6)),
                        ),
                        _progressRing(theme),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close_rounded,
                              color: theme.secondaryText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 340,
                        child: MobileScanner(
                          controller: controller,
                          onDetect: handleDetect,
                          placeholderBuilder: (context) => Container(
                            color: theme.onPrimary,
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white70),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                      stuckHint
                                          ? 'The camera request is stuck.'
                                          : 'Starting camera…',
                                      style: TextStyle(
                                          color: stuckHint
                                              ? theme.warning
                                              : Colors.white,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  Text(
                                    stuckHint
                                        ? 'The browser is holding the camera '
                                            'permission without asking.\n\n'
                                            'Fix: tap the lock icon next to '
                                            'the web address → Site settings '
                                            '→ Camera → Allow, then reload '
                                            'this page.\nAlso close any app '
                                            'already using the camera.'
                                        : 'If the browser asks for camera '
                                            'access, tap Allow.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: Colors.white.applyAlpha(0.7),
                                        fontSize: 12,
                                        height: 1.5),
                                  ),
                                  if (probeResult != null &&
                                      !probeResult!.startsWith('OK')) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.white.applyAlpha(0.06),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Diagnostic: $probeResult',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: theme.warning,
                                            fontSize: 11.5,
                                            height: 1.4,
                                            fontFamily: 'monospace'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          errorBuilder: (context, error) => Container(
                            color: theme.onPrimary,
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.no_photography_rounded,
                                      color: theme.error, size: 32),
                                  const SizedBox(height: 12),
                                  Text(
                                    error.errorCode ==
                                            MobileScannerErrorCode
                                                .permissionDenied
                                        ? 'Camera access was denied.\n'
                                            'Allow the camera for this site '
                                            '(camera icon in the address '
                                            'bar), then reopen the scanner.'
                                        : 'Camera unavailable: '
                                            '${error.errorDetails?.message ?? error.errorCode.name}\n'
                                            'Cameras only work on https:// '
                                            'or localhost, and the camera '
                                            'must not be in use by another '
                                            'app.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white70, height: 1.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: flash == null
                            ? theme.primaryBackground
                            : (flashIsError ? theme.error : theme.success)
                                .applyAlpha(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            flash == null
                                ? Icons.center_focus_strong_rounded
                                : (flashIsError
                                    ? Icons.error_outline_rounded
                                    : Icons.check_circle_rounded),
                            size: 18,
                            color: flash == null
                                ? theme.secondaryText
                                : (flashIsError ? theme.error : theme.success),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              flash ??
                                  'Point the camera at a tyre barcode — it '
                                      'registers automatically.',
                              style: theme.bodySmall.override(
                                  color: flash == null
                                      ? theme.secondaryText
                                      : (flashIsError
                                          ? theme.error
                                          : theme.success),
                                  letterSpacing: 0.0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Torch',
                          onPressed: () => controller.toggleTorch(),
                          icon: Icon(Icons.flashlight_on_rounded,
                              color: theme.secondaryText),
                        ),
                        IconButton(
                          tooltip: 'Switch camera',
                          onPressed: () => controller.switchCamera(),
                          icon: Icon(Icons.cameraswitch_rounded,
                              color: theme.secondaryText),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text('Done',
                              style: TextStyle(
                                  color: theme.primary,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    stuckTimer?.cancel();
    await controller.dispose();
  }

  Future<void> _saveLot(TyreLotsStore store) async {
    setState(() {
      _saving = true;
      _scanError = null;
    });
    final err = await store.createLot(
        _lotNoCtrl.text,
        _lotCategory,
        [
          for (var i = 0; i < _batches.length; i++)
            TyreBatch(
                batchNo: i + 1,
                allocation: _batches[i].allocation,
                barcodes: List.of(_batches[i].codes)),
        ]);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _scanError = err;
      if (err == null) {
        _batches.clear();
        _lotNoCtrl.clear();
        _scanCtrl.clear();
      }
    });
    if (err == null) {
      final theme = AppTheme.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Tyre lot saved.',
            style: TextStyle(color: theme.primaryText)),
        backgroundColor: theme.secondaryBackground,
      ));
    }
  }

  Future<void> _confirmDelete(TyreLotsStore store, TyreLot lot) async {
    final theme = AppTheme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete tyre lot?'),
        content: Text(
            'Lot "${lot.lotNumber}" and its ${lot.barcodes.length} tyre '
            'barcodes will be removed. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: theme.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final err = await store.deleteLot(lot);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appStateProvider);
    final store = ref.watch(tyreLotsStoreProvider);
    // The assignment lookup answers for engine seals too.
    final seals = ref.watch(engineSealsStoreProvider);
    final theme = AppTheme.of(context);

    final lookup = _view == 'lookup';
    return Title(
      title: lookup ? 'Find Assignment' : 'Tyre Lots',
      color: theme.primary.withAlpha(0XFF),
      child: AppScaffold(
        scaffoldKey: scaffoldKey,
        drawer: AppNavDrawer(
            activeTab: lookup ? '12' : '10', eventName: AppState().eventName),
        backgroundColor: theme.primaryBackground,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            wrapWithModel(
              model: _model.fullyFunctionalHorizontalModel,
              updateCallback: () => safeSetState(() {}),
              child: FullyFunctionalHorizontalWidget(
                activeTab: lookup ? '12' : '10',
                eventName: AppState().eventName,
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1000;
                  return SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _header(theme, store),
                              const SizedBox(height: 16),
                              if (_view == 'lookup')
                                _lookupView(theme, store, seals)
                              else if (wide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                        width: 420,
                                        child: _scanCard(theme, store)),
                                    const SizedBox(width: 20),
                                    Expanded(child: _lotsPanel(theme, store)),
                                  ],
                                )
                              else ...[
                                _scanCard(theme, store),
                                const SizedBox(height: 20),
                                _lotsPanel(theme, store),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(AppTheme theme, TyreLotsStore store) {
    if (_view == 'lookup') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Find Assignment',
              style: theme.headlineMedium.override(
                  fontWeight: FontWeight.bold,
                  color: theme.primaryText,
                  letterSpacing: 0.0)),
          const SizedBox(height: 4),
          Text(
              'Scan or type a lot number, tyre barcode, or engine seal to see '
              'which competitor it is assigned to.',
              style: theme.bodyMedium
                  .override(color: theme.secondaryText, letterSpacing: 0.0)),
        ],
      );
    }
    final tyres = store.lots.fold<int>(0, (n, l) => n + l.barcodes.length);
    final assigned = store.lots.where((l) => l.isAssigned).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tyre Lots',
            style: theme.headlineMedium.override(
                fontWeight: FontWeight.bold,
                color: theme.primaryText,
                letterSpacing: 0.0)),
        const SizedBox(height: 4),
        Text(
            'Register tyre lots per category — up to '
            '${TyreLotsStore.maxBatchesPerLot} batches per lot, up to '
            '${TyreLotsStore.maxTyresPerBatch} tyres per batch, each batch '
            'allocated to Race or Practice. Lots are assigned to drivers '
            'later.',
            style: theme.bodyMedium
                .override(color: theme.secondaryText, letterSpacing: 0.0)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _stat(theme, Icons.inventory_2_outlined, '${store.lots.length}',
                'Lots'),
            _stat(theme, Icons.circle_outlined, '$tyres', 'Tyres scanned'),
            _stat(theme, Icons.person_outline, '$assigned', 'Assigned'),
            _stat(theme, Icons.lock_open_rounded,
                '${store.lots.length - assigned}', 'Available'),
          ],
        ),
      ],
    );
  }

  Widget _stat(AppTheme theme, IconData icon, String value, String label) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.alternate),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: theme.primary),
            const SizedBox(width: 8),
            Text(value,
                style: theme.titleMedium.override(
                    fontWeight: FontWeight.bold,
                    color: theme.primaryText,
                    letterSpacing: 0.0)),
            const SizedBox(width: 6),
            Text(label,
                style: theme.bodySmall
                    .override(color: theme.secondaryText, letterSpacing: 0.0)),
          ],
        ),
      );

  // ── View toggle ─────────────────────────────────────────────────────────────

  // ── Race-day lookup: lot number / barcode → competitor ─────────────────────

  Widget _lookupView(
      AppTheme theme, TyreLotsStore store, EngineSealsStore sealsStore) {
    final q = _lookupCtrl.text.trim();
    final ql = q.toLowerCase();
    final hit =
        q.isEmpty ? null : (store.lotByNumber(q) ?? store.lotWithBarcode(q));
    // An exact engine-seal match answers with the same "who has this" card.
    final sealHit = q.isEmpty ? null : sealsStore.sealWithNo(q);
    final sealMatches = q.isEmpty
        ? const <EngineSeal>[]
        : sealsStore.seals
            .where((s) =>
                s.sealNo.toLowerCase().contains(ql) ||
                s.compNo.toLowerCase().contains(ql) ||
                (s.driverName ?? '').toLowerCase().contains(ql))
            .toList();
    final matches = q.isEmpty
        ? List.of(store.lots)
        : store.lots
            .where((l) =>
                l.lotNumber.toLowerCase().contains(ql) ||
                (l.category ?? '').toLowerCase().contains(ql) ||
                (l.assignedCompNo ?? '').toLowerCase().contains(ql) ||
                (l.assignedDriver ?? '').toLowerCase().contains(ql) ||
                l.barcodes.any((b) => b.toLowerCase().contains(ql)))
            .toList();
    matches.sort((a, b) {
      if (a.isAssigned != b.isAssigned) return a.isAssigned ? -1 : 1;
      return a.lotNumber.toLowerCase().compareTo(b.lotNumber.toLowerCase());
    });

    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
        boxShadow: [
          BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 4),
              color: Colors.black.applyAlpha(0.06)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_search_rounded, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Text('WHO HAS THIS CODE?',
                  style: theme.titleMedium.override(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryText,
                      letterSpacing: 0.6)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _lookupCtrl,
                  focusNode: _lookupFocus,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) {
                    // Select the current code: the next scan types over it,
                    // so there's nothing to clear between karts.
                    _lookupCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _lookupCtrl.text.length);
                    _lookupFocus.requestFocus();
                  },
                  style: theme.titleMedium.override(
                      color: theme.primaryText,
                      fontFamily: 'monospace',
                      letterSpacing: 0.6),
                  decoration: _fieldDecoration(
                    theme,
                    'Lot number, tyre barcode or engine seal',
                    hint: 'Scan or type any code — or search comp / driver',
                    icon: Icons.search_rounded,
                  ).copyWith(
                    suffixIcon: _lookupCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: Icon(Icons.close_rounded,
                                size: 18, color: theme.secondaryText),
                            onPressed: () {
                              setState(() => _lookupCtrl.clear());
                              _lookupFocus.requestFocus();
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Scan a tyre with the camera',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _openLookupScanner,
                  child: Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: theme.primary.applyAlpha(0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.primary),
                    ),
                    child:
                        Icon(Icons.photo_camera_rounded, color: theme.primary),
                  ),
                ),
              ),
            ],
          ),
          if (hit != null) ...[
            const SizedBox(height: 16),
            _lookupResult(theme, hit),
          ],
          if (sealHit != null) ...[
            const SizedBox(height: 16),
            _sealResult(theme, sealHit),
          ],
          if (hit == null &&
              sealHit == null &&
              q.isNotEmpty &&
              matches.isEmpty &&
              sealMatches.isEmpty) ...[
            const SizedBox(height: 16),
            _notice(
                theme,
                'No tyre lot, tyre barcode, engine seal, competitor or driver '
                'matches "$q" in this event.'),
          ],
          if (sealMatches.isNotEmpty && sealHit == null) ...[
            const SizedBox(height: 18),
            Text('ENGINE SEALS (${sealMatches.length})',
                style: theme.labelMedium.override(
                    fontWeight: FontWeight.w800,
                    color: theme.secondaryText,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            ...sealMatches.map((s) => _sealRow(theme, s)),
          ],
          const SizedBox(height: 18),
          Text(
              q.isEmpty
                  ? 'ALL LOTS (${matches.length})'
                  : 'MATCHING LOTS (${matches.length})',
              style: theme.labelMedium.override(
                  fontWeight: FontWeight.w800,
                  color: theme.secondaryText,
                  letterSpacing: 0.8)),
          const SizedBox(height: 8),
          if (store.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (matches.isEmpty)
            _notice(
                theme,
                q.isEmpty
                    ? 'No tyre lots registered for this event yet.'
                    : 'No tyre lots match "$q".')
          else
            SizedBox(
              width: double.infinity,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(theme.accent1),
                headingRowHeight: 46,
                dataRowMinHeight: 44,
                dataRowMaxHeight: double.infinity,
                columnSpacing: 12,
                horizontalMargin: 12,
                headingTextStyle: TextStyle(
                    color: theme.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
                dataTextStyle: theme.bodyMedium.override(
                    color: theme.primaryText,
                    fontSize: 14,
                    letterSpacing: 0.0),
                columns: const [
                  DataColumn(label: Expanded(child: Text('LOT', softWrap: true)), columnWidth: FlexColumnWidth(1.0)),
                  DataColumn(label: Expanded(child: Text('CATEGORY', softWrap: true)), columnWidth: FlexColumnWidth(1.2)),
                  DataColumn(label: Expanded(child: Text('COMP NO.', softWrap: true)), columnWidth: FlexColumnWidth(0.8)),
                  DataColumn(label: Expanded(child: Text('DRIVER', softWrap: true)), columnWidth: FlexColumnWidth(1.8)),
                  DataColumn(label: Expanded(child: Text('BATCHES', softWrap: true)), columnWidth: FlexColumnWidth(1.5)),
                  DataColumn(label: Expanded(child: Text('TYRES', softWrap: true)), columnWidth: FlexColumnWidth(1.5)),
                ],
                rows: matches
                    .map((l) => DataRow(cells: [
                          DataCell(Text(l.lotNumber,
                              style: TextStyle(
                                  color: theme.primary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6))),
                          DataCell(Text(
                              l.category?.trim().isNotEmpty == true
                                  ? l.category!
                                  : '—',
                              style:
                                  TextStyle(color: theme.secondaryText))),
                          DataCell(Text(
                              l.isAssigned ? '#${l.assignedCompNo}' : '—',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: l.isAssigned
                                      ? theme.primaryText
                                      : theme.secondaryText))),
                          DataCell(Text(l.assignedDriver?.trim().isNotEmpty ==
                                  true
                              ? l.assignedDriver!
                              : (l.isAssigned ? '-' : 'Unassigned'))),
                          DataCell(Text(l.batches
                              .map((b) => b.allocation.isEmpty
                                  ? 'B${b.batchNo}'
                                  : 'B${b.batchNo} ${b.allocation[0]}')
                              .join(' · '))),
                          DataCell(Text('${l.barcodes.length}')),
                        ]))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  /// Single-shot camera scan for the assignment lookup: the first barcode
  /// detected closes the dialog and fills the lookup field, so the result
  /// card answers LOT → COMPETITOR immediately.
  Future<void> _openLookupScanner() async {
    final theme = AppTheme.of(context);
    final controller = MobileScannerController();
    var handled = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: theme.secondaryBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.person_search_rounded,
                        color: theme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('SCAN TYRE OR SEAL',
                          style: theme.titleMedium.override(
                              fontWeight: FontWeight.bold,
                              color: theme.primaryText,
                              letterSpacing: 0.6)),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: Icon(Icons.close_rounded,
                          color: theme.secondaryText),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 340,
                    child: MobileScanner(
                      controller: controller,
                      onDetect: (capture) {
                        if (handled) return;
                        final raw = capture.barcodes
                            .map((b) => (b.rawValue ?? '').trim())
                            .firstWhere((v) => v.isNotEmpty, orElse: () => '');
                        if (raw.isEmpty) return;
                        handled = true;
                        Navigator.of(ctx).pop();
                        setState(() {
                          _lookupCtrl.text = raw;
                          // Pre-select so the next scan (gun or typed)
                          // replaces this code automatically.
                          _lookupCtrl.selection = TextSelection(
                              baseOffset: 0, extentOffset: raw.length);
                        });
                        _lookupFocus.requestFocus();
                      },
                      placeholderBuilder: (context) => Container(
                        color: theme.onPrimary,
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white70),
                              ),
                              SizedBox(height: 14),
                              Text('Starting camera…',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      errorBuilder: (context, error) => Container(
                        color: theme.onPrimary,
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'Camera unavailable: '
                            '${error.errorDetails?.message ?? error.errorCode.name}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white70, height: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Scan any tyre of the set or an engine seal — the assigned '
                  'competitor shows immediately.',
                  textAlign: TextAlign.center,
                  style: theme.bodySmall.override(
                      color: theme.secondaryText, letterSpacing: 0.0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await controller.dispose();
  }

  /// Big race-day answer card for an engine seal: SEAL → COMPETITOR.
  Widget _sealResult(AppTheme theme, EngineSeal s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.success.applyAlpha(0.08),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: theme.success.applyAlpha(0.5), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_rounded, size: 15, color: theme.success),
              const SizedBox(width: 6),
              Text('ENGINE SEAL',
                  style: theme.labelSmall.override(
                      color: theme.success,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.onPrimary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.primary, width: 1.4),
                ),
                child: Text(s.sealNo,
                    style: TextStyle(
                        color: theme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: 1.2)),
              ),
              Icon(Icons.arrow_forward_rounded, color: theme.success),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.success.applyAlpha(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.success, width: 1.4),
                ),
                child: Text('#${s.compNo}',
                    style: TextStyle(
                        color: theme.success,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        letterSpacing: 1.0)),
              ),
              if (s.driverName?.trim().isNotEmpty ?? false)
                Text(s.driverName!,
                    style: theme.titleMedium.override(
                        color: theme.primaryText,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.0)),
            ],
          ),
        ],
      ),
    );
  }

  /// Compact engine-seal match row.
  Widget _sealRow(AppTheme theme, EngineSeal s) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.primaryBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.alternate),
        ),
        child: Row(
          children: [
            Icon(Icons.verified_outlined, size: 16, color: theme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(s.sealNo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium.override(
                      color: theme.primaryText,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3)),
            ),
            const SizedBox(width: 10),
            Text('#${s.compNo}',
                style: theme.bodyMedium.override(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.0)),
            if (s.driverName?.trim().isNotEmpty ?? false) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(s.driverName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.bodySmall.override(
                        color: theme.secondaryText, letterSpacing: 0.0)),
              ),
            ],
          ],
        ),
      );

  /// Big race-day answer card: LOT → COMPETITOR.
  Widget _lookupResult(AppTheme theme, TyreLot lot) {
    final assigned = lot.isAssigned;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: (assigned ? theme.success : theme.warning).applyAlpha(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: (assigned ? theme.success : theme.warning).applyAlpha(0.5),
            width: 1.4),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: theme.onPrimary,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.primary, width: 1.4),
            ),
            child: Text(lot.lotNumber,
                style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: 1.2)),
          ),
          if (lot.category?.trim().isNotEmpty ?? false)
            Text(lot.category!,
                style: theme.labelMedium.override(
                    color: theme.secondaryText,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4)),
          Icon(Icons.arrow_forward_rounded,
              color: assigned ? theme.success : theme.warning),
          if (assigned) ...[
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: theme.success.applyAlpha(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.success, width: 1.4),
              ),
              child: Text('#${lot.assignedCompNo}',
                  style: TextStyle(
                      color: theme.success,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      letterSpacing: 1.0)),
            ),
            if (lot.assignedDriver?.trim().isNotEmpty ?? false)
              Text(lot.assignedDriver!,
                  style: theme.titleMedium.override(
                      color: theme.primaryText,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.0)),
          ] else
            Text('Not assigned to any competitor yet',
                style: theme.titleSmall.override(
                    color: theme.warning,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.0)),
          ...lot.batches.map((b) {
            final color = b.allocation == 'Race'
                ? theme.primary
                : (b.allocation == 'Practice'
                    ? theme.info
                    : theme.secondaryText);
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.applyAlpha(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.applyAlpha(0.45)),
              ),
              child: Text(
                'B${b.batchNo}'
                '${b.allocation.isEmpty ? '' : ' ${b.allocation.toUpperCase()}'}'
                ' ×${b.barcodes.length}',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 11),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── New lot / scanning card ─────────────────────────────────────────────────

  Widget _scanCard(AppTheme theme, TyreLotsStore store) {
    final canSave = _lotReady &&
        _lotNoCtrl.text.trim().isNotEmpty &&
        (_lotCategory?.isNotEmpty ?? false) &&
        !_saving;
    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
        boxShadow: [
          BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 4),
              color: Colors.black.applyAlpha(0.06)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded,
                  color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Text('NEW TYRE LOT',
                  style: theme.titleMedium.override(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryText,
                      letterSpacing: 0.6)),
              const Spacer(),
              _progressRing(theme),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue:
                _categoryOptions.contains(_lotCategory) ? _lotCategory : null,
            isExpanded: true,
            onChanged: (v) => setState(() => _lotCategory = v),
            items: _categoryOptions
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            style: theme.bodyMedium
                .override(color: theme.primaryText, letterSpacing: 0.0),
            dropdownColor: theme.secondaryBackground,
            decoration: _fieldDecoration(theme, 'Category *',
                hint: _categoryOptions.isEmpty
                    ? 'No categories for this event'
                    : 'Choose the category',
                icon: Icons.category_rounded),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lotNoCtrl,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _scanFocus.requestFocus(),
            style: theme.bodyMedium
                .override(color: theme.primaryText, letterSpacing: 0.0),
            decoration: _fieldDecoration(theme, 'Lot number *',
                hint: 'e.g. LOT-001', icon: Icons.tag_rounded),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _scanCtrl,
                  focusNode: _scanFocus,
                  enabled: _canScan,
                  autofocus: false,
                  onSubmitted: (v) => _onScan(store, v),
                  style: theme.bodyMedium.override(
                      color: theme.primaryText,
                      fontFamily: 'monospace',
                      letterSpacing: 0.5),
                  decoration: _fieldDecoration(
                    theme,
                    _batches.isEmpty
                        ? 'Add a batch to start scanning'
                        : (_canScan
                            ? 'Batch ${_batches.length} · scan tyre '
                                '${(_active?.codes.length ?? 0) + 1} of '
                                '${TyreLotsStore.maxTyresPerBatch}'
                            : (_lotFull
                                ? 'All batches full — save the lot'
                                : 'Batch ${_batches.length} full — add the next batch')),
                    hint: _canScan
                        ? 'Scanner gun, or type + Enter'
                        : null,
                    icon: Icons.qr_code_2_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Scan with camera',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: !_canScan ? null : () => _openCameraScanner(store),
                  child: Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: !_canScan
                          ? theme.alternate
                          : theme.primary.applyAlpha(0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: !_canScan ? theme.alternate : theme.primary),
                    ),
                    child: Icon(Icons.photo_camera_rounded,
                        color:
                            !_canScan ? theme.secondaryText : theme.primary),
                  ),
                ),
              ),
            ],
          ),
          if (_scanError != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.error.applyAlpha(0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.error.applyAlpha(0.4)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded,
                      color: theme.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_scanError!,
                        style: theme.bodySmall.override(
                            color: theme.error, letterSpacing: 0.0)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          ..._batches.asMap().entries.map((e) => _batchCard(theme, e.key)),
          if (_batches.length < TyreLotsStore.maxBatchesPerLot)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                onPressed: _addBatch,
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.primary,
                  side: BorderSide(color: theme.primary.applyAlpha(0.6)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  minimumSize: const Size.fromHeight(0),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                    _batches.isEmpty
                        ? 'Add batch 1 — choose Race / Practice'
                        : 'Add batch ${_batches.length + 1} of '
                            '${TyreLotsStore.maxBatchesPerLot}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, letterSpacing: 0.3)),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: canSave ? () => _saveLot(store) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.primary,
                    // Near-black on gold — readable in both themes.
                    foregroundColor: theme.onPrimary,
                    disabledBackgroundColor: theme.alternate,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(_saving ? 'Saving…' : 'Save lot',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, letterSpacing: 0.4)),
                ),
              ),
              if (_batches.isNotEmpty || _lotNoCtrl.text.isNotEmpty) ...[
                const SizedBox(width: 10),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                            _batches.clear();
                            _lotNoCtrl.clear();
                            _scanCtrl.clear();
                            _scanError = null;
                          }),
                  child: Text('Clear',
                      style: TextStyle(color: theme.secondaryText)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(AppTheme theme, String label,
          {String? hint, IconData? icon}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon:
            icon == null ? null : Icon(icon, color: theme.secondaryText),
        labelStyle: theme.labelMedium
            .override(color: theme.secondaryText, letterSpacing: 0.0),
        hintStyle: theme.bodySmall
            .override(color: theme.secondaryText, letterSpacing: 0.0),
        filled: true,
        fillColor: theme.primaryBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.alternate),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.alternate),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.primary, width: 2),
        ),
      );

  Widget _progressRing(AppTheme theme) {
    final ready = _lotReady;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (ready ? theme.success : theme.primary).applyAlpha(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
          '$_tyreCount tyres · ${_batches.length}/'
          '${TyreLotsStore.maxBatchesPerLot} batches',
          style: TextStyle(
              color: ready ? theme.success : theme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 12.5)),
    );
  }

  /// Allocation chip: gold for Race, blue for Practice.
  Widget _allocChip(AppTheme theme, String allocation, {double fontSize = 11}) {
    final isRace = allocation == 'Race';
    final color = isRace ? theme.primary : theme.info;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.applyAlpha(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.applyAlpha(0.5)),
      ),
      child: Text(
        allocation.isEmpty ? '—' : allocation.toUpperCase(),
        style: TextStyle(
            color: color, fontWeight: FontWeight.w800, fontSize: fontSize),
      ),
    );
  }

  /// One draft batch: header (number + allocation + remove) and its slots.
  Widget _batchCard(AppTheme theme, int index) {
    final b = _batches[index];
    final isActive = index == _batches.length - 1;
    final slotCount = b.codes.length +
        ((isActive && b.codes.length < TyreLotsStore.maxTyresPerBatch) ? 1 : 0);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isActive ? theme.primary.applyAlpha(0.5) : theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('BATCH ${index + 1}',
                  style: theme.labelMedium.override(
                      color: theme.primaryText,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
              const SizedBox(width: 8),
              _allocChip(theme, b.allocation),
              const Spacer(),
              Text('${b.codes.length}/${TyreLotsStore.maxTyresPerBatch}',
                  style: theme.labelSmall.override(
                      color: theme.secondaryText, letterSpacing: 0.2)),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Remove batch',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() {
                    _batches.removeAt(index);
                    _scanError = null;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded,
                        size: 16, color: theme.error),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List.generate(slotCount, (i) => _tyreSlot(theme, b, i)),
        ],
      ),
    );
  }

  Widget _tyreSlot(AppTheme theme, _DraftBatch b, int i) {
    final filled = i < b.codes.length;
    final code = filled ? b.codes[i] : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: filled
              ? theme.success.applyAlpha(0.08)
              : theme.secondaryBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: filled ? theme.success.applyAlpha(0.5) : theme.alternate),
        ),
        child: Row(
          children: [
            Icon(
              filled
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              size: 17,
              color: filled ? theme.success : theme.secondaryText,
            ),
            const SizedBox(width: 10),
            Text('TYRE ${i + 1}',
                style: theme.labelSmall.override(
                    color: theme.secondaryText,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                code ?? 'Waiting for scan…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium.override(
                  color: filled ? theme.primaryText : theme.secondaryText,
                  fontFamily: filled ? 'monospace' : null,
                  fontWeight: filled ? FontWeight.w600 : FontWeight.w400,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            if (filled)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() {
                  b.codes.removeAt(i);
                  _scanError = null;
                  _scanFocus.requestFocus();
                }),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child:
                      Icon(Icons.close_rounded, size: 16, color: theme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Registered lots panel ───────────────────────────────────────────────────

  Widget _lotsPanel(AppTheme theme, TyreLotsStore store) {
    final q = _search.trim().toLowerCase();
    final lots = q.isEmpty
        ? store.lots
        : store.lots
            .where((l) =>
                l.lotNumber.toLowerCase().contains(q) ||
                (l.category ?? '').toLowerCase().contains(q) ||
                l.barcodes.any((b) => b.toLowerCase().contains(q)) ||
                (l.assignedCompNo ?? '').toLowerCase().contains(q))
            .toList();
    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
        boxShadow: [
          BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 4),
              color: Colors.black.applyAlpha(0.06)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Text('REGISTERED LOTS',
                  style: theme.titleMedium.override(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryText,
                      letterSpacing: 0.6)),
              const Spacer(),
              SizedBox(
                width: 220,
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: theme.bodySmall
                      .override(color: theme.primaryText, letterSpacing: 0.0),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search lot / barcode',
                    hintStyle: theme.bodySmall.override(
                        color: theme.secondaryText, letterSpacing: 0.0),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 18, color: theme.secondaryText),
                    filled: true,
                    fillColor: theme.primaryBackground,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: theme.alternate),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: theme.alternate),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (store.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (store.loadError != null)
            _notice(theme,
                'Could not load tyre lots. If this is the first run, make sure '
                'docs/db/tyre_lots.sql has been applied in Supabase.',
                isError: true)
          else if (lots.isEmpty)
            _notice(
                theme,
                q.isEmpty
                    ? 'No tyre lots yet — scan the first set on the left.'
                    : 'No lots match "$_search".')
          else
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 640 ? 2 : 1;
              const gap = 12.0;
              final w = (c.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: lots
                    .map((l) =>
                        SizedBox(width: w, child: _lotCard(theme, store, l)))
                    .toList(),
              );
            }),
        ],
      ),
    );
  }

  Widget _notice(AppTheme theme, String msg, {bool isError = false}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
        decoration: BoxDecoration(
          color: theme.primaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isError ? theme.error.applyAlpha(0.4) : theme.alternate),
        ),
        child: Center(
          child: Text(msg,
              textAlign: TextAlign.center,
              style: theme.bodyMedium.override(
                  color: isError ? theme.error : theme.secondaryText,
                  letterSpacing: 0.0)),
        ),
      );

  Widget _lotCard(AppTheme theme, TyreLotsStore store, TyreLot lot) {
    return Container(
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.alternate),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Lot number plate.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.onPrimary,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.primary, width: 1.4),
                ),
                child: Text(
                  lot.lotNumber,
                  style: TextStyle(
                      color: theme.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 1.0),
                ),
              ),
              if (lot.category?.trim().isNotEmpty ?? false) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.primary.applyAlpha(0.10),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: theme.primary.applyAlpha(0.35)),
                    ),
                    child: Text(
                      lot.category!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.labelSmall.override(
                          color: theme.primaryText,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (lot.isAssigned)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.success.applyAlpha(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_rounded,
                          size: 13, color: theme.success),
                      const SizedBox(width: 4),
                      Text(
                        lot.assignedCompNo?.trim().isNotEmpty ?? false
                            ? '#${lot.assignedCompNo}'
                            : (lot.assignedDriver ?? 'Assigned'),
                        style: TextStyle(
                            color: theme.success,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                Tooltip(
                  message: 'Delete lot',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _confirmDelete(store, lot),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.delete_outline_rounded,
                          size: 18, color: theme.error),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...lot.batches.expand((b) => [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 4),
                  child: Row(
                    children: [
                      Text('BATCH ${b.batchNo}',
                          style: theme.labelSmall.override(
                              color: theme.secondaryText,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7)),
                      const SizedBox(width: 8),
                      _allocChip(theme, b.allocation, fontSize: 10),
                      const SizedBox(width: 8),
                      Text('${b.barcodes.length} tyres',
                          style: theme.labelSmall.override(
                              color: theme.secondaryText,
                              letterSpacing: 0.2)),
                    ],
                  ),
                ),
                ...b.barcodes.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4, left: 6),
                      child: Row(
                        children: [
                          Icon(Icons.circle_outlined,
                              size: 12, color: theme.secondaryText),
                          const SizedBox(width: 8),
                          Text('T${e.key + 1}',
                              style: theme.labelSmall.override(
                                  color: theme.secondaryText,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              e.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodySmall.override(
                                  color: theme.primaryText,
                                  fontFamily: 'monospace',
                                  letterSpacing: 0.3),
                            ),
                          ),
                        ],
                      ),
                    )),
              ]),
          if (!lot.isAssigned) ...[
            const SizedBox(height: 6),
            Text('Not assigned yet',
                style: theme.labelSmall.override(
                    color: theme.secondaryText,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.0)),
          ],
        ],
      ),
    );
  }
}

/// A batch being composed in the register card, before the lot is saved.
class _DraftBatch {
  _DraftBatch(this.allocation);
  final String allocation; // 'Race' | 'Practice'
  final List<String> codes = [];
}

```

## lib/pages/tyre_lots/assign_lots_bar.dart
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/backend/supabase/supabase.dart';
import '/state/tyre_lots_store.dart';
import '/theme/app_theme.dart';
import '/utils/utils.dart' show ColorOpacityExt;

/// Compact tyre-lot assignment bar for a single driver — shown above the
/// applicant details in the Entry List. Lists the lots assigned to the
/// driver's competitor number (each removable) and offers an "Assign lot"
/// picker over the event's unassigned lots.
class AssignLotsBar extends ConsumerStatefulWidget {
  const AssignLotsBar({
    super.key,
    required this.eventId,
    required this.compNo,
    this.driverName,
    this.driverId,
    this.category,
  });

  final String eventId;
  final String compNo;

  /// Driver display name; when null and [driverId] is set, it is resolved
  /// from `app_users`.
  final String? driverName;
  final String? driverId;

  /// The driver's category — matching lots are listed first in the picker,
  /// and lots of other categories are flagged.
  final String? category;

  @override
  ConsumerState<AssignLotsBar> createState() => _AssignLotsBarState();
}

class _AssignLotsBarState extends ConsumerState<AssignLotsBar> {
  String? _resolvedName;

  @override
  void initState() {
    super.initState();
    final store = ref.read(tyreLotsStoreProvider);
    if (widget.eventId.isNotEmpty && !store.isLoadedFor(widget.eventId)) {
      store.loadFor(widget.eventId);
    }
    _resolvedName = widget.driverName;
    final did = widget.driverId;
    if (_resolvedName == null && did != null && did.isNotEmpty) {
      AppUsersTable()
          .querySingleRow(queryFn: (q) => q.eqOrNull('id', did))
          .then((rows) {
        if (mounted && rows.isNotEmpty) {
          setState(() => _resolvedName = rows.first.name);
        }
      }).catchError((_) {});
    }
  }

  Future<void> _showResult(String? err, String okMsg) async {
    if (!mounted) return;
    final theme = AppTheme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? okMsg,
          style: TextStyle(color: err == null ? theme.primaryText : Colors.white)),
      backgroundColor: err == null ? theme.secondaryBackground : theme.error,
    ));
  }

  Future<void> _openAssignPicker(TyreLotsStore store) async {
    final theme = AppTheme.of(context);
    String search = '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final q = search.trim().toLowerCase();
          final myCat = (widget.category ?? '').trim().toLowerCase();
          bool sameCat(TyreLot l) =>
              (l.category ?? '').trim().toLowerCase() == myCat;
          // Lots are per category: a driver may only receive lots from their
          // own category (all lots only when the entry has no category).
          final available = store.unassignedLots
              .where((l) => myCat.isEmpty || sameCat(l))
              .where((l) =>
                  q.isEmpty || l.lotNumber.toLowerCase().contains(q))
              .toList()
            ..sort((a, b) => a.lotNumber
                .toLowerCase()
                .compareTo(b.lotNumber.toLowerCase()));
          return Dialog(
            backgroundColor: theme.secondaryBackground,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.tire_repair_rounded,
                            color: theme.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ASSIGN LOT — #${widget.compNo}',
                            style: theme.titleMedium.override(
                                fontWeight: FontWeight.bold,
                                color: theme.primaryText,
                                letterSpacing: 0.6),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded,
                              color: theme.secondaryText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      autofocus: true,
                      onChanged: (v) => setDialogState(() => search = v),
                      style: theme.bodyMedium.override(
                          color: theme.primaryText, letterSpacing: 0.0),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search lot number…',
                        hintStyle: theme.bodySmall.override(
                            color: theme.secondaryText, letterSpacing: 0.0),
                        prefixIcon: Icon(Icons.search_rounded,
                            size: 18, color: theme.secondaryText),
                        filled: true,
                        fillColor: theme.primaryBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.alternate),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.alternate),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Flexible(
                      child: available.isEmpty
                          ? Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                store.lots.isEmpty
                                    ? 'No tyre lots registered for this event yet.'
                                    : 'No unassigned '
                                        '${myCat.isEmpty ? '' : '${widget.category} '}'
                                        'lots${q.isEmpty ? '' : ' matching "$search"'}.',
                                textAlign: TextAlign.center,
                                style: theme.bodyMedium.override(
                                    color: theme.secondaryText,
                                    letterSpacing: 0.0),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: available.length,
                              itemBuilder: (ctx2, i) {
                                final lot = available[i];
                                return ListTile(
                                  dense: true,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  leading: Icon(Icons.inventory_2_outlined,
                                      color: theme.primary, size: 20),
                                  title: Text(lot.lotNumber,
                                      style: theme.titleSmall.override(
                                          fontWeight: FontWeight.w700,
                                          color: theme.primaryText,
                                          letterSpacing: 0.4)),
                                  subtitle: Text(
                                      [
                                        if (lot.category
                                                ?.trim().isNotEmpty ??
                                            false)
                                          lot.category!,
                                        for (final b in lot.batches)
                                          'B${b.batchNo}${b.allocation.isEmpty ? '' : ' ${b.allocation}'} ×${b.barcodes.length}',
                                      ].join(' · '),
                                      style: theme.labelSmall.override(
                                          color: theme.secondaryText,
                                          letterSpacing: 0.0)),
                                  trailing: Icon(Icons.add_circle_rounded,
                                      color: theme.primary),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    final err = await store.assignLot(lot,
                                        compNo: widget.compNo,
                                        driverName: _resolvedName);
                                    await _showResult(err,
                                        'Lot ${lot.lotNumber} assigned to #${widget.compNo}.');
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmUnassign(TyreLotsStore store, TyreLot lot) async {
    final theme = AppTheme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove lot from driver?'),
        content: Text(
            'Lot "${lot.lotNumber}" will no longer be assigned to '
            '#${widget.compNo}. The lot itself is kept.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Remove', style: TextStyle(color: theme.error))),
        ],
      ),
    );
    if (ok != true) return;
    final err = await store.unassignLot(lot);
    await _showResult(err, 'Lot ${lot.lotNumber} unassigned.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.of(context);
    final store = ref.watch(tyreLotsStoreProvider);
    final assigned = store.lotsForComp(widget.compNo);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tire_repair_rounded, color: theme.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'TYRE LOTS — #${widget.compNo}',
                  style: theme.labelMedium.override(
                      fontWeight: FontWeight.w800,
                      color: theme.primaryText,
                      letterSpacing: 0.8),
                ),
              ),
              TextButton.icon(
                onPressed:
                    store.loading ? null : () => _openAssignPicker(store),
                icon: Icon(Icons.add_rounded, size: 18, color: theme.primary),
                label: Text('Assign lot',
                    style: TextStyle(
                        color: theme.primary, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          if (store.loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('Loading lots…',
                  style: theme.labelSmall.override(
                      color: theme.secondaryText, letterSpacing: 0.0)),
            )
          else if (assigned.isEmpty)
            Text('No tyre lots assigned yet.',
                style: theme.bodySmall.override(
                    color: theme.secondaryText,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.0))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: assigned
                  .map((lot) => Container(
                        padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                        decoration: BoxDecoration(
                          color: theme.onPrimary,
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: theme.primary, width: 1.2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(lot.lotNumber,
                                style: TextStyle(
                                    color: theme.primary,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8)),
                            const SizedBox(width: 6),
                            Text('· ${lot.barcodes.length} tyres',
                                style: TextStyle(
                                    color:
                                        Colors.white.applyAlpha(0.55),
                                    fontSize: 11)),
                            const SizedBox(width: 4),
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _confirmUnassign(store, lot),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: Icon(Icons.close_rounded,
                                    size: 14, color: theme.error),
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }
}

```

## lib/pages/tyre_lots/camera_probe_page.dart
```dart
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'camera_probe_stub.dart'
    if (dart.library.js_interop) 'camera_probe_web.dart';

/// Unauthenticated diagnostic page (`/cameraProbe`) for the tyre-lot camera
/// scanner. Shows the scanner controller's live state and the verdict of a
/// raw getUserMedia request, so camera issues can be diagnosed on any device
/// without logging in. Holds no app data.
class CameraProbeWidget extends StatefulWidget {
  const CameraProbeWidget({super.key});

  static String routeName = 'CameraProbe';
  static String routePath = '/cameraProbe';

  @override
  State<CameraProbeWidget> createState() => _CameraProbeWidgetState();
}

class _CameraProbeWidgetState extends State<CameraProbeWidget> {
  final MobileScannerController _controller = MobileScannerController();
  final List<String> _log = [];
  String _probe = 'raw camera check: running…';
  String _lastDetect = '—';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onState);
    _add('page opened, scanner starting');
    probeCamera().then((r) {
      if (mounted) setState(() => _probe = 'raw camera check: $r');
    });
  }

  void _onState() {
    final v = _controller.value;
    _add('init=${v.isInitialized} running=${v.isRunning} '
        'size=${v.size.width.toInt()}x${v.size.height.toInt()} '
        'err=${v.error ?? '-'}');
  }

  void _add(String s) {
    final ts = TimeOfDay.now();
    if (mounted) {
      setState(() => _log.add(
          '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')} $s'));
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onState);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131A2A),
        foregroundColor: Colors.white,
        title: const Text('Camera probe'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 320,
                child: MobileScanner(
                  controller: _controller,
                  onDetect: (c) {
                    final v = c.barcodes
                        .map((b) => b.rawValue)
                        .whereType<String>()
                        .join(', ');
                    if (v.isNotEmpty && v != _lastDetect) {
                      setState(() => _lastDetect = v);
                      _add('DETECTED: $v');
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(_probe,
                style: const TextStyle(
                    color: Color(0xFFFBBF24), fontFamily: 'monospace')),
            const SizedBox(height: 6),
            Text('last barcode: $_lastDetect',
                style: const TextStyle(
                    color: Color(0xFF34D399), fontFamily: 'monospace')),
            const SizedBox(height: 12),
            const Text('Scanner state log:',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ..._log.map((l) => Text(l,
                style: const TextStyle(
                    color: Colors.white70,
                    fontFamily: 'monospace',
                    fontSize: 12))),
          ],
        ),
      ),
    );
  }
}

```

## lib/pages/tyre_lots/camera_probe_web.dart
```dart
import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Ask the browser for a bare video stream, independent of mobile_scanner.
/// Returns the browser's verdict as a display string — this pinpoints WHY a
/// camera won't start (hidden permission prompt, OS-level block, camera in
/// use, no camera) when the scanner itself just hangs.
Future<String> probeCamera() async {
  try {
    final constraints = web.MediaStreamConstraints(video: true.toJS);
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(constraints)
        .toDart
        .timeout(const Duration(seconds: 7));
    final tracks = stream.getVideoTracks().toDart;
    final label = tracks.isEmpty ? 'no video track' : tracks.first.label;
    for (final t in tracks) {
      t.stop();
    }
    return 'OK ($label)';
  } on TimeoutException {
    return 'TIMEOUT — the browser never answered the camera request. '
        'Usually a hidden permission prompt or an OS-level camera block '
        'for this browser.';
  } catch (e) {
    return 'ERROR — $e';
  }
}

```

## lib/pages/tyre_lots/camera_probe_stub.dart
```dart
/// Native platforms: camera access goes through the mobile_scanner plugin's
/// own permission flow, so there is nothing to probe.
Future<String> probeCamera() async => 'OK (native)';

```

## docs/db/engine_seals.sql
```sql
-- Engine seal numbers captured against an entry (Entry List → driver).
-- Max 2 per competitor is enforced app-side; a seal number may be used only
-- once per event. Typed or barcode-scanned. Idempotent — safe to re-run.
-- Mirror: lib/backend/supabase/database/tables/engine_seals.dart

create table if not exists public.engine_seals (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  event_id    uuid not null,
  comp_no     text not null,
  driver_name text,
  seal_no     text not null,
  position    int  not null default 1,   -- 1 or 2
  unique (event_id, seal_no)
);
create index if not exists engine_seals_event_idx on public.engine_seals (event_id);
create index if not exists engine_seals_comp_idx  on public.engine_seals (event_id, comp_no);

-- RLS: app uses the anon key (auth is Firebase-side) — permissive, like the
-- other app-writable tables.
alter table public.engine_seals enable row level security;
drop policy if exists "engine_seals rw" on public.engine_seals;
create policy "engine_seals rw" on public.engine_seals
  for all using (true) with check (true);

```

## lib/backend/supabase/database/tables/engine_seals.dart
```dart
import '../database.dart';

/// An engine seal number captured against an entry (Entry List → driver).
/// Up to [EngineSealsStore.maxPerEntry] per competitor; unique per event.
/// See docs/db/engine_seals.sql.
class EngineSealsTable extends SupabaseTable<EngineSealsRow> {
  @override
  String get tableName => 'engine_seals';

  @override
  EngineSealsRow createRow(Map<String, dynamic> data) => EngineSealsRow(data);
}

class EngineSealsRow extends SupabaseDataRow {
  EngineSealsRow(super.data);

  @override
  SupabaseTable get table => EngineSealsTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);

  String? get eventId => getField<String>('event_id');
  set eventId(String? value) => setField<String>('event_id', value);

  String? get compNo => getField<String>('comp_no');
  set compNo(String? value) => setField<String>('comp_no', value);

  String? get driverName => getField<String>('driver_name');
  set driverName(String? value) => setField<String>('driver_name', value);

  String? get sealNo => getField<String>('seal_no');
  set sealNo(String? value) => setField<String>('seal_no', value);

  int? get position => getField<int>('position');
  set position(int? value) => setField<int>('position', value);
}

```

## lib/state/engine_seals_store.dart
```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/backend/supabase/supabase.dart';

/// An engine seal captured against a competitor.
class EngineSeal {
  EngineSeal({
    this.id,
    required this.compNo,
    required this.sealNo,
    this.driverName,
    this.position,
  });

  String? id;
  String compNo;
  String sealNo;
  String? driverName;
  int? position;
}

/// Event-scoped engine seals: up to [maxPerEntry] per competitor, each seal
/// number usable only once in the event (checked here for a friendly error,
/// enforced by a DB unique constraint as the backstop).
class EngineSealsStore extends ChangeNotifier {
  static const int maxPerEntry = 2;

  String? _loadedEventId;
  bool loading = false;
  String? loadError;

  final List<EngineSeal> seals = [];

  bool isLoadedFor(String eventId) => _loadedEventId == eventId;

  String get _eventId => _loadedEventId ?? '';

  Future<void> loadFor(String eventId) async {
    _loadedEventId = eventId;
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final rows = await EngineSealsTable().queryRows(
        queryFn: (q) => q.eqOrNull('event_id', eventId).order('created_at'),
      );
      seals
        ..clear()
        ..addAll(rows.map((r) => EngineSeal(
              id: r.id,
              compNo: (r.compNo ?? '').trim(),
              sealNo: (r.sealNo ?? '').trim(),
              driverName: r.driverName,
              position: r.position,
            )));
    } catch (e) {
      seals.clear();
      loadError = '$e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Seals already captured for a competitor.
  List<EngineSeal> forComp(String compNo) {
    final n = compNo.trim();
    return seals.where((s) => s.compNo == n).toList();
  }

  /// The competitor (if any) this seal number is already registered against.
  EngineSeal? sealWithNo(String sealNo) {
    final n = sealNo.trim().toLowerCase();
    if (n.isEmpty) return null;
    for (final s in seals) {
      if (s.sealNo.toLowerCase() == n) return s;
    }
    return null;
  }

  /// Add a seal to a competitor. Returns an error message, or null on success.
  Future<String?> addSeal(String compNo, String sealNo,
      {String? driverName}) async {
    final comp = compNo.trim();
    final no = sealNo.trim();
    if (_eventId.isEmpty) return 'No event selected.';
    if (comp.isEmpty) return 'This entry has no competitor number.';
    if (no.isEmpty) return 'Enter or scan a seal number.';
    final mine = forComp(comp);
    if (mine.length >= maxPerEntry) {
      return 'This entry already has $maxPerEntry engine seals.';
    }
    final clash = sealWithNo(no);
    if (clash != null) {
      return clash.compNo == comp
          ? 'Seal $no is already on this entry.'
          : 'Seal $no is already registered to #${clash.compNo}.';
    }
    EngineSealsRow row;
    try {
      row = await EngineSealsTable().insert({
        'event_id': _eventId,
        'comp_no': comp,
        'driver_name': driverName?.trim(),
        'seal_no': no,
        'position': mine.length + 1,
      });
    } catch (e) {
      final msg = '$e';
      if (msg.contains('duplicate key') ||
          msg.contains('engine_seals_event_id_seal_no_key')) {
        return 'Seal $no is already registered for this event.';
      }
      return 'Could not save the seal: $e';
    }
    seals.add(EngineSeal(
      id: row.id,
      compNo: comp,
      sealNo: no,
      driverName: driverName?.trim(),
      position: row.position,
    ));
    notifyListeners();
    return null;
  }

  Future<String?> removeSeal(EngineSeal seal) async {
    final id = seal.id;
    if (id == null) return 'Seal has no id.';
    try {
      await EngineSealsTable()
          .delete(matchingRows: (q) => q.eqOrNull('id', id));
    } catch (e) {
      return 'Could not remove the seal: $e';
    }
    seals.remove(seal);
    notifyListeners();
    return null;
  }
}

final engineSealsStoreProvider =
    ChangeNotifierProvider<EngineSealsStore>((ref) => EngineSealsStore());

```

## lib/pages/tyre_lots/engine_seals_bar.dart
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '/backend/supabase/supabase.dart';
import '/state/engine_seals_store.dart';
import '/theme/app_theme.dart';
import '/utils/utils.dart' show ColorOpacityExt;

/// Engine seal capture for a single entry — shown with the tyre-lot bar in the
/// Entry List. Up to [EngineSealsStore.maxPerEntry] seals per competitor,
/// typed or barcode-scanned (scanner gun in the field, or the camera button).
class EngineSealsBar extends ConsumerStatefulWidget {
  const EngineSealsBar({
    super.key,
    required this.eventId,
    required this.compNo,
    this.driverName,
    this.driverId,
  });

  final String eventId;
  final String compNo;
  final String? driverName;
  final String? driverId;

  @override
  ConsumerState<EngineSealsBar> createState() => _EngineSealsBarState();
}

class _EngineSealsBarState extends ConsumerState<EngineSealsBar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _resolvedName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = ref.read(engineSealsStoreProvider);
    if (widget.eventId.isNotEmpty && !store.isLoadedFor(widget.eventId)) {
      store.loadFor(widget.eventId);
    }
    _resolvedName = widget.driverName;
    final did = widget.driverId;
    if (_resolvedName == null && did != null && did.isNotEmpty) {
      AppUsersTable()
          .querySingleRow(queryFn: (q) => q.eqOrNull('id', did))
          .then((rows) {
        if (mounted && rows.isNotEmpty) {
          setState(() => _resolvedName = rows.first.name);
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _report(String? err, String okMsg) {
    if (!mounted) return;
    final theme = AppTheme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? okMsg,
          style:
              TextStyle(color: err == null ? theme.primaryText : Colors.white)),
      backgroundColor: err == null ? theme.secondaryBackground : theme.error,
    ));
  }

  Future<void> _add(EngineSealsStore store, String raw) async {
    final no = raw.trim();
    if (no.isEmpty || _saving) return;
    setState(() => _saving = true);
    final err =
        await store.addSeal(widget.compNo, no, driverName: _resolvedName);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (err == null) _ctrl.clear();
    });
    _report(err, 'Engine seal $no added.');
    _focus.requestFocus();
  }

  /// Single-shot camera scan — the first barcode read fills the field and
  /// registers the seal.
  Future<void> _scan(EngineSealsStore store) async {
    final theme = AppTheme.of(context);
    final controller = MobileScannerController();
    var handled = false;
    String? scanned;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: theme.secondaryBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded,
                        color: theme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('SCAN ENGINE SEAL',
                          style: theme.titleMedium.override(
                              fontWeight: FontWeight.bold,
                              color: theme.primaryText,
                              letterSpacing: 0.6)),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: Icon(Icons.close_rounded,
                          color: theme.secondaryText),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 320,
                    child: MobileScanner(
                      controller: controller,
                      onDetect: (capture) {
                        if (handled) return;
                        final raw = capture.barcodes
                            .map((b) => (b.rawValue ?? '').trim())
                            .firstWhere((v) => v.isNotEmpty, orElse: () => '');
                        if (raw.isEmpty) return;
                        handled = true;
                        scanned = raw;
                        Navigator.of(ctx).pop();
                      },
                      placeholderBuilder: (context) => Container(
                        color: theme.onPrimary,
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white70),
                              ),
                              SizedBox(height: 14),
                              Text('Starting camera…',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      errorBuilder: (context, error) => Container(
                        color: theme.onPrimary,
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'Camera unavailable: '
                            '${error.errorDetails?.message ?? error.errorCode.name}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white70, height: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text('Point the camera at the engine seal barcode.',
                    textAlign: TextAlign.center,
                    style: theme.bodySmall.override(
                        color: theme.secondaryText, letterSpacing: 0.0)),
              ],
            ),
          ),
        ),
      ),
    );
    await controller.dispose();
    final code = scanned;
    if (code != null && mounted) await _add(store, code);
  }

  Future<void> _confirmRemove(EngineSealsStore store, EngineSeal seal) async {
    final theme = AppTheme.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove engine seal?'),
        content: Text('Seal "${seal.sealNo}" will be removed from '
            '#${widget.compNo}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Remove', style: TextStyle(color: theme.error))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final err = await store.removeSeal(seal);
    _report(err, 'Seal removed.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.of(context);
    final store = ref.watch(engineSealsStoreProvider);
    final mine = store.forComp(widget.compNo);
    final full = mine.length >= EngineSealsStore.maxPerEntry;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded,
                  color: theme.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('ENGINE SEALS — #${widget.compNo}',
                    style: theme.labelMedium.override(
                        fontWeight: FontWeight.w800,
                        color: theme.primaryText,
                        letterSpacing: 0.8)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (full ? theme.success : theme.primary)
                      .applyAlpha(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${mine.length} / ${EngineSealsStore.maxPerEntry}',
                    style: TextStyle(
                        color: full ? theme.success : theme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (store.loading)
            Text('Loading seals…',
                style: theme.labelSmall.override(
                    color: theme.secondaryText, letterSpacing: 0.0))
          else ...[
            if (mine.isEmpty)
              Text('No engine seals recorded yet.',
                  style: theme.bodySmall.override(
                      color: theme.secondaryText,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 0.0))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: mine
                    .map((s) => Container(
                          padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                          decoration: BoxDecoration(
                            color: theme.onPrimary,
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: theme.primary, width: 1.2),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(s.sealNo,
                                  style: TextStyle(
                                      color: theme.primary,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                      letterSpacing: 0.6)),
                              const SizedBox(width: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _confirmRemove(store, s),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: Icon(Icons.close_rounded,
                                      size: 14, color: theme.error),
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            if (!full) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      onSubmitted: (v) => _add(store, v),
                      style: theme.bodySmall.override(
                          color: theme.primaryText,
                          fontFamily: 'monospace',
                          letterSpacing: 0.4),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Type or scan seal '
                            '${mine.length + 1} of '
                            '${EngineSealsStore.maxPerEntry}',
                        hintStyle: theme.bodySmall.override(
                            color: theme.secondaryText, letterSpacing: 0.0),
                        prefixIcon: Icon(Icons.qr_code_2_rounded,
                            size: 18, color: theme.secondaryText),
                        filled: true,
                        fillColor: theme.primaryBackground,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.alternate),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.alternate),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: theme.primary, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Scan with camera',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _saving ? null : () => _scan(store),
                      child: Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: theme.primary.applyAlpha(0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: theme.primary),
                        ),
                        child: Icon(Icons.photo_camera_rounded,
                            size: 18, color: theme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: FilledButton(
                      onPressed:
                          _saving ? null : () => _add(store, _ctrl.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Add',
                              style:
                                  TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

```
