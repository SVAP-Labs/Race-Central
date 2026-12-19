/// Rules shared by the three driver scrutiny forms (PG 9, 2026-11-29):
/// adult (`adult_driver_scrutinycheck`, JK 4W), kart
/// (`kart_driver_scrutinycheck`, MECO / IAME) and two-wheeler
/// (`two_wheel_driver_scrutinycheck`, Royal Enfield). Each form serves the
/// driver (Save Draft / Submit) and the scrutineer (Save Approvals).
library;

import '/pages/user_pages/scrutiny_form_helpers.dart';

export '/pages/user_pages/scrutiny_form_helpers.dart';

/// App bar title of the forms (also used on the message page).
const kDriverScrutinyTitle = 'Driver Scrutiny Checks';

/// Shown instead of the form when the driver scrutiny or registration id is
/// missing (the form never queries or saves without them: `eqOrNull('id',
/// null)` drops the filter, DS9).
const kDriverScrutinyMissingIdsMessage =
    'This scrutiny form could not be opened because its entry link is missing. '
    'Please go back and open it again from the list.';

/// Shown instead of the form when the driver scrutiny row (or its
/// registration link) could not be loaded.
const kDriverScrutinyRowMissingMessage =
    'The driver scrutiny record for this entry was not found. '
    'Please go back and try again, or contact the organiser.';

/// Messages after a save (one wording set for the three forms, DS25).
const kDriverDraftSavedMessage = 'Draft saved.';
const kDriverScrutinySavedMessage = 'Driver scrutiny saved.';

/// Scrutineer Save with "Scrutiny OK" on needs the driver's signature
/// (drawn now or saved on the row; user 2026-11-30). OK off → not needed.
const kDriverSignatureRequiredMessage =
    'Driver signature is required to approve.';

/// Dialogs (DS25).
const kDriverSubmitConfirmTitle = 'Submit for scrutiny?';
const kDriverSubmitConfirmMessage = 'Do you wish to submit for scrutiny?';
const kDriverDetailsMissingTitle = 'Details missing';
const kDriverDetailsMissingMessage = 'Some details are not filled.';
const kDriverDuplicateGearTitle = 'Duplicate gear entry';
const kDriverChangesNotSavedTitle = 'Changes not saved';
const kDriverChangesNotSavedMessage =
    'Because of the duplicate gear entry, the changes were not saved.';

/// Whether the form may load and save: the driver scrutiny id and the event
/// registration id must both be set.
bool driverScrutinyIdsOk({
  required String? driverScrutinyId,
  required String? eventRegistrationId,
}) =>
    hasMatchId(driverScrutinyId) && hasMatchId(eventRegistrationId);

/// `event_registrations.isScrutineerOK` after a driver scrutiny save: kart
/// (vehicle) AND driver scrutiny both OK.
bool driverScrutineerOk({bool? kartOK, bool? driverOK}) =>
    kartOK == true && driverOK == true;

/// Result + check-list part of the scrutineer's "Save Approvals" write
/// (identical keys in the three forms). `scrutinised_at` is written as UTC
/// (column is timestamptz, DS10); the signature is the one drawn in this
/// session, else the one already saved.
Map<String, dynamic> driverScrutineerResultData({
  required String? drawnSignature,
  required String? savedSignature,
  required String scrutinisedBy,
  required bool? passed,
  required DateTime scrutinisedAt,
  required String remarks,
  required bool? helmetChecked,
  required bool? overallsChecked,
  required bool? glovesChecked,
  required bool? shoesChecked,
  required bool? bodyProtChecked,
}) =>
    {
      'driverSignature': (drawnSignature != null && drawnSignature != '')
          ? drawnSignature
          : savedSignature,
      'scrutinised_by': scrutinisedBy,
      'passed': passed ?? false,
      // Same text as supaSerialize<DateTime>, in UTC (it used to be local
      // time without an offset).
      'scrutinised_at': scrutinisedAt.toUtc().toIso8601String(),
      'remarks': remarks,
      'isHelmetChecked': helmetChecked ?? false,
      'isOverallsChecked': overallsChecked ?? false,
      'isGlovesChecked': glovesChecked ?? false,
      'isShoesChecked': shoesChecked ?? false,
      'isBodyProtChecked': bodyProtChecked ?? false,
    };

// ---------------------------------------------------------------------------
// Adult (JK 4W) form
// ---------------------------------------------------------------------------

/// Names of the standards the adult driver must select before Submit, in the
/// order the form checked them (same rule as before: each must be non-null).
List<String> adultMissingStandards({
  required String? helmet,
  required String? fhr,
  required String? overalls,
  required String? balaclava,
  required String? undergarments,
  required String? gloves,
  required String? shoes,
  required String? socks,
}) =>
    [
      if (helmet == null) 'Helmet standard',
      if (fhr == null) 'FHR standard',
      if (overalls == null) 'Protective clothing standard',
      if (balaclava == null) 'Balaclava standard',
      if (undergarments == null) 'Undergarments standard',
      if (gloves == null) 'Gloves standard',
      if (shoes == null) 'Shoes standard',
      if (socks == null) 'Socks standard',
    ];

/// One message listing every missing standard (it used to be one SnackBar
/// per standard, up to 8 stacked).
String missingStandardsMessage(List<String> missing) =>
    'Please select: ${missing.join(', ')}.';

