import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'database.dart';

abstract class SupabaseDataRow {
  SupabaseDataRow(this.data);

  SupabaseTable get table;
  Map<String, dynamic> data;

  String get tableName => table.tableName;

  T? getField<T>(String fieldName, [T? defaultValue]) =>
      _supaDeserialize<T>(data[fieldName]) ?? defaultValue;
  void setField<T>(String fieldName, T? value) =>
      data[fieldName] = supaSerialize<T>(value);
  List<T> getListField<T>(String fieldName) =>
      _supaDeserializeList<T>(data[fieldName]) ?? [];
  void setListField<T>(String fieldName, List<T>? value) =>
      data[fieldName] = supaSerializeList<T>(value);

  @override
  String toString() => '''
Table: $tableName
Row Data: {${data.isNotEmpty ? '\n' : ''}${data.entries.map((e) => '  (${e.value.runtimeType}) "${e.key}": ${e.value},\n').join('')}}''';

  @override
  int get hashCode => Object.hash(
        tableName,
        Object.hashAllUnordered(
          data.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );

  @override
  bool operator ==(Object other) =>
      other is SupabaseDataRow && mapEquals(other.data, data);
}

dynamic supaSerialize<T>(T? value) {
  if (value == null) {
    return null;
  }

  switch (T) {
    case DateTime:
      return (value as DateTime).toIso8601String();
    case PostgresTime:
      return (value as PostgresTime).toIso8601String();
    case LatLng:
      final latLng = (value as LatLng);
      return {'lat': latLng.latitude, 'lng': latLng.longitude};
    default:
      return value;
  }
}

/// Serialises an instant for a `timestamptz` column: UTC ISO-8601 with 'Z',
/// so Postgres stores the real moment (B3, 2026-12-07).
///
/// Only for timestamptz columns. Wall-clock columns (`timestamp` without time
/// zone, `date`: dob, sealDate, event dates) must keep using
/// `supaSerialize<DateTime>`, which sends the local value without an offset.
String? supaSerializeInstant(DateTime? value) =>
    value?.toUtc().toIso8601String();

/// Serialises a DATE-ONLY pick (no time of day) for a `timestamptz` column as
/// UTC midnight of the calendar day the user sees, e.g. picked 1 Dec (local
/// `DateTime(2026, 12, 1)`) -> '2026-12-01T00:00:00.000Z'. Any UTC reader
/// (organiser web app, exports, SQL `::date`) then shows the picked day
/// (B3 option 1, user decision 2026-12-07; used for event_registrations
/// `paid_at` / `tyre_PaymentTime`).
///
/// The day is taken from `value.toLocal()`, so a value read back from the DB
/// (deserialised to local, e.g. 05:30 IST) re-saves to the same string, and
/// old rows stored without an offset keep their day. Real instants
/// (registered_at, created_at) use [supaSerializeInstant].
String? supaSerializeDay(DateTime? value) {
  if (value == null) {
    return null;
  }
  final local = value.toLocal();
  return DateTime.utc(local.year, local.month, local.day).toIso8601String();
}

List? supaSerializeList<T>(List<T>? value) =>
    value?.map((v) => supaSerialize<T>(v)).toList();

T? _supaDeserialize<T>(dynamic value) {
  if (value == null) {
    return null;
  }

  switch (T) {
    case int:
      return (value as num).round() as T?;
    case double:
      return (value as num).toDouble() as T?;
    case DateTime:
      return DateTime.tryParse(value as String)?.toLocal() as T?;
    case PostgresTime:
      return PostgresTime.tryParse(value as String) as T?;
    case LatLng:
      final latLng = value is Map ? value : json.decode(value) as Map;
      final lat = latLng['lat'] ?? latLng['latitude'];
      final lng = latLng['lng'] ?? latLng['longitude'];
      return lat is num && lng is num
          ? LatLng(lat.toDouble(), lng.toDouble()) as T?
          : null;
    default:
      return value as T;
  }
}

List<T>? _supaDeserializeList<T>(dynamic value) => value is List
    ? value
        .map((v) => _supaDeserialize<T>(v))
        .where((v) => v != null)
        .map((v) => v as T)
        .toList()
    : null;
