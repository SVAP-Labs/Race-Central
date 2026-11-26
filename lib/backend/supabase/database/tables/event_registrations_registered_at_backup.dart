import '../database.dart';

class EventRegistrationsRegisteredAtBackupTable
    extends SupabaseTable<EventRegistrationsRegisteredAtBackupRow> {
  @override
  String get tableName => 'event_registrations_registered_at_backup';

  @override
  EventRegistrationsRegisteredAtBackupRow createRow(
          Map<String, dynamic> data) =>
      EventRegistrationsRegisteredAtBackupRow(data);
}

class EventRegistrationsRegisteredAtBackupRow extends SupabaseDataRow {
  EventRegistrationsRegisteredAtBackupRow(Map<String, dynamic> data)
      : super(data);

  @override
  SupabaseTable get table => EventRegistrationsRegisteredAtBackupTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  DateTime? get registeredAt => getField<DateTime>('registered_at');
  set registeredAt(DateTime? value) =>
      setField<DateTime>('registered_at', value);

  DateTime? get approvedAt => getField<DateTime>('approved_at');
  set approvedAt(DateTime? value) => setField<DateTime>('approved_at', value);

  DateTime? get backedUpAt => getField<DateTime>('backed_up_at');
  set backedUpAt(DateTime? value) => setField<DateTime>('backed_up_at', value);
}
