import '../database.dart';

class CombinedGridsTable extends SupabaseTable<CombinedGridsRow> {
  @override
  String get tableName => 'combined_grids';

  @override
  CombinedGridsRow createRow(Map<String, dynamic> data) =>
      CombinedGridsRow(data);
}

class CombinedGridsRow extends SupabaseDataRow {
  CombinedGridsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => CombinedGridsTable();

  String? get id => getField<String>('id');
  set id(String? value) => setField<String>('id', value);

  String get eventId => getField<String>('event_id')!;
  set eventId(String value) => setField<String>('event_id', value);

  String get name => getField<String>('name')!;
  set name(String value) => setField<String>('name', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);

  List<String> get categories => getListField<String>('categories');
  set categories(List<String>? value) =>
      setListField<String>('categories', value);

  String? get parentCategory => getField<String>('parent_category');
  set parentCategory(String? value) =>
      setField<String>('parent_category', value);

  List<String> get childCategories => getListField<String>('child_categories');
  set childCategories(List<String>? value) =>
      setListField<String>('child_categories', value);

  bool? get childrenInParent => getField<bool>('children_in_parent');
  set childrenInParent(bool? value) =>
      setField<bool>('children_in_parent', value);
}
