// Race Day scrutiny status for the driver (2026-12-20): status rules, pairing
// and the card panel. No Supabase: rows are built in memory.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/driver_entries.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/components/scrutiny_status_badge.dart';
import 'package:race_central/pages/user_pages/user_home_page/race_day_scrutiny_panel.dart';

final _saved = DateTime(2026, 12, 20, 9);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('scrutinyPartStatus', () {
    test('OK flag wins, else saved -> In Progress, else Pending', () {
      expect(scrutinyPartStatus(ok: true, scrutinisedAt: null),
          HubScrutinyStatus.ok);
      expect(scrutinyPartStatus(ok: true, scrutinisedAt: _saved),
          HubScrutinyStatus.ok);
      expect(scrutinyPartStatus(ok: false, scrutinisedAt: _saved),
          HubScrutinyStatus.inProgress);
      expect(scrutinyPartStatus(ok: null, scrutinisedAt: null),
          HubScrutinyStatus.pending);
    });
  });

  group('buildRaceDayScrutiny', () {
    test('vehicle uses kartOK + vehicle row, driver uses driverOK + driver row',
        () {
      final s = buildRaceDayScrutiny(
        EventRegistrationsRow({'id': 'r1', 'kartOK': true, 'driverOK': false}),
        driverRow: DriverScrutinyRow({
          'scrutinised_at': _saved.toIso8601String(),
          'remarks': '  Gloves worn out  ',
        }),
        vehicleRow: KartScrutinyCheckRow({'remarks': null}),
      );
      expect(s.vehicle, HubScrutinyStatus.ok);
      expect(s.driver, HubScrutinyStatus.inProgress);
      expect(s.driverRemarks, 'Gloves worn out');
      expect(s.vehicleRemarks, '');
    });

    test('no rows -> Pending, no remarks', () {
      final s = buildRaceDayScrutiny(EventRegistrationsRow({'id': 'r1'}));
      expect(s.vehicle, HubScrutinyStatus.pending);
      expect(s.driver, HubScrutinyStatus.pending);
      expect(s.vehicleRemarks, isEmpty);
      expect(s.driverRemarks, isEmpty);
    });
  });

  test('pairEntriesWithEvents attaches scrutiny by registration id', () {
    const s = RaceDayScrutiny(
      vehicle: HubScrutinyStatus.ok,
      driver: HubScrutinyStatus.pending,
    );
    final entries = pairEntriesWithEvents(
      [
        EventRegistrationsRow({'id': 'r1', 'event_id': 'e1'}),
        EventRegistrationsRow({'id': 'r2', 'event_id': 'e1'}),
      ],
      [
        EventsRow({'event_uid': 'e1'})
      ],
      scrutinyByRegistrationId: {'r1': s},
    );
    expect(entries[0].scrutiny, same(s));
    expect(entries[1].scrutiny, isNull);
    // Registered Events tab: nothing loaded.
    expect(
      pairEntriesWithEvents(
        [
          EventRegistrationsRow({'id': 'r1', 'event_id': 'e1'})
        ],
        const [],
      ).single.scrutiny,
      isNull,
    );
  });

  group('RaceDayScrutinyPanel', () {
    Future<void> pump(WidgetTester tester, RaceDayScrutiny s) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(body: RaceDayScrutinyPanel(scrutiny: s)),
        ));

    testWidgets('shows both badges and only non-empty remarks', (tester) async {
      await pump(
        tester,
        const RaceDayScrutiny(
          vehicle: HubScrutinyStatus.inProgress,
          driver: HubScrutinyStatus.ok,
          vehicleRemarks: 'Replace chain guard',
        ),
      );
      expect(find.text('Scrutiny'), findsOneWidget);
      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);
      expect(find.textContaining('Replace chain guard', findRichText: true),
          findsOneWidget);
      expect(find.textContaining('Driver remarks', findRichText: true),
          findsNothing);
    });

    testWidgets('no remarks -> badges only', (tester) async {
      await pump(
        tester,
        const RaceDayScrutiny(
          vehicle: HubScrutinyStatus.pending,
          driver: HubScrutinyStatus.pending,
        ),
      );
      expect(find.text('Pending'), findsNWidgets(2));
      expect(find.textContaining('remarks', findRichText: true), findsNothing);
    });
  });
}
