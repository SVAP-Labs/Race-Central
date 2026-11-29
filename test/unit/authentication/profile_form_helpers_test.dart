// PR1 (2026-11-29): Edit Profile / Create Profile title + DOB helpers.
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/authentication/profile_form_helpers.dart';

void main() {
  group('profileTitleInitial (E1)', () {
    test('keeps a stored option', () {
      expect(profileTitleInitial('Ms.'), 'Ms.');
      expect(profileTitleInitial('Mr.'), 'Mr.');
    });

    test('ignores surrounding spaces', () {
      expect(profileTitleInitial(' Ms. '), 'Ms.');
    });

    test('falls back to Mr. when empty or unknown', () {
      for (final v in [null, '', '   ', 'Dr.', 'ms.', 'Mrs.']) {
        expect(profileTitleInitial(v), 'Mr.', reason: 'value: $v');
      }
    });

    test('options are Mr. then Ms.', () {
      expect(kProfileTitleOptions, ['Mr.', 'Ms.']);
      expect(kProfileDefaultTitle, 'Mr.');
    });
  });

  group('dobAfterPicker (E2/C1)', () {
    final saved = DateTime(2005, 3, 14);

    test('cancel keeps the current DOB', () {
      expect(dobAfterPicker(picked: null, current: saved), saved);
    });

    test('cancel with no DOB stays null (never today)', () {
      expect(dobAfterPicker(picked: null, current: null), isNull);
    });

    test('a pick replaces the DOB, time dropped', () {
      expect(
        dobAfterPicker(picked: DateTime(2010, 7, 1, 13, 45), current: saved),
        DateTime(2010, 7, 1),
      );
    });
  });

  group('dobPickerInitialDate (E2/C1)', () {
    final first = DateTime(1900);
    final today = DateTime(2026, 11, 29, 18, 30);

    test('opens at the saved DOB', () {
      expect(
        dobPickerInitialDate(
            current: DateTime(2005, 3, 14, 9),
            today: today,
            firstDate: first,
            lastDate: today),
        DateTime(2005, 3, 14),
      );
    });

    test('opens at today when there is no DOB', () {
      expect(
        dobPickerInitialDate(
            current: null, today: today, firstDate: first, lastDate: today),
        DateTime(2026, 11, 29),
      );
    });

    test('clamps to firstDate / lastDate', () {
      expect(
        dobPickerInitialDate(
            current: DateTime(1850, 1, 1),
            today: today,
            firstDate: first,
            lastDate: today),
        DateTime(1900),
      );
      expect(
        dobPickerInitialDate(
            current: DateTime(2030, 1, 1),
            today: today,
            firstDate: first,
            lastDate: today),
        DateTime(2026, 11, 29),
      );
    });

    test('a DOB later today (time part) is still within range', () {
      expect(
        dobPickerInitialDate(
            current: DateTime(2026, 11, 29, 23, 59),
            today: today,
            firstDate: first,
            lastDate: today),
        DateTime(2026, 11, 29),
      );
    });
  });

  group('dobToSave (C1)', () {
    final stored = DateTime(2005, 3, 14);

    test('new pick wins', () {
      expect(dobToSave(picked: DateTime(2010, 1, 2), stored: stored),
          DateTime(2010, 1, 2));
    });

    test('no pick keeps the stored DOB', () {
      expect(dobToSave(picked: null, stored: stored), stored);
    });

    test('nothing at all stays null', () {
      expect(dobToSave(picked: null, stored: null), isNull);
    });
  });
}
