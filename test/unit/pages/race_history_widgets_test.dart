// HI1 (2026-12-13) race history card (no backend).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/driver_race_history.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/user_pages/race_history/race_history_widgets.dart';

RaceHistoryEntry _entry({
  int? entryNumber,
  String? teamName,
  List<HistoryRaceResult> results = const [],
}) =>
    RaceHistoryEntry(
      registration: EventRegistrationsRow({
        'id': 'r1',
        'event_id': 'e1',
        'category': 'Senior',
        if (entryNumber != null) 'entry_number': entryNumber,
        if (teamName != null) 'teamName': teamName,
      }),
      event: EventsRow({
        'event_uid': 'e1',
        'event_name': 'Round 1',
        'eventStartDate': '2026-11-01',
        'eventEndDate': '2026-11-02',
        'event_pColour': '#ffed00',
      }),
      results: results,
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(WidgetTester tester, Widget child) async {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('GoogleFonts')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SizedBox(width: 400, child: child)),
    ));
    await tester.pump();
  }

  testWidgets('no results -> "Results not published"; number 0 -> "-"',
      (tester) async {
    var taps = 0;
    await pump(
      tester,
      RaceHistoryCard(entry: _entry(entryNumber: 0), onTap: () => taps++),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(kResultsNotPublishedText), findsOneWidget);
    expect(find.text('No. -'), findsOneWidget);
    expect(find.text('Round 1'), findsOneWidget);
    // Missing venue / team: '-' for venue, no team line, no placeholder.
    expect(find.byIcon(Icons.groups_rounded), findsNothing);
    expect(find.textContaining('Loading'), findsNothing);
    await tester.tap(find.text('Round 1'));
    expect(taps, 1);
  });

  testWidgets('result chips and team are shown', (tester) async {
    await pump(
      tester,
      RaceHistoryCard(
        entry: _entry(entryNumber: 27, teamName: 'Team A', results: const [
          HistoryRaceResult(label: 'R1', outcome: 'P3 · 15 pts', finished: true),
          HistoryRaceResult(label: 'R2', outcome: 'DNF', finished: false),
        ]),
        onTap: () {},
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('R1 P3 · 15 pts'), findsOneWidget);
    expect(find.text('R2 DNF'), findsOneWidget);
    expect(find.text('No. 27'), findsOneWidget);
    expect(find.text('Team A'), findsOneWidget);
    expect(find.text(kResultsNotPublishedText), findsNothing);
  });

  testWidgets('event colour is never used for text', (tester) async {
    await pump(
      tester,
      RaceHistoryCard(entry: _entry(entryNumber: 5), onTap: () {}),
    );
    const jk = Color(0xFFFFED00);
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      expect(t.style?.color, isNot(jk), reason: t.data);
    }
    for (final i in tester.widgetList<Icon>(find.byType(Icon))) {
      expect(i.color, isNot(jk));
    }
  });
}
