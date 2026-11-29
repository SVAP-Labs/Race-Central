// Shared entry-form helpers (IAME + JK, PG-JK 2026-11-29). Pure functions; no
// backend.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart'
    as iame;
import 'package:race_central/pages/user_pages/jk_pages/jk_form_helpers.dart';
import 'package:race_central/pages/user_pages/registration_form_helpers.dart';

void main() {
  group('registrationFormLocked', () {
    test('only pending_submission is editable; no row is locked', () {
      expect(registrationFormLocked('pending_submission'), isFalse);
      for (final s in ['submitted', 'approved', 'rejected', '', null]) {
        expect(registrationFormLocked(s), isTrue, reason: '$s');
      }
    });
    test('IAME forwards to the same rule', () {
      for (final s in ['pending_submission', 'submitted', null, ' x']) {
        expect(iame.iameFormLocked(s), registrationFormLocked(s),
            reason: '$s');
      }
    });
  });

  group('registrationFormRefused (J7)', () {
    test('approved and rejected are refused', () {
      expect(registrationFormRefused('approved'), isTrue);
      expect(registrationFormRefused('rejected'), isTrue);
    });
    test('everything else opens (pending, submitted, no row)', () {
      for (final s in ['pending_submission', 'submitted', '', null]) {
        expect(registrationFormRefused(s), isFalse, reason: '$s');
      }
    });
    test('exact match, no case folding', () {
      expect(registrationFormRefused('Approved'), isFalse);
    });
  });

  group('hasMatchId (J1)', () {
    test('null, empty and blank ids are not safe to match on', () {
      for (final id in [null, '', '   ']) {
        expect(hasMatchId(id), isFalse, reason: '"$id"');
      }
    });
    test('a real id is', () {
      expect(hasMatchId('3f2c-uuid'), isTrue);
    });
  });

  group('lockedNumberOptions', () {
    test('same rules as iameLockedNumberOptions', () {
      final options = ['5', '6'];
      expect(identical(lockedNumberOptions(options, '5'), options), isTrue);
      expect(lockedNumberOptions(options, '7'), ['5', '6', '7']);
      expect(lockedNumberOptions(options, '-'), ['5', '6']);
      expect(lockedNumberOptions(options, '0'), ['5', '6']);
      expect(lockedNumberOptions(options, null), ['5', '6']);
    });
  });

  group('jsonStringList (C2)', () {
    test('list → strings, nulls dropped', () {
      expect(jsonStringList([1, '2', null, 3.5]), ['1', '2', '3.5']);
    });
    test('non-list (null, map, string) → empty, no crash', () {
      expect(jsonStringList(null), isEmpty);
      expect(jsonStringList({'a': 1}), isEmpty);
      expect(jsonStringList('error'), isEmpty);
    });
  });

  group('normalizeControllerCase (J10)', () {
    test('characters → UPPER, words → Title, null is a no-op', () {
      final caps = TextEditingController(text: 'chennai');
      final words = TextEditingController(text: 'anna nagar');
      normalizeControllerCase(caps, TextCapitalization.characters);
      normalizeControllerCase(words, TextCapitalization.words);
      normalizeControllerCase(null, TextCapitalization.words);
      expect(caps.text, 'CHENNAI');
      expect(words.text, 'Anna Nagar');
    });
    test('unchanged text keeps the controller value untouched', () {
      final c = TextEditingController(text: 'ABC');
      var notified = 0;
      c.addListener(() => notified++);
      normalizeControllerCase(c, TextCapitalization.characters);
      expect(notified, 0);
    });
  });

  group('JK team rules (C3)', () {
    test('one-make categories have no team; all others need one', () {
      expect(jkNeedsTeam('onemake_4w'), isFalse);
      expect(jkNeedsTeam('onemake_2w'), isFalse);
      for (final t in ['f4', 'touring', null, '']) {
        expect(jkNeedsTeam(t), isTrue, reason: '$t');
      }
    });
    test("the 'Team Name' placeholder and empty values are no team", () {
      for (final v in [null, '', '  ', 'Team Name']) {
        expect(jkChosenTeamName(v), isNull, reason: '$v');
      }
      expect(jkChosenTeamName('Momentum Motorsport'), 'Momentum Motorsport');
    });
    test('saved team name maps back to the dropdown id', () {
      const teams = {'id-1': 'Alpha Racing', 'id-2': 'Beta Racing'};
      expect(jkTeamIdForName(teams, 'Beta Racing'), 'id-2');
      expect(jkTeamIdForName(teams, 'Gone Racing'), isNull);
      expect(jkTeamIdForName(teams, 'Team Name'), isNull);
      expect(jkTeamIdForName(teams, null), isNull);
    });
  });

  group('jkNumberOptionValue (C5)', () {
    test("unchosen → '-', chosen kept as is", () {
      expect(jkNumberOptionValue(null), '-');
      expect(jkNumberOptionValue(''), '-');
      expect(jkNumberOptionValue('-'), '-');
      expect(jkNumberOptionValue('27'), '27');
    });
  });

  // JK prefills (C4, qa-reviewer 2026-11-29): emergency phone, team manager
  // phone from the row and from a picked team all go through splitStoredPhone.
  // The old code used split('-').first/.last with '+91' / '-' defaults.
  group('splitStoredPhone on JK stored values (C4)', () {
    test("old empty markers ('-', '+91-') give +91 and no number", () {
      expect(splitStoredPhone('-'), (code: '+91', number: ''));
      expect(splitStoredPhone('+91-'), (code: '+91', number: ''));
    });

    test('number containing dashes keeps everything after the first dash',
        () {
      // Old split('-').last would have kept only '0100'.
      expect(splitStoredPhone('+44-20-7946-0100'),
          (code: '+44', number: '20-7946-0100'));
    });

    test('team without a manager mobile gives an empty number', () {
      // The team picker only overwrites the code field when a number exists.
      expect(splitStoredPhone(null).number, isEmpty);
    });
  });

  group('JK team name edge cases (C3)', () {
    test('blank stored name is no team', () {
      expect(jkChosenTeamName('   '), isNull);
      expect(jkTeamIdForName({'t1': 'Team Name'}, 'Team Name'), isNull);
    });

    test('a team that is no longer offered maps to no dropdown value', () {
      expect(jkTeamIdForName({'t1': 'Alpha'}, 'Beta'), isNull);
      expect(jkTeamIdForName(const {}, 'Alpha'), isNull);
    });
  });

  group('eventAccent / onAccent', () {
    Future<Color> accent(WidgetTester t, String? css) async {
      late Color result;
      await t.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          result = eventAccent(context, css);
          return const SizedBox();
        }),
      ));
      return result;
    }

    testWidgets('valid css colours are parsed', (t) async {
      expect(await accent(t, '#ffed00'), const Color(0xFFFFED00));
      expect(await accent(t, '#D4B91F'), const Color(0xFFD4B91F));
    });

    testWidgets('null, empty or invalid fall back to the same colour',
        (t) async {
      final fallback = await accent(t, null);
      expect(await accent(t, ''), fallback);
      expect(await accent(t, '  '), fallback);
      expect(await accent(t, 'not-a-colour'), fallback);
    });

    test('onAccent: dark text on light fills, white on dark fills', () {
      expect(onAccent(const Color(0xFFFFED00)), Colors.black);
      expect(onAccent(const Color(0xFFD4B91F)), Colors.black);
      expect(onAccent(const Color(0xFFFFD700)), Colors.black);
      expect(onAccent(const Color(0xFF0A47A2)), Colors.white);
      expect(onAccent(const Color(0xFFD50000)), Colors.white);
    });
  });
}