/// Form feedback (2026-12-08): which of the typed gear [serials] the
/// scrutineer's duplicate-gear message names. `checkDuplicateGearSerials`
/// (scrutineer wording) quotes each clashing serial as `"<serial>" matches`.
/// Returns the indexes in [serials] that appear that way; empty when none can
/// be determined (the caller then points at all serial fields). Display only:
/// never changes what is saved.
List<int> duplicateGearSerialIndexes(String message, List<String?> serials) => [
      for (var i = 0; i < serials.length; i++)
        if ((serials[i] ?? '').isNotEmpty &&
            message.contains('"${serials[i]}" matches'))
          i,
    ];

// ---------------------------------------------------------------------------
// Kart form: U15 helmet rule (DS8)
// ---------------------------------------------------------------------------

/// Age in whole years on [on] (birthday counted from that day on); null when
/// [dob] is null or after [on].
int? ageOnDate(DateTime? dob, DateTime on) {
  if (dob == null) return null;
  var years = on.year - dob.year;
  if (on.month < dob.month || (on.month == dob.month && on.day < dob.day)) {
    years--;
  }
  return years < 0 ? null : years;
}

/// The driver's age for the kart U15 helmet rule and the age shown on the
/// form (user 2026-11-30): worked out from `app_users.dob` on [today]. The
/// stored `app_users.age` (never updated by this app, often stale) is only a
/// fallback when there is no dob, and 0 counts as unknown.
int? kartDriverAge({
  required DateTime? dob,
  required int? storedAge,
  required DateTime today,
}) {
  if (dob != null) return ageOnDate(dob, today);
  return (storedAge != null && storedAge > 0) ? storedAge : null;
}

/// Whether the kart form shows (and saves) the under-15 helmet list, for the
/// age from [kartDriverAge]; unknown age → the normal list (it also contains
/// the U15 helmets), so the saved value is never replaced by an empty U15
/// choice.
bool kartDriverUsesU15Helmet(int? age) => age != null && age < 15;

/// `helmet_standard` written by the kart form's three saves: the U15 choice
/// for a driver under 15, otherwise the normal choice — the same list the
/// screen shows for [age].
String? kartHelmetStandardToSave({
  required int? age,
  required String? u15Value,
  required String? standardValue,
}) =>
    kartDriverUsesU15Helmet(age) ? u15Value : standardValue;

/// Helmet lists of the kart form (same values and order as before).
const kKartHelmetU15Options = ['SNELL CMS 2016', 'SNELL CMR 2016'];
const kKartHelmetOptions = [
  'SNELL CMS 2016',
  'SNELL CMR 2016',
  'SNELL K2015',
  'SNELL K2020',
  'SNELL SA2015',
  'SNELL SA2020',
  'FIA 8859 - 2015',
  'FIA 8860 - 2010',
  'FIA 8860 - 2018',
  'FIA 8860 - 2018 - ABP',
  'FIA 8859 - 2024',
  'FIA 8859 - 2024 - ABP',
  'FIA 8878 - 2024',
];

/// Kart Submit (user 2026-12-19): the helmet standard is mandatory and must
/// be one of the list the screen shows for [age] (under 15 → U15 list), so a
/// helmet that isn't allowed for the driver's age (e.g. copied from an older
/// entry) also has to be chosen again.
bool kartHelmetStandardMissing({
  required int? age,
  required String? u15Value,
  required String? standardValue,
}) {
  final value = kartHelmetStandardToSave(
      age: age, u15Value: u15Value, standardValue: standardValue);
  final allowed =
      kartDriverUsesU15Helmet(age) ? kKartHelmetU15Options : kKartHelmetOptions;
  return value == null || !allowed.contains(value);
}

// ---------------------------------------------------------------------------
// Two-wheeler form: gear columns (DS14)
// ---------------------------------------------------------------------------

/// Gear typed in the two-wheeler form (all free-text fields).
class TwoWheelGearInput {
  const TwoWheelGearInput({
    required this.helmetStandard,
    required this.helmetSerialNumber,
    required this.overallsStandard,
    required this.overallsSerialNumber,
    required this.bodyProtectionStandard,
    required this.bodyProtectionSerialNumber,
    required this.glovesStandard,
    required this.shoesStandard,
  });

  final String helmetStandard;
  final String helmetSerialNumber;
  final String overallsStandard;
  final String overallsSerialNumber;
  final String bodyProtectionStandard;
  final String bodyProtectionSerialNumber;
  final String glovesStandard;
  final String shoesStandard;
}

/// Gear columns written by all three two-wheeler saves: each field to its
/// own column (DS14, user 2026-11-29). It used to write the standards into
/// the serial columns and the shoes text into `gloves_standard`. The reload
/// reads the same columns back into the same fields.
Map<String, dynamic> twoWheelGearData(TwoWheelGearInput g) => {
      'helmet_standard': g.helmetStandard,
      'helmet_serial_number': g.helmetSerialNumber,
      'overalls_standard': g.overallsStandard,
      'overalls_serial_number': g.overallsSerialNumber,
      'gloves_standard': g.glovesStandard,
      'shoes_standard': g.shoesStandard,
      'body_protection_standard': g.bodyProtectionStandard,
      'body_protection_serial_number': g.bodyProtectionSerialNumber,
    };
