// JK entry form step header + team-page skip (user 2026-11-29): pure helpers
// in jk_form_helpers.dart and StepProgressHeader with the JK titles. No
// backend (EventCategoriesRow is built from a plain map).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/database/tables/event_categories.dart';
import 'package:race_central/components/step_progress_header.dart';
import 'package:race_central/pages/user_pages/jk_pages/jk_form_helpers.dart';

EventCategoriesRow cat({String? type, bool? noTeamName}) =>
    EventCategoriesRow({'category_type': type, 'noTeamName': noTeamName});

void main() {
  group('jkSkipsTeamPage', () {
    test('null row and null type get the team page', () {
      expect(jkSkipsTeamPage(null), isFalse);
      expect(jkSkipsTeamPage(cat()), isFalse);
      expect(jkSkipsTeamPage(cat(noTeamName: false)), isFalse);
    });
    test('one-make types skip, whatever noTeamName says (unchanged)', () {
      for (final t in ['onemake_2w', 'onemake_4w']) {
        for (final n in [null, false, true]) {
          expect(jkSkipsTeamPage(cat(type: t, noTeamName: n)), isTrue,
              reason: '$t / $n');
        }
      }
    });
    test('other types follow noTeamName', () {
      for (final t in ['F4', 'touring', 'open_wheel', '', null]) {
        expect(jkSkipsTeamPage(cat(type: t, noTeamName: true)), isTrue,
            reason: '$t');
        expect(jkSkipsTeamPage(cat(type: t, noTeamName: false)), isFalse,
            reason: '$t');
        expect(jkSkipsTeamPage(cat(type: t)), isFalse, reason: '$t');
      }
    });
    test('type match is exact (no case folding)', () {
      expect(jkSkipsTeamPage(cat(type: 'OneMake_2W')), isFalse);
    });
  });

  group('jkStepTitles', () {
    test('five steps with the team page', () {
      expect(jkStepTitles(skipTeam: false, numberByLot: false), [
        'Vehicle',
        'Racing number',
        'Address & emergency',
        'Entrant team',
        'Documents & submit',
      ]);
    });
    test('four steps without the team page', () {
      expect(jkStepTitles(skipTeam: true, numberByLot: false), [
        'Vehicle',
        'Racing number',
        'Address & emergency',
        'Documents & submit',
      ]);
    });
    test('number by lot renames step 2 only', () {
      for (final skip in [false, true]) {
        final titles = jkStepTitles(skipTeam: skip, numberByLot: true);
        expect(titles[1], 'Racing number (by lot)');
        expect(titles, hasLength(skip ? 4 : 5));
      }
    });
  });

  group('jkStepIndex', () {
    test('identity with the team page', () {
      for (var p = 0; p <= 4; p++) {
        expect(jkStepIndex(p, skipTeam: false), p);
      }
    });
    test('pages 0,1,2,4 map to steps 0-3 without it; page 3 shows step 2', () {
      expect([0, 1, 2, 4].map((p) => jkStepIndex(p, skipTeam: true)),
          [0, 1, 2, 3]);
      expect(jkStepIndex(3, skipTeam: true), 2);
    });
    test('every page maps inside the titles list', () {
      for (final skip in [false, true]) {
        final n = jkStepTitles(skipTeam: skip, numberByLot: false).length;
        for (var p = 0; p <= 4; p++) {
          final s = jkStepIndex(p, skipTeam: skip);
          expect(s, inInclusiveRange(0, n - 1), reason: 'page $p skip $skip');
        }
      }
    });
  });

  group('StepProgressHeader with JK titles', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<String> render(WidgetTester tester, int page,
        {required bool skip, bool lot = false}) async {
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('GoogleFonts')) old?.call(d);
      };
      try {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Column(children: [
              StepProgressHeader(
                step: jkStepIndex(page, skipTeam: skip),
                titles: jkStepTitles(skipTeam: skip, numberByLot: lot),
              ),
            ]),
          ),
        ));
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = old;
      }
      return tester
          .widget<Text>(find.byType(Text).first)
          .textSpan!
          .toPlainText();
    }

    testWidgets('team category: page 3 is step 4 of 5', (tester) async {
      expect(await render(tester, 3, skip: false),
          'Step 4 of 5  ·  Entrant team');
      expect(await render(tester, 4, skip: false),
          'Step 5 of 5  ·  Documents & submit');
    });

    testWidgets('no-team category: page 4 is step 4 of 4', (tester) async {
      expect(await render(tester, 2, skip: true),
          'Step 3 of 4  ·  Address & emergency');
      expect(await render(tester, 4, skip: true),
          'Step 4 of 4  ·  Documents & submit');
    });

    testWidgets('lot category: step 2 title', (tester) async {
      expect(await render(tester, 1, skip: false, lot: true),
          'Step 2 of 5  ·  Racing number (by lot)');
    });
  });
}
