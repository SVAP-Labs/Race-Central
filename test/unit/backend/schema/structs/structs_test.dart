// Unit tests for lib/backend/schema/structs/*.dart (Firestore data structs).
// Covers fromMap/toMap, toSerializableMap/fromSerializableMap and serialize()
// round-trips, defaults for missing fields, maybeFromMap and equality.
// The stored Firestore keys (incl. odd ones like 'Nationality', 'AIM',
// 'number_of_races_particpated', 'emergency_address_Lane') are pinned because
// existing documents use them.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/structs/index.dart';

void main() {
  group('SessionTimeTableStruct', () {
    final map = {
      'order_index': 3,
      'startTime': '09:00',
      'endTime': '09:20',
      'sessionDetail': 'Qualifying',
      'id': 'q1',
    };

    test('fromMap -> toMap round-trip keeps keys', () {
      expect(SessionTimeTableStruct.fromMap(map).toMap(), map);
    });

    test('order_index stored as a whole double is read as int', () {
      final s = SessionTimeTableStruct.fromMap({'order_index': 4.0});
      expect(s.orderIndex, 4);
      expect(s.toMap()['order_index'], isA<int>());
    });

    test('missing fields: defaults and has*() false, toMap omits nulls', () {
      final s = SessionTimeTableStruct.fromMap({});
      expect(s.orderIndex, 0);
      expect(s.startTime, '');
      expect(s.hasOrderIndex(), isFalse);
      expect(s.hasStartTime(), isFalse);
      expect(s.toMap(), isEmpty);
    });

    test('serialize -> fromSerializableMap round-trip', () {
      final s = SessionTimeTableStruct.fromMap(map);
      final back = SessionTimeTableStruct.fromSerializableMap(
          jsonDecode(s.serialize()) as Map<String, dynamic>);
      expect(back, s);
      expect(back.hashCode, s.hashCode);
    });

    test('incrementOrderIndex', () {
      final s = SessionTimeTableStruct()..incrementOrderIndex(2);
      expect(s.orderIndex, 2);
    });

    test('maybeFromMap', () {
      expect(SessionTimeTableStruct.maybeFromMap('x'), isNull);
      expect(SessionTimeTableStruct.maybeFromMap(null), isNull);
      expect(SessionTimeTableStruct.maybeFromMap(<dynamic, dynamic>{'id': 'a'})
          ?.id, 'a');
    });

    test('equality uses defaults (null == empty string)', () {
      expect(SessionTimeTableStruct(id: ''), SessionTimeTableStruct());
      expect(SessionTimeTableStruct(id: 'a') == SessionTimeTableStruct(id: 'b'),
          isFalse);
    });
  });

  group('VehicleHomologationStruct', () {
    test('fromMap converts int cc/minWt to double', () {
      final s = VehicleHomologationStruct.fromMap(
          {'homologationNo': 'H1', 'cc': 1598, 'minWt': 1030});
      expect(s.cc, 1598.0);
      expect(s.minWt, 1030.0);
      expect(s.toMap(), {'homologationNo': 'H1', 'cc': 1598.0, 'minWt': 1030.0});
    });

    test('defaults', () {
      final s = VehicleHomologationStruct();
      expect(s.homologationNo, '');
      expect(s.cc, 0.0);
      expect(s.minWt, 0.0);
      expect(s.toMap(), isEmpty);
    });

    test('serialize round-trip', () {
      final s = VehicleHomologationStruct(
          homologationNo: 'H-9', cc: 1197.5, minWt: 772.58);
      final back = VehicleHomologationStruct.fromSerializableMap(
          jsonDecode(s.serialize()) as Map<String, dynamic>);
      expect(back, s);
    });

    test('increment helpers', () {
      final s = VehicleHomologationStruct()
        ..incrementCc(10)
        ..incrementMinWt(2.5);
      expect(s.cc, 10.0);
      expect(s.minWt, 2.5);
    });
  });

  group('UserAddressStruct', () {
    final map = {
      'Address_Lane': '12 Pit Lane',
      'Street_Lane': 'Grid St',
      'city': 'Chennai',
      'State': 'TN',
      'pincode': '600001',
      'country': 'India',
    };

    test('fromMap -> toMap round-trip keeps stored keys', () {
      expect(UserAddressStruct.fromMap(map).toMap(), map);
    });

    test('getters', () {
      final s = UserAddressStruct.fromMap(map);
      expect(s.addressLane, '12 Pit Lane');
      expect(s.streetLane, 'Grid St');
      expect(s.city, 'Chennai');
      expect(s.state, 'TN');
      expect(s.pincode, '600001');
      expect(s.country, 'India');
    });

    test('serialize round-trip', () {
      final s = UserAddressStruct.fromMap(map);
      expect(
          UserAddressStruct.fromSerializableMap(
              jsonDecode(s.serialize()) as Map<String, dynamic>),
          s);
    });

    test('partial map keeps only present keys', () {
      expect(UserAddressStruct.fromMap({'city': 'Pune'}).toMap(),
          {'city': 'Pune'});
    });
  });

  group('UserEmergencyDetailsStruct', () {
    final map = {
      'emergency_name': 'A',
      'emergency_phone': '+910000000000',
      'relationship': 'Parent',
      'emergency_email': 'a@example.com',
      'emergency_address_Lane': 'L1',
      'emergency_streetlane': 'S1',
      'emergency_city': 'C',
      'emergency_state': 'S',
      'emergency_pincode': '000000',
      'emergency_country': 'IN',
    };

    test('fromMap -> toMap round-trip keeps stored keys', () {
      expect(UserEmergencyDetailsStruct.fromMap(map).toMap(), map);
    });

    test('serialize round-trip', () {
      final s = UserEmergencyDetailsStruct.fromMap(map);
      expect(
          UserEmergencyDetailsStruct.fromSerializableMap(
              jsonDecode(s.serialize()) as Map<String, dynamic>),
          s);
    });

    test('empty map -> empty toMap', () {
      expect(UserEmergencyDetailsStruct.fromMap({}).toMap(), isEmpty);
    });
  });

  group('UserDetailsProfileStruct', () {
    final map = {
      'Nationality': 'Indian',
      'facebook_handle': 'fb',
      'instagram_handle': 'ig',
      'racing_since': '2015',
      'number_of_races_particpated': '40',
      'no_of_podiums': '7',
      'hobby': 'karting',
      'motorsport_idol': 'Senna',
      'AIM': 'F1',
      'isNonVeg': true,
    };

    test('fromMap -> toMap round-trip keeps stored keys', () {
      expect(UserDetailsProfileStruct.fromMap(map).toMap(), map);
    });

    test('isNonVeg defaults to false; has*() reflects presence', () {
      final s = UserDetailsProfileStruct.fromMap({});
      expect(s.isNonVeg, isFalse);
      expect(s.hasIsNonVeg(), isFalse);
      expect(UserDetailsProfileStruct.fromMap({'isNonVeg': false})
          .hasIsNonVeg(), isTrue);
    });

    test('serialize round-trip incl. bool', () {
      for (final nonVeg in [true, false]) {
        final s = UserDetailsProfileStruct.fromMap({...map, 'isNonVeg': nonVeg});
        expect(
            UserDetailsProfileStruct.fromSerializableMap(
                jsonDecode(s.serialize()) as Map<String, dynamic>),
            s);
      }
    });
  });
}
