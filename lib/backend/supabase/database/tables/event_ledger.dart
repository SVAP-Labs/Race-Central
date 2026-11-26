import '../database.dart';

class EventLedgerTable extends SupabaseTable<EventLedgerRow> {
  @override
  String get tableName => 'event_ledger';

  @override
  EventLedgerRow createRow(Map<String, dynamic> data) => EventLedgerRow(data);
}

class EventLedgerRow extends SupabaseDataRow {
  EventLedgerRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => EventLedgerTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  String get eventId => getField<String>('event_id')!;
  set eventId(String value) => setField<String>('event_id', value);

  String get kind => getField<String>('kind')!;
  set kind(String value) => setField<String>('kind', value);

  DateTime? get entryDate => getField<DateTime>('entry_date');
  set entryDate(DateTime? value) => setField<DateTime>('entry_date', value);

  String get head => getField<String>('head')!;
  set head(String value) => setField<String>('head', value);

  String? get description => getField<String>('description');
  set description(String? value) => setField<String>('description', value);

  String? get party => getField<String>('party');
  set party(String? value) => setField<String>('party', value);

  double get amount => getField<double>('amount')!;
  set amount(double value) => setField<double>('amount', value);

  String? get mode => getField<String>('mode');
  set mode(String? value) => setField<String>('mode', value);

  String? get referenceField => getField<String>('reference');
  set referenceField(String? value) => setField<String>('reference', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);

  String? get createdByName => getField<String>('created_by_name');
  set createdByName(String? value) =>
      setField<String>('created_by_name', value);

  DateTime? get updatedAt => getField<DateTime>('updated_at');
  set updatedAt(DateTime? value) => setField<DateTime>('updated_at', value);

  String? get updatedByName => getField<String>('updated_by_name');
  set updatedByName(String? value) =>
      setField<String>('updated_by_name', value);
}
