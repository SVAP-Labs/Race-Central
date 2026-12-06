/// Min Weight column of the weighment sheet (WS4, user decision 2026-12-06).
///
/// Generic rule, never by category name:
/// 1. `event_categories.min_weight` entered (> 0) → printed for every entry of
///    that category;
/// 2. otherwise, only for category types whose vehicle-scrutiny form records
///    the minimum weight ([kMinWeightOnScrutinyFormTypes]), the entry's
///    `kart_scrutiny_check.exhaust_org_seal`;
/// 3. otherwise blank (written by hand).
/// Measured weights stay on paper — nothing here is ever saved.
library;

/// Category types whose vehicle-scrutiny form saves the vehicle's minimum
/// weight. The JK forms write it to `kart_scrutiny_check.exhaust_org_seal`
/// today (VC1 column misuse, see `.claude/memory/vc1-column-map.md`; the proper
/// column `minVehicleWeight` exists but is never written). When VC1 moves the
/// value, change the column read in `generate_weighment_sheet.dart`, not this
/// set. For karting `exhaust_org_seal` is the exhaust SEAL number and 2W forms
/// don't record a minimum weight — never add those types here.
const Set<String> kMinWeightOnScrutinyFormTypes = {
  'f4',
  'touring',
  'onemake_4w'
};

/// True when [categoryType] (trimmed, case-insensitive) is in
/// [kMinWeightOnScrutinyFormTypes]. Null/blank → false.
bool scrutinyFormRecordsMinWeight(String? categoryType) =>
    kMinWeightOnScrutinyFormTypes
        .contains((categoryType ?? '').trim().toLowerCase());

final RegExp _weightText = RegExp(
    r'^(\d+(?:\.\d+)?)\s*(?:kgs?|kilograms?)?\.?$',
    caseSensitive: false);

/// Formats a stored minimum weight for printing: a number, or text such as
/// "1030 Kg", "906.67 Kg", " 530 " → "1030", "906.67", "530". At most two
/// decimals, no trailing zeros / ".0". Null, empty, zero/negative or text that
/// is not just a number (with an optional kg unit) → '' (blank on the sheet).
String formatMinWeight(dynamic raw) {
  if (raw == null) return '';
  double? value;
  if (raw is num) {
    value = raw.toDouble();
  } else {
    final match = _weightText.firstMatch(raw.toString().trim());
    if (match != null) value = double.tryParse(match.group(1)!);
  }
  if (value == null || !value.isFinite || value <= 0) return '';
  var text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}

/// Min weight printed for one entry. [categoryMinWeight] is
/// `event_categories.min_weight`; [categoryType] its `category_type`;
/// [scrutinyMinWeight] the entry's `kart_scrutiny_check.exhaust_org_seal`
/// (pass null when there is no scrutiny row). The scrutiny value is used only
/// when [scrutinyFormRecordsMinWeight] is true for [categoryType].
String minWeightForEntry({
  dynamic categoryMinWeight,
  String? categoryType,
  dynamic scrutinyMinWeight,
}) {
  final fromCategory = formatMinWeight(categoryMinWeight);
  if (fromCategory.isNotEmpty) return fromCategory;
  if (!scrutinyFormRecordsMinWeight(categoryType)) return '';
  return formatMinWeight(scrutinyMinWeight);
}

