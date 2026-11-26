// Unit tests for lib/flutter_flow/nav/serialization_util.dart.
//
// Route params in nav.dart are String (most), bool and DateTime; structs use
// int/double; Enum/DataStruct/SupabaseRow are used by the FF runtime. All
// round-trips here are pure (no Firestore DocumentReference cases).

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/backend/schema/structs/index.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/flutter_flow/nav/serialization_util.dart';
import 'package:race_central/flutter_flow/place.dart';
import 'package:race_central/flutter_flow/uploaded_file.dart';

T? roundTrip<T>(T? value, ParamType type) =>
    deserializeParam<T>(serializeParam(value, type), type, false) as T?;

void main() {
  group('null handling', () {
    test('serializeParam(null) is null for every type', () {
      for (final t in ParamType.values) {
        expect(serializeParam(null, t), isNull, reason: t.name);
      }
    });

    test('deserializeParam(null) is null for every type', () {
      for (final t in ParamType.values) {
        expect(deserializeParam(null, t, false), isNull, reason: t.name);
      }
    });
  });

  group('String', () {
    test('passes through unchanged', () {
      expect(serializeParam('abc-123', ParamType.String), 'abc-123');
      expect(deserializeParam('abc-123', ParamType.String, false), 'abc-123');
    });

    test('round-trips empty, unicode and delimiter characters', () {
      for (final s in ['', 'Ünïcødé ✓', 'a|b,c', '{"json":true}', ' ']) {
        expect(roundTrip<String>(s, ParamType.String), s, reason: s);
      }
    });

    test('non-String value under ParamType.String fails to serialize', () {
      // `data = param` with an int throws a TypeError, caught -> null.
      expect(serializeParam(5, ParamType.String), isNull);
    });
  });

  group('bool', () {
    test('serializes to "true"/"false"', () {
      expect(serializeParam(true, ParamType.bool), 'true');
      expect(serializeParam(false, ParamType.bool), 'false');
    });

    test('round-trips', () {
      expect(roundTrip<bool>(true, ParamType.bool), isTrue);
      expect(roundTrip<bool>(false, ParamType.bool), isFalse);
    });

    test('anything other than exactly "true" deserializes to false', () {
      for (final s in ['false', 'TRUE', 'True', '1', '', 'yes']) {
        expect(deserializeParam(s, ParamType.bool, false), isFalse, reason: s);
      }
    });
  });

  group('DateTime', () {
    test('local time encodes with "l" prefix + epoch ms', () {
      final d = DateTime(2026, 3, 14, 9, 26, 53, 589);
      expect(serializeParam(d, ParamType.DateTime),
          'l${d.millisecondsSinceEpoch}');
    });

    test('UTC time encodes with "u" prefix', () {
      final d = DateTime.utc(2026, 3, 14, 9, 26);
      expect(serializeParam(d, ParamType.DateTime),
          'u${d.millisecondsSinceEpoch}');
    });

    test('local round-trip keeps value and isUtc=false', () {
      final d = DateTime(2026, 12, 31, 23, 59, 59, 999);
      final r = roundTrip<DateTime>(d, ParamType.DateTime)!;
      expect(r, d);
      expect(r.isUtc, isFalse);
    });

    test('UTC round-trip keeps value and isUtc=true', () {
      final d = DateTime.utc(2024, 2, 29, 12);
      final r = roundTrip<DateTime>(d, ParamType.DateTime)!;
      expect(r, d);
      expect(r.isUtc, isTrue);
    });

    test('microseconds are dropped (ms precision)', () {
      final d = DateTime(2026, 1, 1, 0, 0, 0, 0, 750);
      final r = roundTrip<DateTime>(d, ParamType.DateTime)!;
      expect(r, DateTime(2026, 1, 1));
    });

    test('epoch and pre-epoch dates round-trip', () {
      final epoch = DateTime.utc(1970);
      expect(roundTrip<DateTime>(epoch, ParamType.DateTime), epoch);
      final old = DateTime.utc(1965, 5, 1);
      expect(roundTrip<DateTime>(old, ParamType.DateTime), old);
    });

    test('un-prefixed millis parse as local time', () {
      final r = dateTimeFromString('0')!;
      expect(r.isUtc, isFalse);
      expect(r.millisecondsSinceEpoch, 0);
    });

    test('garbage / empty -> null', () {
      expect(dateTimeFromString(''), isNull);
      expect(dateTimeFromString(null), isNull);
      expect(deserializeParam('x123', ParamType.DateTime, false), isNull);
      expect(deserializeParam('2026-01-01', ParamType.DateTime, false),
          isNull);
    });
  });

  group('DateTimeRange', () {
    test('round-trips', () {
      final r = DateTimeRange(
        start: DateTime.utc(2026, 1, 1),
        end: DateTime(2026, 1, 3, 18),
      );
      final back = roundTrip<DateTimeRange>(r, ParamType.DateTimeRange)!;
      expect(back.start, r.start);
      expect(back.end, r.end);
      expect(back.start.isUtc, isTrue);
      expect(back.end.isUtc, isFalse);
    });

    test('malformed -> null', () {
      expect(dateTimeRangeFromString('l1'), isNull);
      expect(dateTimeRangeFromString('l1|x'), isNull);
      expect(dateTimeRangeFromString('l1|l2|l3'), isNull);
    });
  });

  group('int / double', () {
    test('int round-trips, incl. negative and zero', () {
      for (final i in [0, -7, 42, 9007199254740991]) {
        expect(roundTrip<int>(i, ParamType.int), i);
      }
    });

    test('int deserialize of non-int -> null', () {
      expect(deserializeParam('1.5', ParamType.int, false), isNull);
      expect(deserializeParam('abc', ParamType.int, false), isNull);
    });

    test('double round-trips', () {
      for (final d in [0.0, -1.25, 535.0, 1758.62]) {
        expect(roundTrip<double>(d, ParamType.double), d);
      }
    });

    test('double deserialize accepts int text', () {
      expect(deserializeParam('840', ParamType.double, false), 840.0);
    });
  });

  group('JSON', () {
    test('map/list round-trip', () {
      final v = {
        'a': 1,
        'b': [true, null, 'x'],
        'c': {'d': 2.5},
      };
      expect(roundTrip<dynamic>(v, ParamType.JSON), v);
    });

    test('invalid JSON text -> null', () {
      expect(deserializeParam('{bad', ParamType.JSON, false), isNull);
    });
  });

  group('LatLng / Color / FFPlace / FFUploadedFile', () {
    test('LatLng round-trip', () {
      const ll = LatLng(12.9716, 77.5946);
      expect(roundTrip<LatLng>(ll, ParamType.LatLng), ll);
    });

    test('LatLng malformed -> null', () {
      expect(latLngFromString('1.0'), isNull);
      expect(latLngFromString(null), isNull);
      // double.parse throws, caught by deserializeParam -> null.
      expect(deserializeParam('a,b', ParamType.LatLng, false), isNull);
    });

    test('Color round-trip', () {
      const c = Color(0xFF1A2B3C);
      final back = roundTrip<Color>(c, ParamType.Color)!;
      expect(back.toARGB32(), c.toARGB32());
    });

    test('FFPlace round-trip', () {
      const p = FFPlace(
        latLng: LatLng(1.5, -2.5),
        name: 'Track',
        address: 'Main Rd',
        city: 'Coimbatore',
        state: 'TN',
        country: 'IN',
        zipCode: '641001',
      );
      final back = roundTrip<FFPlace>(p, ParamType.FFPlace)!;
      expect(back.latLng, p.latLng);
      expect(
        [back.name, back.address, back.city, back.state, back.country,
            back.zipCode],
        [p.name, p.address, p.city, p.state, p.country, p.zipCode],
      );
    });

    test('FFUploadedFile round-trip', () {
      final f = FFUploadedFile(
        name: 'sheet.pdf',
        bytes: Uint8List.fromList([1, 2, 3, 255]),
        height: 10.5,
        width: 20.0,
        blurHash: 'LEHV6n',
        originalFilename: 'orig.pdf',
      );
      final back = roundTrip<FFUploadedFile>(f, ParamType.FFUploadedFile)!;
      expect(back.name, f.name);
      expect(back.bytes, f.bytes);
      expect(back.height, f.height);
      expect(back.width, f.width);
      expect(back.blurHash, f.blurHash);
      expect(back.originalFilename, f.originalFilename);
    });
  });

  group('Enum', () {
    test('UserRole round-trips by name (incl. persisted "Scruitneer")', () {
      for (final r in UserRole.values) {
        expect(serializeParam(r, ParamType.Enum), r.name);
        expect(roundTrip<UserRole>(r, ParamType.Enum), r);
      }
      expect(serializeParam(UserRole.Scruitneer, ParamType.Enum),
          'Scruitneer');
    });

    test('KSKartingCategory round-trips', () {
      for (final c in KSKartingCategory.values) {
        expect(roundTrip<KSKartingCategory>(c, ParamType.Enum), c);
      }
    });

    test('unknown enum name -> null', () {
      expect(deserializeParam<UserRole>('Scrutineer', ParamType.Enum, false),
          isNull);
    });

    test('non-enum value under ParamType.Enum -> null', () {
      expect(serializeParam('Driver', ParamType.Enum), isNull);
    });
  });

  group('DataStruct', () {
    test('struct serializes and rebuilds via structBuilder', () {
      final s = VehicleHomologationStruct(
          homologationNo: 'H-1', cc: 1598, minWt: 1030.97);
      final str = serializeParam(s, ParamType.DataStruct)!;
      final back = deserializeParam<VehicleHomologationStruct>(
        str,
        ParamType.DataStruct,
        false,
        structBuilder: VehicleHomologationStruct.fromSerializableMap,
      );
      expect(back, s);
    });

    test('no structBuilder -> null', () {
      final s = VehicleHomologationStruct(homologationNo: 'H-1');
      final str = serializeParam(s, ParamType.DataStruct)!;
      expect(deserializeParam(str, ParamType.DataStruct, false), isNull);
    });
  });

  group('SupabaseRow', () {
    test('row data round-trips into the typed row class', () {
      final row = KsKartingChecksDataRow({
        'sealing_id': 's1',
        'item_code': 'T.1.1',
        'boolean_value': true,
      });
      final str = serializeParam(row, ParamType.SupabaseRow)!;
      final back = deserializeParam<KsKartingChecksDataRow>(
          str, ParamType.SupabaseRow, false);
      expect(back, isA<KsKartingChecksDataRow>());
      expect(back, row);
    });

    test('unknown row type -> null', () {
      expect(deserializeParam<String>('{}', ParamType.SupabaseRow, false),
          isNull);
    });
  });

  group('lists', () {
    test('String list round-trip', () {
      final s = serializeParam(['a', 'b', ''], ParamType.String, isList: true);
      expect(deserializeParam<String>(s, ParamType.String, true),
          ['a', 'b', '']);
    });

    test('DateTime list round-trip', () {
      final ds = [DateTime.utc(2026), DateTime(2026, 6, 1)];
      final s = serializeParam(ds, ParamType.DateTime, isList: true);
      expect(deserializeParam<DateTime>(s, ParamType.DateTime, true), ds);
    });

    test('bool list round-trip', () {
      final s = serializeParam([true, false], ParamType.bool, isList: true);
      expect(deserializeParam<bool>(s, ParamType.bool, true), [true, false]);
    });

    test('null items are dropped when serializing', () {
      expect(serializeParam(['a', null, 'b'], ParamType.String, isList: true),
          '["a","b"]');
    });

    test('empty list deserializes to null, not []', () {
      final s = serializeParam(<String>[], ParamType.String, isList: true);
      expect(s, '[]');
      expect(deserializeParam<String>(s, ParamType.String, true), isNull);
    });

    test('unparsable items are dropped on deserialize', () {
      expect(
          deserializeParam<int>('["1","x","3"]', ParamType.int, true), [1, 3]);
    });

    test('non-list JSON -> null', () {
      expect(deserializeParam<String>('"a"', ParamType.String, true), isNull);
      expect(deserializeParam<String>('not json', ParamType.String, true),
          isNull);
    });
  });
}
