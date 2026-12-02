// Pure rules for the scrutiny hub ("Scrutiny Summary", WithADropPage).
// No Supabase / Firebase here so they can be unit-tested.

/// Driver scrutiny form opened for a category type.
enum DriverScrutinyForm { kart, adult, twoWheel }

/// Vehicle scrutiny form opened for a category type.
enum VehicleScrutinyForm { kart, touring, openWheel, twoWheeler, onemake4w }

/// Message when `event_categories.category_type` is empty or unknown: no form
/// is opened (SH2 / H2, user decision 2026-11-29).
const String kCategoryTypeMissingMessage =
    'Category type not set for this category — please contact the organiser.';

/// Message when the category row could not be loaded at all.
const String kCategoryLoadFailedMessage =
    "Couldn't load the category. Check your connection and try again.";

/// Driver scrutiny form for `event_categories.category_type` (exact match, as
/// stored): karting → kart; touring / f4 / onemake_4w → adult; onemake_2w →
/// two-wheel. Anything else (null, empty, unknown) → null = open no form.
DriverScrutinyForm? driverScrutinyFormFor(String? categoryType) =>
    switch (categoryType) {
      'karting' => DriverScrutinyForm.kart,
      'touring' || 'f4' || 'onemake_4w' => DriverScrutinyForm.adult,
      'onemake_2w' => DriverScrutinyForm.twoWheel,
      _ => null,
    };

/// Vehicle scrutiny form for `event_categories.category_type` (exact match):
/// touring, karting, f4 (open wheel), onemake_2w, onemake_4w. Anything else →
/// null = open no form (it used to fall back to the kart form).
VehicleScrutinyForm? vehicleScrutinyFormFor(String? categoryType) =>
    switch (categoryType) {
      'touring' => VehicleScrutinyForm.touring,
      'karting' => VehicleScrutinyForm.kart,
      'f4' => VehicleScrutinyForm.openWheel,
      'onemake_2w' => VehicleScrutinyForm.twoWheeler,
      'onemake_4w' => VehicleScrutinyForm.onemake4w,
      _ => null,
    };

/// Route query parameters for the vehicle form (names as in nav.dart; values
/// already serialized, null ones are dropped by the caller). Every form gets
/// `driverScrutinyID` — the one-make 4W form used to get none, so its
/// `eqOrNull('id', null)` lookup showed an arbitrary driver's signature
/// (V1, user 2026-11-29). `isTurboAllowed` only for touring + one-make 4W.
Map<String, String?> vehicleScrutinyRouteParams(
  VehicleScrutinyForm form, {
  required String? kartScrutinyID,
  required String? eventRegistrationID,
  required String? category,
  required String? driverScrutinyID,
  required String? isTurboAllowed,
}) =>
    switch (form) {
      VehicleScrutinyForm.touring || VehicleScrutinyForm.onemake4w => {
          'kartScrutinyID': kartScrutinyID,
          'eventRegistrationID': eventRegistrationID,
          'category': category,
          'driverScrutinyID': driverScrutinyID,
          'isTurboAllowed': isTurboAllowed,
        },
      VehicleScrutinyForm.kart => {
          'kartScrutinyID': kartScrutinyID,
          'eventRegistrationID': eventRegistrationID,
          'driverScrutinyID': driverScrutinyID,
          'category': category,
        },
      VehicleScrutinyForm.openWheel || VehicleScrutinyForm.twoWheeler => {
          'kartScrutinyID': kartScrutinyID,
          'eventRegistrationID': eventRegistrationID,
          'category': category,
          'driverScrutinyID': driverScrutinyID,
        },
    };

/// Shown on a card when a value is missing (same as the old per-card
/// `valueOrDefault(x, '-')`).
const String kHubMissingText = '-';

/// The texts a hub card shows from other tables.
class HubCardDetails {
  const HubCardDetails({
    this.driverName = kHubMissingText,
    this.driverRemarks = kHubMissingText,
    this.vehicleRemarks = kHubMissingText,
  });

