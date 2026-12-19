// SH2 (2026-11-29): scrutiny hub (WithADropPage) + weighment print sheet.
// Pure rules only — no Supabase / Firebase is called.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_data.dart';
import 'package:race_central/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_helpers.dart';
import 'package:race_central/pages/scruitneer_pages/weighment_print_sheet/weighment_print_helpers.dart';

void main() {
  group('driverScrutinyFormFor (H2)', () {
    test('known types open the same forms as before', () {
      expect(driverScrutinyFormFor('karting'), DriverScrutinyForm.kart);
      expect(driverScrutinyFormFor('touring'), DriverScrutinyForm.adult);
      expect(driverScrutinyFormFor('f4'), DriverScrutinyForm.adult);
      expect(driverScrutinyFormFor('onemake_4w'), DriverScrutinyForm.adult);
      expect(driverScrutinyFormFor('onemake_2w'), DriverScrutinyForm.twoWheel);
    });

    test('empty / unknown type opens no form', () {
      for (final t in [null, '', ' ', 'Karting', 'KARTING', 'karting ', 'x']) {
        expect(driverScrutinyFormFor(t), isNull, reason: 'type "$t"');
      }
    });
  });

  group('vehicleScrutinyFormFor (H2)', () {
    test('known types open the same forms as before', () {
      expect(vehicleScrutinyFormFor('touring'), VehicleScrutinyForm.touring);
      expect(vehicleScrutinyFormFor('karting'), VehicleScrutinyForm.kart);
      expect(vehicleScrutinyFormFor('f4'), VehicleScrutinyForm.openWheel);
      expect(
          vehicleScrutinyFormFor('onemake_2w'), VehicleScrutinyForm.twoWheeler);
      expect(
          vehicleScrutinyFormFor('onemake_4w'), VehicleScrutinyForm.onemake4w);
    });

    test('empty / unknown type no longer falls back to the kart form', () {
      for (final t in [null, '', 'Touring', 'open_wheel', 'x']) {
        expect(vehicleScrutinyFormFor(t), isNull, reason: 'type "$t"');
      }
    });

    test('message text', () {
      expect(kCategoryTypeMissingMessage,
          'Category type not set for this category — please contact the organiser.');
    });
  });

  group('hubText', () {
    test("null or empty -> '-', else unchanged", () {
      expect(hubText(null), '-');
      expect(hubText(''), '-');
      expect(hubText(' '), ' ');
      expect(hubText('Asha'), 'Asha');
    });
  });

  group('buildHubCardDetails (H8)', () {
    test('each card gets its own name and remarks', () {
      final details = buildHubCardDetails(
        entries: [
          (registrationId: 'r1', driverId: 'd1'),
          (registrationId: 'r2', driverId: 'd2'),
        ],
        driverNameById: {'d1': 'Asha', 'd2': 'Ravi'},
        driverRemarksByRegistrationId: {'r1': 'Helmet OK', 'r2': 'Gloves'},
        vehicleRemarksByRegistrationId: {'r1': 'Seal 12', 'r2': 'Tyres'},
      );
      expect(details['r1']!.driverName, 'Asha');
      expect(details['r1']!.driverRemarks, 'Helmet OK');
      expect(details['r1']!.vehicleRemarks, 'Seal 12');
      expect(details['r2']!.driverName, 'Ravi');
      expect(details['r2']!.driverRemarks, 'Gloves');
      expect(details['r2']!.vehicleRemarks, 'Tyres');
    });

    test("missing rows, null or empty values -> '-'", () {
      final details = buildHubCardDetails(
        entries: [
          (registrationId: 'r1', driverId: 'd1'),
          (registrationId: 'r2', driverId: null),
          (registrationId: 'r3', driverId: 'gone'),
        ],
        driverNameById: {'d1': '', 'gone2': 'x'},
        driverRemarksByRegistrationId: {'r1': null},
        vehicleRemarksByRegistrationId: {'r3': ''},
      );
      for (final id in ['r1', 'r2', 'r3']) {
        expect(details[id]!.driverName, '-', reason: id);
        expect(details[id]!.driverRemarks, '-', reason: id);
        expect(details[id]!.vehicleRemarks, '-', reason: id);
      }
    });

    test('same driver in two entries: both cards show the name', () {
      final details = buildHubCardDetails(
        entries: [
          (registrationId: 'r1', driverId: 'd1'),
          (registrationId: 'r2', driverId: 'd1'),
        ],
        driverNameById: {'d1': 'Asha'},
        driverRemarksByRegistrationId: const {},
        vehicleRemarksByRegistrationId: const {},
      );
      expect(details['r1']!.driverName, 'Asha');
      expect(details['r2']!.driverName, 'Asha');
    });

    test('entry without id is skipped', () {
      final details = buildHubCardDetails(
        entries: [(registrationId: null, driverId: 'd1')],
        driverNameById: {'d1': 'Asha'},
        driverRemarksByRegistrationId: const {},
        vehicleRemarksByRegistrationId: const {},
      );
      expect(details, isEmpty);
    });
  });

  group('ScrutinyHubData.detailsFor', () {
    test("unknown registration -> all '-'", () {
      const data = ScrutinyHubData([], {});
      final d = data.detailsFor(EventRegistrationsRow({'id': 'r9'}));
      expect(
          [d.driverName, d.driverRemarks, d.vehicleRemarks], ['-', '-', '-']);
    });

    test('known registration -> its details', () {
      const data = ScrutinyHubData([], {
        'r1': HubCardDetails(driverName: 'Asha'),
      });
      expect(data.detailsFor(EventRegistrationsRow({'id': 'r1'})).driverName,
          'Asha');
    });
  });

  group('ScrutinyHubFilter', () {
    test('equal filters are equal (cached list reused)', () {
      const a = ScrutinyHubFilter(
          eventId: 'e1',
          team: 'T',
          status: HubScrutinyStatus.ok,
          category: 'C');
      const b = ScrutinyHubFilter(
          eventId: 'e1',
          team: 'T',
          status: HubScrutinyStatus.ok,
          category: 'C');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('any changed filter is different (list reloaded)', () {
      const base = ScrutinyHubFilter(eventId: 'e1');
      expect(base == const ScrutinyHubFilter(eventId: 'e2'), isFalse);
      expect(
          base == const ScrutinyHubFilter(eventId: 'e1', team: 'T'), isFalse);
      expect(
          base ==
              const ScrutinyHubFilter(
                  eventId: 'e1', status: HubScrutinyStatus.pending),
          isFalse);
      expect(base == const ScrutinyHubFilter(eventId: 'e1', category: 'C'),
          isFalse);
    });
  });

  group('uniqueIds / chunked', () {
    test('uniqueIds drops nulls and repeats, keeps first-seen order', () {
      expect(uniqueIds(['b', null, 'a', 'b', 'c', null, 'a']), ['b', 'a', 'c']);
      expect(uniqueIds(const []), isEmpty);
    });

    test('chunked splits into lists of at most size', () {
      expect(chunked([1, 2, 3, 4, 5], 2), [
        [1, 2],
        [3, 4],
        [5],
      ]);
      expect(chunked([1, 2], 100), [
        [1, 2],
      ]);
      expect(chunked(<int>[], 3), isEmpty);
      final big = List.generate(250, (i) => i);
      final parts = chunked(big, 100);
      expect(parts.map((p) => p.length), [100, 100, 50]);
      expect(parts.expand((p) => p).toList(), big);
    });
  });

  group('hub sources (H1, H5)', () {
    final data = File(
            'lib/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_data.dart')
        .readAsStringSync();
    final widget = File(
            'lib/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/with_a_drop_page_widget.dart')
        .readAsStringSync();

    test("list = approved entries (status 'approved'), not somOK", () {
      expect(data, contains(".eqOrNull('status', 'approved')"));
      expect(data, isNot(contains('somOK')));
      expect(widget, isNot(contains('somOK')));
    });

    test('no force-unwrap of driverOK / kartOK', () {
      expect(widget, isNot(contains('driverOK!')));
      expect(widget, isNot(contains('kartOK!')));
    });

    test('no per-card queries left in the widget', () {
      expect(widget, isNot(contains('querySingleRow')));
    });
  });

  group('hasSelectedRace (WS2)', () {
    test('nothing usable ticked -> false', () {
      expect(hasSelectedRace(null), isFalse);
      expect(hasSelectedRace(const []), isFalse);
      expect(hasSelectedRace(const ['', '  ']), isFalse);
    });

    test('at least one id -> true', () {
      expect(hasSelectedRace(const ['r1']), isTrue);
      expect(hasSelectedRace(const ['', ' r2 ']), isTrue);
    });
  });

  group('compact list layout (2026-11-30)', () {
    final widget = File(
            'lib/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/with_a_drop_page_widget.dart')
        .readAsStringSync();

    test('filter labels: ALL shown by name, value unchanged', () {
      expect(hubFilterLabels(['ALL', 'Team A'], kAllTeamsLabel),
          ['All teams', 'Team A']);
      expect(hubFilterLabels(['ALL'], kAllCategoriesLabel), ['All categories']);
      expect(hubFilterLabels(const [], kAllTeamsLabel), isEmpty);
    });

    test('team filter: each team once, no blanks, A-Z', () {
      expect(hubTeamNames(['Team B', 'team a', 'Team B', '', ' ']),
          ['team a', 'Team B']);
      expect(hubTeamNames(const []), isEmpty);
    });

    test('team filter: no championship → no teams, no query', () async {
      for (final id in [null, '', ' ']) {
        expect(await loadHubTeams(id), isEmpty, reason: 'id "$id"');
      }
    });

    test('entry count line', () {
      expect(entryCountLabel(null), 'Entries: -');
      expect(entryCountLabel(0), '0 entries');
      expect(entryCountLabel(1), '1 entry');
      expect(entryCountLabel(41), '41 entries');
    });

    test('downloads moved from a card row into the header menu', () {
      expect(widget, isNot(contains("'Download Xls")));
      expect(widget, isNot(contains("'Download PDF")));
      expect(widget, contains('_sheetMenu(driverListItem)'));
      expect(widget, contains('actions.generateScrutinySheetPdf(id)'));
      expect(widget, contains('actions.generateScrutinySheetExcel(id)'));
      // Still one sheet at a time.
      expect(widget, contains('_runSheet('));
    });

    test('filters pinned above the list, one ListView (no shrinkWrap)', () {
      final body = widget.substring(widget.indexOf('body: Column('));
      expect(body.indexOf('_filterBar(context)'),
          lessThan(body.indexOf('PullToRefresh(')));
      expect(widget, isNot(contains('shrinkWrap: true')));
      expect(widget, contains('BackButtonOverrider'));
      // Header row flexes (no fixed 0.4 * width name box / Spacer): fits 360 px.
      expect(widget, isNot(contains('width * 0.4')));
      expect(widget, isNot(contains('const Spacer()')));
    });

    test('filters keep the same values (ALL = no filter)', () {
      expect(widget, contains("_model.psSelectedTeam = null"));
      expect(widget, contains("_model.psCategory = null"));
      // Status: OK / In Progress / Pending since 2026-12-19; 'ALL' → null
      // via hubStatusFromFilterValue (tested below).
      expect(widget, contains("hubStatusFromFilterValue(val)"));
      expect(widget, contains("options: kHubStatusFilterValues"));
    });
  });

  group('In Progress status (user 2026-12-19)', () {
    test('card badge: OK needs both checks; else started -> In Progress', () {
      expect(hubCardStatus(driverOK: true, kartOK: true, started: true),
          HubScrutinyStatus.ok);
      expect(hubCardStatus(driverOK: true, kartOK: true, started: false),
          HubScrutinyStatus.ok);
      expect(hubCardStatus(driverOK: false, kartOK: true, started: true),
          HubScrutinyStatus.inProgress);
      expect(hubCardStatus(driverOK: null, kartOK: null, started: true),
          HubScrutinyStatus.inProgress);
      expect(hubCardStatus(driverOK: null, kartOK: false, started: false),
          HubScrutinyStatus.pending);
    });

    test('entry status: OK flag wins; else started -> In Progress', () {
      expect(hubEntryStatus(isScrutineerOK: true, started: false),
          HubScrutinyStatus.ok);
      expect(hubEntryStatus(isScrutineerOK: true, started: true),
          HubScrutinyStatus.ok);
      expect(hubEntryStatus(isScrutineerOK: false, started: true),
          HubScrutinyStatus.inProgress);
      expect(hubEntryStatus(isScrutineerOK: null, started: false),
          HubScrutinyStatus.pending);
    });

    test('counts list every status, 0 when none', () {
      expect(hubStatusCounts(const []), {
        HubScrutinyStatus.ok: 0,
        HubScrutinyStatus.inProgress: 0,
        HubScrutinyStatus.pending: 0,
      });
      expect(
          hubStatusCounts(const [
            HubScrutinyStatus.ok,
            HubScrutinyStatus.pending,
            HubScrutinyStatus.ok,
          ]),
          {
            HubScrutinyStatus.ok: 2,
            HubScrutinyStatus.inProgress: 0,
            HubScrutinyStatus.pending: 1,
          });
    });

    test('search by entry number or driver name', () {
      bool m(String q, int? n, String name) =>
          hubMatchesSearch(q, entryNumber: n, driverName: name);
      expect(m('', 7, 'Driver A'), isTrue);
      expect(m('  ', null, kHubMissingText), isTrue);
      expect(m('12', 12, 'Driver A'), isTrue);
      expect(m('#12', 12, 'Driver A'), isTrue);
      expect(m('1', 21, 'Driver A'), isTrue);
      expect(m('13', 12, 'Driver A'), isFalse);
      expect(m('driv', 12, 'Driver A'), isTrue);
      expect(m('DRIVER a', 12, 'Driver A'), isTrue);
      expect(m('xyz', 12, 'Driver A'), isFalse);
      expect(m('-', 12, kHubMissingText), isFalse);
    });

    test('dropdown values and labels line up', () {
      expect(kHubStatusFilterValues.length, kHubStatusFilterLabels.length);
      expect(kHubStatusFilterLabels,
          [kAnyStatusLabel, 'OK', 'In Progress', 'Pending']);
      expect(hubStatusFromFilterValue('ALL'), isNull);
      expect(hubStatusFromFilterValue(null), isNull);
      expect(hubStatusFromFilterValue('OK'), HubScrutinyStatus.ok);
      expect(hubStatusFromFilterValue('IN_PROGRESS'),
          HubScrutinyStatus.inProgress);
      expect(hubStatusFromFilterValue('PENDING'), HubScrutinyStatus.pending);
    });

    test('card details carry started from the save-time lookup', () {
      final details = buildHubCardDetails(
        entries: const [
          (registrationId: 'r1', driverId: null),
          (registrationId: 'r2', driverId: null),
        ],
        driverNameById: const {},
        driverRemarksByRegistrationId: const {},
        vehicleRemarksByRegistrationId: const {},
        startedRegistrationIds: const {'r2'},
      );
      expect(details['r1']!.started, isFalse);
      expect(details['r2']!.started, isTrue);
      expect(HubCardDetails.missing.started, isFalse);
    });
  });
}
