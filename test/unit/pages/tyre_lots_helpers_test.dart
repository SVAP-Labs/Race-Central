// TA1 tyre lots (2026-12-06): pure rules of the scrutineer Tyres page and the
// driver's "Allocated Tyres" sheet. No Supabase / Firebase calls.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/scruitneer_pages/tyre_lots_page/tyre_lots_data.dart';
import 'package:race_central/pages/scruitneer_pages/tyre_lots_page/tyre_lots_helpers.dart';
import 'package:race_central/pages/user_pages/user_home_page/driver_tyres_sheet.dart';

TyreLot lot(
  String no, {
  String? id,
  String? category = 'MicroMAX',
  String? comp,
  String? driver,
  List<TyreBatch> batches = const [],
}) =>
    TyreLot(
      id: id ?? 'id-$no-$category',
      lotNumber: no,
      category: category,
      batches: batches,
      assignedCompNo: comp,
      assignedDriver: driver,
    );

TyreBatch batch(int n, String alloc, List<String> codes) =>
    TyreBatch(batchNo: n, allocation: alloc, barcodes: codes);

TyreEntry entry(int? no, String? cat, String name) => TyreEntry(
      registrationId: 'r$no$cat',
      entryNumber: no,
      category: cat,
      driverName: name,
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('scope', () {
    test('only Karting and Karting_IAME events use tyre lots', () {
      expect(kTyreLotEventTypes, {'Karting', 'Karting_IAME'});
      expect(isTyreLotEvent('Karting'), isTrue);
      expect(isTyreLotEvent('Karting_IAME'), isTrue);
      expect(isTyreLotEvent('Racing'), isFalse);
      expect(isTyreLotEvent('Rally'), isFalse);
      expect(isTyreLotEvent(null), isFalse);
    });

    test('Tyres button hidden only on the native iOS app', () {
      for (final p in TargetPlatform.values) {
        expect(
          showScrutineerTyresButton(
              eventType: 'Karting', isWeb: false, platform: p),
          p != TargetPlatform.iOS,
          reason: '$p',
        );
        expect(
          showScrutineerTyresButton(
              eventType: 'Karting', isWeb: true, platform: p),
          isTrue,
          reason: 'web on $p',
        );
        expect(
          showScrutineerTyresButton(
              eventType: 'Racing', isWeb: true, platform: p),
          isFalse,
        );
      }
    });
  });

  group('formats', () {
    test('comp no is the entry number as text, no padding', () {
      expect(compNoForEntry(7), '7');
      expect(compNoForEntry(12), '12');
      expect(compNoForEntry(123), '123');
      expect(compNoForEntry(null), '');
    });

    test('category compare is trim + case-insensitive', () {
      expect(sameTyreCategory(' MicroMAX ', 'micromax'), isTrue);
      expect(sameTyreCategory('MiniMAX', 'MicroMAX'), isFalse);
      expect(sameTyreCategory(null, ''), isTrue);
    });

    test('allocation label: legacy NULL shows a dash', () {
      expect(allocationLabel('Race'), 'Race');
      expect(allocationLabel(null), '-');
      expect(allocationLabel(' '), '-');
    });

    test('lot numbers sort naturally', () {
      final l = ['10', 'b', '2', 'A', '1']..sort(compareLotNumbers);
      expect(l, ['1', '2', '10', 'A', 'b']);
    });
  });

  group('comp no normalisation (typed input)', () {
    test('trim and strip leading zeros', () {
      expect(normalizeCompNo(' 07 '), '7');
      expect(normalizeCompNo('007'), '7');
      expect(normalizeCompNo('0'), '0');
      expect(normalizeCompNo('000'), '0');
      expect(normalizeCompNo('123'), '123');
      expect(normalizeCompNo('A7'), 'A7');
      expect(normalizeCompNo(null), '');
      expect(sameCompNo('07', '7'), isTrue);
      expect(sameCompNo('', ''), isFalse);
    });

    test('"07" matches comp 7 in check, entries and lots', () {
      final lots = [
        lot('1', comp: '7', batches: [
          batch(1, 'Race', ['A'])
        ]),
      ];
      expect(
          classifyTyreForCompetitor(lots: lots, barcode: 'A', compNo: '07')
              .status,
          TyreCheckStatus.ok);
      expect(entriesWithCompNo([entry(7, 'MicroMAX', 'x')], '07').length, 1);
      expect(lotsForEntry(lots, compNo: '007', category: 'MicroMAX').length, 1);
    });
  });

  group('check needs a category when the comp no is in 2+ categories', () {
    final entries = [
      entry(7, 'MicroMAX', 'a'),
      entry(7, 'MiniMAX', 'b'),
      entry(8, 'MicroMAX', 'c'),
    ];

    test('blocked until a matching category is picked', () {
      expect(checkNeedsCategory(entries, compNo: '7', category: null), isTrue);
      expect(checkNeedsCategory(entries, compNo: '07', category: ' '), isTrue);
      expect(checkNeedsCategory(entries, compNo: '7', category: 'SeniorMAX'),
          isTrue);
      expect(checkNeedsCategory(entries, compNo: '7', category: 'minimax'),
          isFalse);
      expect(checkNeedsCategory(entries, compNo: '8', category: null), isFalse);
      expect(checkNeedsCategory(entries, compNo: '99', category: null), isFalse);
      expect(tyreChooseCompCategoryMessage('07'),
          'Choose the category for comp 7.');
    });

    test('blank comp no / driver count as unassigned', () {
      expect(lot('1', comp: '', driver: ' ').isAssigned, isFalse);
      expect(assignableLots([lot('1', comp: '')], category: 'MicroMAX').length,
          1);
      expect(tyreLotMaybeIncompleteMessage(' 12 '), contains('Lot "12"'));
    });
  });

  group('buildTyreLots', () {
    test('groups tyres by lot and batch, position order, legacy rows ok', () {
      final lots = buildTyreLots(
        [
          TyreLotsRow({
            'id': 'L1',
            'event_id': 'e',
            'lot_number': ' 5 ',
            'category': 'MicroMAX',
            'assigned_comp_no': '7',
          }),
          TyreLotsRow({'id': 'L2', 'event_id': 'e', 'lot_number': '6'}),
          TyreLotsRow({'id': 'L3', 'event_id': 'e', 'lot_number': '7'}),
        ],
        [
          TyreLotTyresRow({
            'lot_id': 'L1',
            'barcode': 'B2',
            'position': 2,
            'batch_no': 1,
            'allocation': 'Race'
          }),
          TyreLotTyresRow({
            'lot_id': 'L1',
            'barcode': 'B1',
            'position': 1,
            'batch_no': 1,
            'allocation': 'Race'
          }),
          TyreLotTyresRow({
            'lot_id': 'L1',
            'barcode': 'P1',
            'position': 1,
            'batch_no': 2,
            'allocation': 'Practice'
          }),
          // Legacy: no batch_no / allocation.
          TyreLotTyresRow({'lot_id': 'L2', 'barcode': ' X1 '}),
          // Bad rows are skipped.
          TyreLotTyresRow({'lot_id': 'L2', 'barcode': ''}),
          TyreLotTyresRow({'barcode': 'orphan'}),
        ],
      );
      expect(lots.length, 3);
      final l1 = lots[0];
      expect(l1.lotNumber, '5');
      expect(l1.batches.map((b) => b.batchNo), [1, 2]);
      expect(l1.batches[0].barcodes, ['B1', 'B2']);
      expect(l1.batches[0].allocation, 'Race');
      expect(l1.batches[1].allocation, 'Practice');
      expect(l1.isAssigned, isTrue);
      expect(lots[1].batches.single.batchNo, 1);
      expect(lots[1].batches.single.allocation, '');
      expect(lots[1].barcodes, ['X1']);
      expect(lots[1].categoryLabel, '-');
      // Lot without tyres: no crash, empty batches.
      expect(lots[2].batches, isEmpty);
      expect(lots[2].tyreCount, 0);
    });
  });

  group('register', () {
    final existing = [
      lot('12', category: 'MicroMAX', batches: [
        batch(1, 'Race', ['T1', 'T2'])
      ]),
    ];

    test('scan rules: batch first, full batch, duplicates', () {
      expect(scanAddError(batches: [], code: 'A', lots: existing),
          kTyreAddBatchFirstMessage);
      final full = [DraftTyreBatch('Race', ['a', 'b', 'c', 'd'])];
      expect(scanAddError(batches: full, code: 'e', lots: existing),
          'Batch 1 is full (4 tyres) — add the next batch.');
      final allFull = [
        DraftTyreBatch('Race', ['a', 'b', 'c', 'd']),
        DraftTyreBatch('Race', ['e', 'f', 'g', 'h']),
        DraftTyreBatch('Practice', ['i', 'j', 'k', 'l']),
      ];
      expect(scanAddError(batches: allFull, code: 'z', lots: existing),
          'All 3 batches are full.');
      expect(draftLotFull(allFull), isTrue);
      final open = [
        DraftTyreBatch('Race', ['a'])
      ];
      expect(scanAddError(batches: open, code: ' a ', lots: existing),
          'Tyre a is already scanned into this lot.');
      expect(scanAddError(batches: open, code: 'T2', lots: existing),
          'Tyre T2 already belongs to lot "12".');
      expect(scanAddError(batches: open, code: 'NEW', lots: existing), isNull);
    });

    test('draft state helpers', () {
      expect(draftCanScan([]), isFalse);
      expect(draftCanAddBatch([]), isTrue);
      expect(draftCanAddBatch([DraftTyreBatch('Race')]), isFalse,
          reason: 'empty last batch');
      expect(draftCanAddBatch([DraftTyreBatch('Race', ['a'])]), isTrue);
      expect(draftLotReady([DraftTyreBatch('Race', ['a'])]), isTrue);
      expect(
          draftLotReady(
              [DraftTyreBatch('Race', ['a']), DraftTyreBatch('Practice')]),
          isFalse);
    });

    test('save validation (organiser createLot order)', () {
      String? err({
        String event = 'e',
        String no = '13',
        String? cat = 'MicroMAX',
        List<DraftTyreBatch>? batches,
      }) =>
          registerLotError(
            eventId: event,
            lotNumber: no,
            category: cat,
            batches: batches ??
                [
                  DraftTyreBatch('Race', ['N1'])
                ],
            lots: existing,
          );

      expect(err(event: ''), kTyreNoEventMessage);
      expect(err(cat: ' '), kTyreChooseCategoryMessage);
      expect(err(cat: null), kTyreChooseCategoryMessage);
      expect(err(no: ' '), kTyreEnterLotNumberMessage);
      expect(err(batches: []), kTyreAddBatchMessage);
      expect(err(batches: [DraftTyreBatch('Race')]),
          'Batch 1 has no tyres scanned.');
      expect(err(batches: [DraftTyreBatch('Other', ['x'])]),
          'Choose Race or Practice for batch 1.');
      expect(
          err(batches: [
            DraftTyreBatch('Race', ['x']),
            DraftTyreBatch('Practice', ['x'])
          ]),
          kTyreSameBarcodeTwiceMessage);
      // Lot number unique per category, case/space-insensitive.
      expect(err(no: ' 12 ', cat: 'micromax'),
          'Lot "12" already exists in micromax.');
      expect(err(no: '12', cat: 'MiniMAX'), isNull);
      // Barcode unique per event.
      expect(
          err(batches: [
            DraftTyreBatch('Race', ['T1'])
          ]),
          'Tyre T1 already belongs to lot "12".');
      expect(err(), isNull);
    });

    test('insert rows: trimmed lot, position per batch, batch_no, allocation',
        () {
      expect(
        tyreLotInsertData(eventId: 'e', lotNumber: ' 9 ', category: ' Mini '),
        {'event_id': 'e', 'lot_number': '9', 'category': 'Mini'},
      );
      final rows = tyreRowsInsertData(
        lotId: 'L',
        eventId: 'e',
        batches: [
          DraftTyreBatch('Race', ['a', ' b ']),
          DraftTyreBatch('Practice', ['c']),
        ],
      );
      expect(rows, [
        {
          'lot_id': 'L',
          'event_id': 'e',
          'barcode': 'a',
          'position': 1,
          'batch_no': 1,
          'allocation': 'Race'
        },
        {
          'lot_id': 'L',
          'event_id': 'e',
          'barcode': 'b',
          'position': 2,
          'batch_no': 1,
          'allocation': 'Race'
        },
        {
          'lot_id': 'L',
          'event_id': 'e',
          'barcode': 'c',
          'position': 1,
          'batch_no': 2,
          'allocation': 'Practice'
        },
      ]);
    });

    test('save errors map to friendly text', () {
      expect(
          tyreSaveErrorMessage(
              'duplicate key ... "tyre_lot_tyres_event_id_barcode_key"',
              '1',
              'C'),
          kTyreBarcodeTakenMessage);
      expect(
          tyreSaveErrorMessage(
              'duplicate key "tyre_lots_event_cat_lot_key"', ' 1 ', 'C'),
          'Lot "1" already exists in C.');
      expect(tyreSaveErrorMessage('timeout', '1', 'C'), kTyreSaveFailedMessage);
    });
  });

  group('assign', () {
    test('assign data: comp no text, driver name or null, UTC time', () {
      final now = DateTime.utc(2026, 12, 6, 10, 30);
      expect(assignLotData(compNo: ' 7 ', driverName: ' A B ', now: now), {
        'assigned_comp_no': '7',
        'assigned_driver': 'A B',
        'assigned_at': '2026-12-06T10:30:00.000Z',
      });
      expect(
          assignLotData(compNo: '7', driverName: '', now: now)[
              'assigned_driver'],
          isNull);
      expect(kUnassignLotData, {
        'assigned_comp_no': null,
        'assigned_driver': null,
        'assigned_at': null,
      });
    });

    test('several lots per comp no; same category only', () {
      final lots = [
        lot('3', comp: '7'),
        lot('1', comp: '7'),
        lot('1', category: 'MiniMAX', comp: '7'),
        lot('2', comp: '8'),
      ];
      expect(
          lotsForEntry(lots, compNo: '7', category: 'micromax')
              .map((l) => l.lotNumber),
          ['1', '3']);
      expect(lotsForEntry(lots, compNo: '', category: 'MicroMAX'), isEmpty);
    });

    test('picker: unassigned lots of the entry category, searchable', () {
      final lots = [
        lot('10'),
        lot('2'),
        lot('21'),
        lot('3', comp: '7'),
        lot('4', driver: 'Someone'), // assigned by driver text only
        lot('5', category: 'MiniMAX'),
      ];
      expect(
          assignableLots(lots, category: ' MICROMAX').map((l) => l.lotNumber),
          ['2', '10', '21']);
      expect(
          assignableLots(lots, category: 'MicroMAX', search: '2')
              .map((l) => l.lotNumber),
          ['2', '21']);
    });

    test('entries grouped by category order, sorted by entry number', () {
      final groups = groupEntriesByCategory(
        [
          entry(12, 'SeniorMAX', 'S12'),
          entry(3, 'MicroMAX', 'M3'),
          entry(null, 'MicroMAX', 'Mx'),
          entry(1, 'microMAX', 'M1'),
          entry(5, 'Other', 'O5'),
        ],
        categoryOrder: ['MicroMAX', 'SeniorMAX'],
      );
      expect(groups.map((g) => g.$1), ['MicroMAX', 'SeniorMAX', 'Other']);
      expect(groups[0].$2.map((e) => e.driverName), ['M1', 'M3', 'Mx']);
    });

    test('lot search: assigned first, any field incl. barcode', () {
      final lots = [
        lot('2', batches: [
          batch(1, 'Race', ['ABC1'])
        ]),
        lot('1', comp: '7', driver: 'Driver Seven'),
      ];
      expect(searchTyreLots(lots, '').map((l) => l.lotNumber), ['1', '2']);
      expect(searchTyreLots(lots, 'abc').map((l) => l.lotNumber), ['2']);
      expect(searchTyreLots(lots, 'seven').map((l) => l.lotNumber), ['1']);
    });

    test('driver name: stored text, else approved entry, else dash', () {
      final entries = [entry(7, 'MicroMAX', 'Entry Name')];
      expect(driverNameForLot(lot('1', comp: '7', driver: 'Stored'), entries),
          'Stored');
      expect(driverNameForLot(lot('1', comp: '7'), entries), 'Entry Name');
      expect(
          driverNameForLot(lot('1', comp: '7', category: 'MiniMAX'), entries),
          '-');
      expect(driverNameForLot(lot('1'), entries), '-');
    });
  });

  group('check', () {
    final lots = [
      lot('1', comp: '7', batches: [
        batch(1, 'Race', ['OK1'])
      ]),
      lot('2', comp: '8', driver: 'Other Driver', batches: [
        batch(1, 'Practice', ['W1'])
      ]),
      lot('3', batches: [
        batch(1, 'Race', ['N1'])
      ]),
      lot('1', category: 'MiniMAX', comp: '7', batches: [
        batch(1, 'Race', ['MINI1'])
      ]),
    ];

    TyreCheckStatus status(String code, {String comp = '7', String? cat}) =>
        classifyTyreForCompetitor(
                lots: lots, barcode: code, compNo: comp, category: cat)
            .status;

    test('OK / WRONG / not assigned / UNKNOWN', () {
      expect(status('OK1'), TyreCheckStatus.ok);
      expect(status(' OK1 '), TyreCheckStatus.ok);
      expect(status('W1'), TyreCheckStatus.wrongCompetitor);
      expect(status('N1'), TyreCheckStatus.notAssigned);
      expect(status('nope'), TyreCheckStatus.unknown);
    });

    test('category narrows the check when known', () {
      expect(status('MINI1'), TyreCheckStatus.ok, reason: 'no category');
      expect(status('MINI1', cat: 'MicroMAX'),
          TyreCheckStatus.wrongCompetitor);
      expect(status('MINI1', cat: 'minimax'), TyreCheckStatus.ok);
    });

    test('check feedback texts', () {
      final entries = <TyreEntry>[];
      final wrong = checkFeedback(
          classifyTyreForCompetitor(lots: lots, barcode: 'W1', compNo: '7'),
          entries);
      expect(wrong.tone, TyreScanTone.error);
      expect(wrong.title, startsWith('WRONG'));
      expect(wrong.lines, [
        'Lot 2 · MicroMAX · Batch 1 (Practice)',
        'Comp no 8 · Other Driver',
      ]);
      final unknown = checkFeedback(
          classifyTyreForCompetitor(lots: lots, barcode: 'zz', compNo: '7'),
          entries);
      expect(unknown.tone, TyreScanTone.warning);
      expect(unknown.title, startsWith('UNKNOWN'));
      expect(
          checkFeedback(
                  classifyTyreForCompetitor(
                      lots: lots, barcode: 'OK1', compNo: '7'),
                  entries)
              .tone,
          TyreScanTone.success);
    });

    test('lookup: barcode first, else every lot with that number', () {
      expect(lookupTyreCode(lots, 'W1').map((l) => l.lotNumber), ['2']);
      expect(lookupTyreCode(lots, ' 1 ').map((l) => l.categoryLabel),
          ['MicroMAX', 'MiniMAX']);
      expect(lookupTyreCode(lots, ''), isEmpty);
      expect(lookupTyreCode(lots, 'none'), isEmpty);
    });

    test('entries with a comp no', () {
      final entries = [
        entry(7, 'MicroMAX', 'a'),
        entry(7, 'MiniMAX', 'b'),
        entry(17, 'MicroMAX', 'c'),
      ];
      expect(entriesWithCompNo(entries, '7').length, 2);
      expect(entriesWithCompNo(entries, ''), isEmpty);
    });

    test('quick scan: lot, category, comp no, driver', () {
      final entries = [entry(7, 'MicroMAX', 'Seven')];
      final assigned = quickScanFeedback(
          describeScannedTyre(lots: lots, entries: entries, barcode: 'OK1'));
      expect(assigned.tone, TyreScanTone.success);
      expect(assigned.title, 'Tyre OK1: Comp no 7 · Seven');
      expect(assigned.lines, ['Lot 1 · MicroMAX · Batch 1 (Race)']);
      final notAssigned = quickScanFeedback(
          describeScannedTyre(lots: lots, entries: entries, barcode: 'N1'));
      expect(notAssigned.title, 'Tyre N1: not assigned yet');
      final unknown = quickScanFeedback(
          describeScannedTyre(lots: lots, entries: entries, barcode: 'Q'));
      expect(unknown.title, 'Tyre Q: not registered for this event');
      expect(unknown.tone, TyreScanTone.error);
    });

    test('camera cooldown ignores a code held in view', () {
      final c = ScanCooldown();
      final t0 = DateTime(2026);
      expect(c.accept('A', t0), isTrue);
      expect(c.accept('A', t0.add(const Duration(milliseconds: 500))), isFalse);
      expect(c.accept('B', t0.add(const Duration(milliseconds: 600))), isTrue);
      expect(c.accept('A', t0.add(const Duration(seconds: 4))), isTrue);
      expect(c.accept(' ', t0), isFalse);
    });
  });

  group('driver view', () {
    final lots = [
      lot('1', comp: '7', batches: [
        batch(1, 'Race', ['a'])
      ]),
      lot('2', comp: '7', batches: [
        batch(1, 'Practice', ['b'])
      ]),
      lot('3', comp: '7', category: 'MiniMAX'),
      lot('4', comp: '17'),
      lot('5'),
    ];

    test('only the entry own lots (comp no + category)', () {
      expect(
          driverTyreLots(lots, entryNumber: 7, category: 'MicroMAX')
              .map((l) => l.lotNumber),
          ['1', '2']);
      expect(driverTyreLots(lots, entryNumber: null, category: 'MicroMAX'),
          isEmpty);
      expect(driverTyreLots(lots, entryNumber: 9, category: 'MicroMAX'),
          isEmpty);
    });

    Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('sheet shows barcodes with Race / Practice', (tester) async {
      await tester.pumpWidget(host(DriverTyresSheet(
        eventId: 'e',
        entryNumber: 7,
        category: 'MicroMAX',
        loader: ({required eventId, required entryNumber, required category}) async =>
            driverTyreLots(lots, entryNumber: entryNumber, category: category),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Allocated Tyres'), findsOneWidget);
      expect(find.text('#7 · MicroMAX'), findsOneWidget);
      expect(find.text('Lot 1 · MicroMAX'), findsOneWidget);
      expect(find.text('Lot 2 · MicroMAX'), findsOneWidget);
      expect(find.text('Race'), findsOneWidget);
      expect(find.text('Practice'), findsOneWidget);
      expect(find.text('a'), findsOneWidget);
      expect(find.text('b'), findsOneWidget);
      expect(find.text('Lot 3 · MiniMAX'), findsNothing);
    });

    testWidgets('sheet says not assigned yet when there are no lots',
        (tester) async {
      await tester.pumpWidget(host(DriverTyresSheet(
        eventId: 'e',
        entryNumber: 9,
        category: 'MicroMAX',
        loader: ({required eventId, required entryNumber, required category}) async =>
            const <TyreLot>[],
      )));
      await tester.pumpAndSettle();
      expect(find.text(kTyresNotAssignedTitle), findsOneWidget);
      expect(find.text(kTyresNotAssignedMessage), findsOneWidget);
    });
  });

  group('source pins', () {
    test('assign / delete guarded by "unassigned" = NULL or empty', () {
      expect(kTyreUnassignedCompNoFilter,
          'assigned_comp_no.is.null,assigned_comp_no.eq.');
      expect(kTyreUnassignedDriverFilter,
          'assigned_driver.is.null,assigned_driver.eq.');
      final src = File(
              'lib/pages/scruitneer_pages/tyre_lots_page/tyre_lots_data.dart')
          .readAsStringSync();
      expect(src.contains(".or(kTyreUnassignedCompNoFilter)"), isTrue);
      expect(src.contains(".or(kTyreUnassignedDriverFilter)"), isTrue);
      expect(src.contains('returnRows: true'), isTrue);
      // Failed rollback is reported, not swallowed.
      expect(src.contains('tyreLotMaybeIncompleteMessage(lotNumber)'), isTrue);
      expect(src.contains('catch (_) {}'), isFalse);
    });

    test('landing: Tyres button under the unchanged Weighment row', () {
      final src = File(
              'lib/pages/scruitneer_pages/scruitneer_landing/scruitneer_landing_widget.dart')
          .readAsStringSync();
      expect(src.contains('child: Wrap('), isFalse);
      final row = src.indexOf('.spaceBetween');
      final weigh = src.indexOf("text: 'Weighment'");
      final scrut = src.indexOf("'Scrutiny Check',");
      final tyres = src.indexOf("text: 'Tyres'");
      expect(row, greaterThan(0));
      expect(weigh, greaterThan(row));
      expect(scrut, greaterThan(weigh));
      expect(tyres, greaterThan(scrut));
      expect(src.contains('showScrutineerTyresButton('), isTrue);
    });

    test('Race Day uses the shared tyre-lot event types', () {
      final src = File(
              'lib/pages/user_pages/user_home_page/user_home_page_widget.dart')
          .readAsStringSync();
      expect(src.contains('isTyreLotEvent(cardEventsRow.eventType)'), isTrue);
      expect(src.contains("'Karting_IAME'"), isFalse);
    });

    test('tyre code has no hard-coded colours', () {
      for (final f in [
        'lib/pages/scruitneer_pages/tyre_lots_page/tyre_lots_tabs.dart',
        'lib/pages/scruitneer_pages/tyre_lots_page/tyre_lots_page_widget.dart',
        'lib/pages/scruitneer_pages/tyre_lots_page/tyre_scan_dialog.dart',
        'lib/pages/scruitneer_pages/tyre_lots_page/tyre_lot_widgets.dart',
        'lib/pages/user_pages/user_home_page/driver_tyres_sheet.dart',
      ]) {
        final src = File(f).readAsStringSync();
        expect(RegExp(r'Color\(0x').hasMatch(src), isFalse, reason: f);
        expect(RegExp(r'Colors\.(?!transparent)').hasMatch(src), isFalse,
            reason: f);
      }
    });
  });
}