  /// `app_users.name` of the entry's driver.
  final String driverName;

  /// `driver_scrutiny.remarks` of the entry.
  final String driverRemarks;

  /// `kart_scrutiny_check.remarks` of the entry.
  final String vehicleRemarks;

  static const missing = HubCardDetails();
}

/// Null or empty → '-', like `valueOrDefault<String>(x, '-')`.
String hubText(String? value) =>
    (value == null || value.isEmpty) ? kHubMissingText : value;

/// An entry as the hub needs it for the detail lookups.
typedef HubEntryKey = ({String? registrationId, String? driverId});

/// Builds each card's texts from batched lookups (one query per table instead
/// of three per card). Keyed by registration id; entries without an id are
/// skipped (the card then shows '-'). Output per card is the same as the old
/// per-card queries: name by `app_users.id`, remarks by `registration_id`
/// (UNIQUE in both scrutiny tables), '-' when missing or empty.
Map<String, HubCardDetails> buildHubCardDetails({
  required List<HubEntryKey> entries,
  required Map<String, String?> driverNameById,
  required Map<String, String?> driverRemarksByRegistrationId,
  required Map<String, String?> vehicleRemarksByRegistrationId,
}) {
  final result = <String, HubCardDetails>{};
  for (final e in entries) {
    final regId = e.registrationId;
    if (regId == null) {
      continue;
    }
    final driverId = e.driverId;
    result[regId] = HubCardDetails(
      driverName: hubText(driverId == null ? null : driverNameById[driverId]),
      driverRemarks: hubText(driverRemarksByRegistrationId[regId]),
      vehicleRemarks: hubText(vehicleRemarksByRegistrationId[regId]),
    );
  }
  return result;
}

/// Unique, non-null ids in first-seen order.
List<String> uniqueIds(Iterable<String?> ids) {
  final seen = <String>{};
  return [
    for (final id in ids)
      if (id != null && seen.add(id)) id,
  ];
}

/// Splits [items] into lists of at most [size] (keeps URLs of `in` filters
/// short). [size] must be > 0.
List<List<T>> chunked<T>(List<T> items, int size) {
  assert(size > 0);
  return [
    for (var i = 0; i < items.length; i += size)
      items.sublist(i, i + size > items.length ? items.length : i + size),
  ];
}

// ---------------------------------------------------------------------------
// Compact list layout (2026-11-30): one-row pinned filters, sheet downloads
// in a card menu.
// ---------------------------------------------------------------------------

/// Scrutiny sheet made from a card's download menu.
enum ScrutinySheetKind { pdf, excel }

const kScrutinySheetMenuTooltip = 'Download scrutiny sheet';
const kScrutinySheetPdfLabel = 'Scrutiny sheet (PDF)';
const kScrutinySheetExcelLabel = 'Scrutiny sheet (Excel)';

/// Labels shown for the 'ALL' option of each filter (the value stays 'ALL').
const kAllTeamsLabel = 'All teams';
const kAllCategoriesLabel = 'All categories';
const kAnyStatusLabel = 'Any status';

/// Team filter names: each team once (`championship_teams` has one row per
/// championship category), no blanks, A-Z.
List<String> hubTeamNames(Iterable<String> teamNames) =>
    teamNames.where((n) => n.trim().isNotEmpty).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

/// Labels for a filter's options: 'ALL' shown as [allLabel], others as is.
List<String> hubFilterLabels(List<String> options, String allLabel) =>
    [for (final o in options) o == 'ALL' ? allLabel : o];

/// Count line above the list ("1 entry", "41 entries", "Entries: -" when
/// the list could not be loaded).
String entryCountLabel(int? count) => switch (count) {
      null => 'Entries: -',
      1 => '1 entry',
      _ => '$count entries',
    };
