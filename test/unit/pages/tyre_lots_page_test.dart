// TA1 (2026-12-06): scrutineer Tyres page smoke tests with a fake store (no
// Supabase). The camera dialog is not opened here (needs a device camera).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:race_central/pages/scruitneer_pages/tyre_lots_page/tyre_lots_data.dart';
import 'package:race_central/pages/scruitneer_pages/tyre_lots_page/tyre_lots_helpers.dart';
import 'package:race_central/pages/scruitneer_pages/tyre_lots_page/tyre_lots_page_widget.dart';

class FakeTyreLotsStore extends TyreLotsStore {
  FakeTyreLotsStore() : super('e1');

  int createCalls = 0;
  List<DraftTyreBatch>? lastBatches;

  @override
  Future<bool> load() async {
    lots = const [
      TyreLot(
        id: 'L1',
        lotNumber: '12',
        category: 'MicroMAX',
        assignedCompNo: '7',
        assignedDriver: 'Driver Seven',
        batches: [
          TyreBatch(batchNo: 1, allocation: 'Race', barcodes: ['T1', 'T2']),
        ],
      ),
      TyreLot(
        id: 'L2',
        lotNumber: '13',
        category: 'MicroMAX',
        batches: [
          TyreBatch(batchNo: 1, allocation: 'Practice', barcodes: ['T3']),
        ],
      ),
    ];
    entries = const [
      TyreEntry(
        registrationId: 'r7',
        entryNumber: 7,
        category: 'MicroMAX',
        driverName: 'Driver Seven',
      ),
    ];
    categories = const ['MicroMAX', 'MiniMAX'];
    loadedOnce = true;
    notifyListeners();
    return true;
  }

  @override
  Future<String?> createLot({
    required String lotNumber,
    required String? category,
    required List<DraftTyreBatch> batches,
  }) async {
    createCalls++;
    lastBatches = batches;
    return registerLotError(
      eventId: eventId,
      lotNumber: lotNumber,
      category: category,
      batches: batches,
      lots: lots,
    );
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('GoogleFonts') || msg.contains('google_fonts')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  Future<FakeTyreLotsStore> pumpPage(WidgetTester tester) async {
    ignoreFontErrors();
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = FakeTyreLotsStore();
    final model = TyreLotsPageModel()..store = store;
    await tester.pumpWidget(MaterialApp(
      home: Provider<TyreLotsPageModel>.value(
        value: model,
        child: const TyreLotsPageWidget(eventID: 'e1', eventName: 'Round 1'),
      ),
    ));
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('tabs, title and the quick Scan to check button',
      (tester) async {
    await pumpPage(tester);
    expect(find.text('Tyres · Round 1'), findsOneWidget);
    for (final t in ['Register', 'Assign', 'Check', 'Lots']) {
      expect(find.text(t), findsOneWidget);
    }
    expect(find.text('Scan to check'), findsOneWidget);
    expect(find.text('New tyre lot'), findsOneWidget);
  });

  testWidgets('register: gun scan needs a batch; duplicates are refused',
      (tester) async {
    final store = await pumpPage(tester);
    final scanField = find.widgetWithText(TextField, 'Add a batch to scan tyres');
    await tester.enterText(scanField, 'NEW1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(kTyreAddBatchFirstMessage), findsOneWidget);

    await tester.tap(find.text('Add batch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();

    final gun =
        find.widgetWithText(TextField, 'Scan tyre (gun) or type + Enter');
    await tester.enterText(gun, 'T1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Tyre T1 already belongs to lot "12".'), findsOneWidget);

    await tester.enterText(gun, 'NEW1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('NEW1'), findsOneWidget);

    // Category still missing -> the save is refused with the message.
    await tester.enterText(find.widgetWithText(TextField, 'Lot number'), '99');
    await tester.tap(find.text('Save lot'));
    await tester.pumpAndSettle();
    expect(store.createCalls, 1);
    expect(find.text(kTyreChooseCategoryMessage), findsWidgets);
    expect(store.lastBatches!.single.allocation, 'Practice');
    expect(store.lastBatches!.single.codes, ['NEW1']);
  });

  testWidgets('assign tab lists the entry with its lot', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Assign'));
    await tester.pumpAndSettle();
    expect(find.text('#7'), findsOneWidget);
    expect(find.text('Driver Seven'), findsOneWidget);
    expect(find.text('Lot 12 · Race'), findsOneWidget);

    // Picker: more lots may be added to an entry that already has one; only
    // unassigned lots of the same category are offered.
    await tester.tap(find.byTooltip('Assign a lot'));
    await tester.pumpAndSettle();
    expect(find.text('Assign a lot to #7'), findsOneWidget);
    expect(find.text('Lot 13'), findsOneWidget);
    expect(find.text('Lot 12'), findsNothing);
  });

  testWidgets('check tab: OK and WRONG for comp 7', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Comp no'), '7');
    await tester.pumpAndSettle();
    final gun =
        find.widgetWithText(TextField, 'Scan tyre (gun) or type + Enter');
    await tester.enterText(gun, 'T2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('OK: tyre T2'), findsOneWidget);
    await tester.enterText(gun, 'T3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('WRONG: tyre T3 is in a lot not assigned yet'),
        findsOneWidget);

    // Leading zeros are ignored: "07" is comp 7.
    await tester.enterText(find.widgetWithText(TextField, 'Comp no'), '07');
    await tester.pumpAndSettle();
    expect(find.text('#7 · Driver Seven · MicroMAX'), findsOneWidget);
  });

  testWidgets('check tab: comp no in two categories blocks scanning',
      (tester) async {
    final store = await pumpPage(tester);
    store.entries = [
      ...store.entries,
      const TyreEntry(
        registrationId: 'r7b',
        entryNumber: 7,
        category: 'MiniMAX',
        driverName: 'Mini Seven',
      ),
    ];
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Comp no'), '7');
    await tester.pumpAndSettle();
    final hint = tyreChooseCompCategoryMessage('7');
    expect(find.text(hint), findsWidgets);
    final scan = tester.widget<TextField>(find.widgetWithText(TextField, hint));
    expect(scan.enabled, isFalse);
    await tester.tap(find.text('MiniMAX · Mini Seven'));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsNothing);
    final gun =
        find.widgetWithText(TextField, 'Scan tyre (gun) or type + Enter');
    expect(tester.widget<TextField>(gun).enabled, isTrue);
  });

  testWidgets('lots tab: unassigned lot can be deleted, assigned cannot',
      (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Lots'));
    await tester.pumpAndSettle();
    expect(find.text('2 lots · 1 assigned · 3 tyres'), findsOneWidget);
    await tester.tap(find.text('Lot 12 · MicroMAX'));
    await tester.pumpAndSettle();
    expect(find.text('Delete lot'), findsNothing);
    await tester.tap(find.text('Lot 13 · MicroMAX'));
    await tester.pumpAndSettle();
    expect(find.text('Delete lot'), findsOneWidget);
  });
}
