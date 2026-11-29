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
