// Unit tests for lib/backend/schema/enums/enums.dart.
// Enum names are persisted (Firestore users.role) — the misspelling
// "Scruitneer" is intentional and must not change.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';

void main() {
  test('UserRole values and persisted names are stable', () {
    expect(UserRole.values.map((e) => e.serialize()).toList(), [
      'Driver',
      'Scruitneer',
      'Organiser',
      'Organiser_Office',
      'Sporting',
    ]);
  });

  test('KSKartingCategory values are stable', () {
    expect(KSKartingCategory.values.map((e) => e.serialize()).toList(),
        ['Micro', 'Mini', 'Junior', 'Senior']);
  });

  test('deserializeEnum round-trips every value', () {
    for (final r in UserRole.values) {
      expect(deserializeEnum<UserRole>(r.serialize()), r);
    }
    for (final c in KSKartingCategory.values) {
      expect(deserializeEnum<KSKartingCategory>(c.serialize()), c);
    }
  });

  test('deserializeEnum is case-sensitive and exact', () {
    expect(deserializeEnum<UserRole>('driver'), isNull);
    expect(deserializeEnum<UserRole>('Scrutineer'), isNull);
    expect(deserializeEnum<UserRole>(' Driver'), isNull);
    expect(deserializeEnum<UserRole>(''), isNull);
    expect(deserializeEnum<UserRole>(null), isNull);
  });

  test('deserializeEnum for an unsupported type -> null', () {
    expect(deserializeEnum<String>('Driver'), isNull);
  });

  test('Iterable.deserialize finds by name', () {
    expect(UserRole.values.deserialize('Sporting'), UserRole.Sporting);
    expect(UserRole.values.deserialize('nope'), isNull);
  });
}
