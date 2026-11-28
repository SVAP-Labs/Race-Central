// PG page 3 step 1 (2026-11-28): driver events list + Race Day + nav bar.
// No Firebase/Supabase: pure pairing + shared widgets only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/driver_entries.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/components/app_nav_bar.dart';
import 'package:race_central/components/pull_to_refresh.dart';

EventRegistrationsRow reg(String id, String eventId) =>
    EventRegistrationsRow({'id': id, 'event_id': eventId});
EventsRow event(String uid) => EventsRow({'event_uid': uid});

void main() {
  group('pairEntriesWithEvents', () {
    test('each registration gets its event, registration order kept', () {
      final entries = pairEntriesWithEvents(
        [reg('r1', 'e2'), reg('r2', 'e1'), reg('r3', 'e2')],
        [event('e1'), event('e2')],
      );
      expect(entries.map((e) => e.registration.id), ['r1', 'r2', 'r3']);
      expect(entries.map((e) => e.event?.eventUid), ['e2', 'e1', 'e2']);
    });

    test('missing event row gives null (the card is skipped)', () {
      final entries = pairEntriesWithEvents([reg('r1', 'gone')], []);
      expect(entries.single.event, isNull);
    });

    test('no registrations -> empty', () {
      expect(pairEntriesWithEvents([], [event('e1')]), isEmpty);
    });
  });

  group('AppNavBar', () {
    Future<List<String>> pumpBar(WidgetTester tester, int? current) async {
      final taps = <String>[];
      AppNavTab tab(String label) => AppNavTab(
            icon: Icons.circle,
            label: label,
            onSelect: (_) => taps.add(label),
          );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AppNavBar(
            tabs: [tab('Events'), tab('Race'), tab('Profile')],
            currentIndex: current,
          ),
        ),
      ));
      return taps;
    }

    testWidgets('tapping the open tab does nothing', (tester) async {
      final taps = await pumpBar(tester, 0);
      await tester.tap(find.text('Events'));
      expect(taps, isEmpty);
    });

    testWidgets('tapping another tab opens it', (tester) async {
      final taps = await pumpBar(tester, 0);
      await tester.tap(find.text('Race'));
      await tester.tap(find.text('Profile'));
      expect(taps, ['Race', 'Profile']);
    });

    testWidgets('no current tab: every tab opens', (tester) async {
      final taps = await pumpBar(tester, null);
      await tester.tap(find.text('Events'));
      expect(taps, ['Events']);
    });
  });

  testWidgets('PullToRefresh calls onRefresh on pull down, even when short',
      (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PullToRefresh(
          onRefresh: () async => refreshed++,
          child: const SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            child: SizedBox(height: 50, child: Text('content')),
          ),
        ),
      ),
    ));
    await tester.fling(find.text('content'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });
}
