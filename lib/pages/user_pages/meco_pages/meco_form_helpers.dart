/// MECO entry form (sheet + 6-page form) helpers: the exact data each page
/// writes (event_registrations, app_users, Firestore users), the step titles,
/// the view-only lock and the stored emergency phone. Pure functions, pinned
/// by test/unit/pages/meco_form_helpers_test.dart (PG 10, 2026-12-05).
///
/// The write maps are the ones the pages wrote inline before PG 10; for the
/// same input they give exactly the same data.
library;

import 'package:flutter/services.dart' show TextCapitalization;

import '/backend/backend.dart'
    show
        createUserAddressStruct,
        createUserEmergencyDetailsStruct,
        createUsersRecordData;
import '/backend/supabase/supabase.dart'
    show supaSerialize, supaSerializeDay, supaSerializeInstant;
import '/flutter_flow/flutter_flow_util.dart' show valueOrDefault;
import '/pages/user_pages/event_registration_guard.dart';
import '/pages/user_pages/registration_form_helpers.dart';

/// Titles of the six MECO entry-form pages, for the step header (M17).
const kMecoFormSteps = [
  'Driver & licence',
  'Racing number',
  'Address & emergency contact',
  'Entrant / team',
  'Entry fee payment',
  'Tyre fee & remarks',
];

/// View-only unless the entry is still `pending_submission` (M16, same rule
/// as IAME/JK, [registrationFormLocked]).
bool mecoFormLocked(String? status) => registrationFormLocked(status);

/// Submit is offered only while the entry is `pending_submission` (M1/B6).
bool mecoCanSubmit(String? status) => status == 'pending_submission';

/// Result of loading the registration row.
enum MecoRowLoad { ok, firstLoadFailed, refreshFailed }

const kMecoRowLoadFailedMessage =
    "Couldn't load your entry. Please check your connection and reopen the form.";
const kMecoRowRefreshFailedMessage =
    "Couldn't refresh your entry. Please check your connection.";

/// Rows the form shows after a load ([loaded] null = the query failed).
/// First load ([previous] null): failure → no row + message; empty → no row
/// (as before). Re-read after a save: failure or no row → keep [previous]
/// + message, so the form doesn't silently turn view-only (QA 2026-12-05).
({List<T> rows, MecoRowLoad outcome}) mecoRowAfterLoad<T>({
  required List<T>? previous,
  required List<T>? loaded,
}) {
  if (previous == null) {
    return loaded == null
        ? (rows: <T>[], outcome: MecoRowLoad.firstLoadFailed)
        : (rows: loaded, outcome: MecoRowLoad.ok);
  }
  if (loaded == null || (loaded.isEmpty && previous.isNotEmpty)) {
    return (rows: previous, outcome: MecoRowLoad.refreshFailed);
  }
  return (rows: loaded, outcome: MecoRowLoad.ok);
}

/// Stored emergency phone "<code>-<number>" split exactly like the MECO page
/// always did (code = text before the first '-', '+91' when empty; number =
/// text after the LAST '-'), without the `currentUserDocument!` crash (M7).
/// Not [splitStoredPhone]: that one splits at the first '-' and trims, which
/// differs for values with several '-' or spaces (kept identical on purpose).
({String code, String number}) mecoStoredPhone(String? stored) {
  final value = stored ?? '';
  return (
    code: valueOrDefault<String>(value.split('-').first, '+91'),
    number: value.split('-').last,
  );
}

/// Date-picker result: a cancelled picker keeps [current] (M5; before, a
/// cancel replaced an already picked date with "now"). Time of day dropped.
DateTime? mecoDateAfterPicker({
  required DateTime? picked,
  required DateTime? current,
}) =>
    picked == null ? current : DateTime(picked.year, picked.month, picked.day);

/// Transaction date to save: the newly picked date, else the stored one.
DateTime? mecoTransactionDate(DateTime? picked, DateTime? stored) =>
    picked != null ? picked : stored;

// ---------------------------------------------------------------------------
// Sheet: new entry (event_registrations insert)
// ---------------------------------------------------------------------------

/// Row the Register sheet inserts.
Map<String, dynamic> mecoNewEntryData({
  required String driverId,
  required String? eventId,
  required String? category,
  required String? teamName,
  required String? championshipId,
  required DateTime now,
}) =>
    {
      'driver_id': driverId,
      'event_id': eventId,
      'category': category,
      'registered_at': supaSerialize<DateTime>(now),
      'teamName': teamName,
      'status': 'pending_submission',
      'championship_id': championshipId,
    };

// ---------------------------------------------------------------------------
// Page 0: licence
// ---------------------------------------------------------------------------

/// event_registrations update of page 0 ("Save & Next").
Map<String, dynamic> mecoLicenceData(String licenceText) => {
      'fmsci_licenseNumber': valueOrDefault<String>(licenceText, '-'),
    };

// ---------------------------------------------------------------------------
// Page 1: racing numbers
// ---------------------------------------------------------------------------

/// event_registrations update of page 1. Option 2 not chosen / not a number
/// is stored as "0" (kept, M11 decision 2026-12-05).
Map<String, dynamic> mecoNumbersData({
  required String option1,
  required String option2,
}) =>
    {
      'entry_number': int.tryParse(option1) ?? 0,
      'entry_number_2': (int.tryParse(option2) ?? 0).toString(),
    };

/// Next on page 1 without an Option 1 number (M18): the message to show
/// instead of returning silently; null when Option 1 is chosen. No data
/// change: nothing is written while a message is shown.
String? mecoNumberChoiceMessage({
  required String? option1,
  required List<String> available,
  required bool numbersLoading,
}) {
  if (option1 != null) {
    return null;
  }
  if (numbersLoading) {
    return kMecoNumbersLoadingMessage;
  }
  return available.isEmpty ? kMecoNoNumbersMessage : kMecoPickNumberMessage;
}

const kMecoPickNumberMessage =
    'Please choose your racing number (Option 1) before you continue.';
const kMecoNoNumbersMessage =
    'No racing numbers are available for your category right now. '
    'Please contact the organiser.';
const kMecoNumbersLoadingMessage =
    'Racing numbers are still loading. Please wait a moment and try again.';

/// Firestore users update of page 1.
Map<String, dynamic> mecoPreferredNumberUserData(String? option1) =>
    createUsersRecordData(prefferedEntryNumber: option1);

// ---------------------------------------------------------------------------
// Page 2: address + emergency contact
// ---------------------------------------------------------------------------

/// Country saved by page 2: the typed country when 'OTHERS' is chosen.
String? mecoCountry(String? dropDownValue, String otherCountryText) =>
    dropDownValue == 'OTHERS' ? otherCountryText : dropDownValue;

/// Emergency phone as saved: "<code>-<number>".
String mecoEmergencyPhone(String code, String number) => '$code-$number';

/// Page 2 input (text of each field).
class MecoAddressInput {
  const MecoAddressInput({
    required this.addressLane,
    required this.streetLane,
    required this.city,
    required this.state,
    required this.pincode,
    required this.country,
    required this.emergencyName,
    required this.emergencyPhone,
    required this.relationship,
    required this.emergencyEmail,
  });

  final String addressLane;
  final String streetLane;
  final String city;
  final String state;
  final String pincode;
  final String? country;
  final String emergencyName;
  final String emergencyPhone;
  final String relationship;
  final String emergencyEmail;
}

/// Firestore users update of page 2 (unset fields kept).
Map<String, dynamic> mecoAddressUserData(MecoAddressInput a) =>
    createUsersRecordData(
      address: createUserAddressStruct(
        addressLane: a.addressLane,
        streetLane: a.streetLane,
        city: a.city,
        state: a.state,
        pincode: a.pincode,
        country: a.country,
        clearUnsetFields: false,
      ),
      eventEmegencyDetails: createUserEmergencyDetailsStruct(
        emergencyName: a.emergencyName,
        emergencyPhone: a.emergencyPhone,
        relationship: a.relationship,
        emergencyEmail: a.emergencyEmail,
        clearUnsetFields: false,
      ),
    );

/// app_users update of page 2 (matched on the driver id).
Map<String, dynamic> mecoAddressAppUserData(MecoAddressInput a) => {
      'address_lane_1': a.addressLane,
      'address_lane_2': a.streetLane,
      'city': a.city,
      'state': a.state,
      'zipcode': a.pincode,
      'country': a.country,
      'emergy_name': a.emergencyName,
      'emergy_relation': a.relationship,
      'emergy_contact': a.emergencyPhone,
      'emergy_email': a.emergencyEmail,
    };

/// event_registrations update of page 2.
Map<String, dynamic> mecoApplicantCityData(String city) => {
      'applicant_city': city,
    };

// ---------------------------------------------------------------------------
// Page 3: entrant / team
// ---------------------------------------------------------------------------

/// event_registrations update of page 3.
Map<String, dynamic> mecoTeamData({
  required String manager,
  required String email,
  required String phone,
  required String fmsciLicence,
}) =>
    {
      'teamManager': manager,
      'team_email': email,
      'teamMangerPhone': phone,
      'team_fmsciLicense': fmsciLicence,
    };

// ---------------------------------------------------------------------------
// Page 4: entry fee
// ---------------------------------------------------------------------------

/// Amount saved by page 4: the late radio from the late-fee date on, else the
/// normal (early) radio.
String? mecoEntryFeeAmount({
  required DateTime? lateFeeDate,
  required DateTime now,
  required String? earlyFeeValue,
  required String? lateFeeValue,
}) =>
    lateFeeApplies(lateFeeDate, now) ? lateFeeValue : earlyFeeValue;

/// A fee option that is zero (free category, M9): "0" as shown by
/// [mecoFeeOrZero] (also "0.00", " 0 "). Anything not a number is not free.
bool mecoFeeIsFree(String? fee) {
  final value = num.tryParse((fee ?? '').trim());
  return value != null && value == 0;
}

/// The entry fee shown on the entry-fee page (the radio that is active):
/// the late fee from the late-fee date on, else the normal entry fee; empty
/// fees shown as "0" ([mecoFeeOrZero]).
String mecoEntryFeeShown({
  required String? entryFee,
  required String? lateEntryFee,
  required DateTime? lateFeeDate,
  required DateTime now,
}) =>
    lateFeeApplies(lateFeeDate, now)
        ? mecoFeeOrZero(lateOrEntryFee(lateEntryFee, entryFee))
        : mecoFeeOrZero(entryFee);

/// M9: the free entry fee to save (e.g. "0") when the driver's category row
/// is loaded and the shown entry fee is zero; null = a fee to pay (payment
/// mode, amount, UTR and transaction date required, as before).
/// No category row (not loaded / not found) → null: payment stays required.
String? mecoFreeEntryFee({
  required bool hasCategoryRow,
  required String? entryFee,
  required String? lateEntryFee,
  required DateTime? lateFeeDate,
  required DateTime now,
}) {
  if (!hasCategoryRow) {
    return null;
  }
  final shown = mecoEntryFeeShown(
    entryFee: entryFee,
    lateEntryFee: lateEntryFee,
    lateFeeDate: lateFeeDate,
    now: now,
  );
  return mecoFeeIsFree(shown) ? shown : null;
}

/// M9: the free tyre fee to save (e.g. "0"), same rule as
/// [mecoFreeEntryFee]; null = a tyre fee to pay.
String? mecoFreeTyreFee({
  required bool hasCategoryRow,
  required String? tyreFee,
}) {
  if (!hasCategoryRow) {
    return null;
  }
  final shown = mecoFeeOrZero(tyreFee);
  return mecoFeeIsFree(shown) ? shown : null;
}

/// event_registrations update of page 4.
Map<String, dynamic> mecoEntryFeeData({
  required String? paymentMode,
  required DateTime? paidAt,
  required String reference,
  required String? amount,
}) =>
    {
      'payment_mode': paymentMode,
      'paid_at': supaSerializeDay(paidAt),
      'payment_reference': reference,
      'payment_amount': amount,
    };

// ---------------------------------------------------------------------------
// Page 5: tyre fee, Save and Submit
// ---------------------------------------------------------------------------

/// event_registrations update of the page 5 "Save" button (typed remarks).
Map<String, dynamic> mecoTyreSaveData({
  required String? paymentMode,
  required String utr,
  required DateTime? paymentTime,
  required String? amount,
  required String remarks,
}) =>
    {
      'tyre_paymentMode': paymentMode,
      'typre_paymentUTR': utr,
      'tyre_PaymentTime': supaSerializeDay(paymentTime),
      'tyre_amount': amount,
      'driverRemarks': remarks,
    };

/// event_registrations update of "Submit". Remarks are the remarks as typed
/// in the text box (M10, 2026-12-05; before, the stored row value was sent
/// and unsaved typing was lost); registered_at is the device time (M12).
/// Timestamptz values go out as UTC instants (B3, 2026-12-07).
Map<String, dynamic> mecoSubmitData({
  required String? paymentMode,
  required String utr,
  required DateTime? paymentTime,
  required String? amount,
  required String remarks,
  required DateTime now,
}) =>
    {
      'tyre_paymentMode': paymentMode,
      'typre_paymentUTR': utr,
      'tyre_PaymentTime': supaSerializeDay(paymentTime),
      'status': 'submitted',
      'registered_at': supaSerializeInstant(now),
      'tyre_amount': amount,
      'driverRemarks': remarks,
    };

/// MD6: the tyre-fee card adds "- For 2 Set Tyres" for JuniorMAX and
/// SeniorMAX, matched case-insensitively ('SeniorMax', 'juniormax'); exactly
/// these two names, no other legacy names, no trimming.
bool mecoShowsTwoTyreSets(String? category) {
  final name = (category ?? '').toLowerCase();
  return name == 'juniormax' || name == 'seniormax';
}

/// M20: case each MECO text field is stored in, the same as its web
/// as-you-type formatter (and keyboard hint). Applied at save on every
/// platform ([normalizeControllerCase]) — the formatter only runs on web.
enum MecoTextField {
  fmsciLicence,
  addressLane,
  streetLane,
  city,
  state,
  country,
  emergencyName,
  relationship,
  entrantManager,
  entrantFmsci,
  entryFeeUtr,
  tyreFeeUtr,
  remarks,
}

const kMecoTextFieldCase = <MecoTextField, TextCapitalization>{
  MecoTextField.fmsciLicence: TextCapitalization.characters,
  MecoTextField.addressLane: TextCapitalization.words,
  MecoTextField.streetLane: TextCapitalization.words,
  MecoTextField.city: TextCapitalization.characters,
  MecoTextField.state: TextCapitalization.characters,
  MecoTextField.country: TextCapitalization.characters,
  MecoTextField.emergencyName: TextCapitalization.characters,
  MecoTextField.relationship: TextCapitalization.characters,
  MecoTextField.entrantManager: TextCapitalization.words,
  MecoTextField.entrantFmsci: TextCapitalization.characters,
  MecoTextField.entryFeeUtr: TextCapitalization.characters,
  MecoTextField.tyreFeeUtr: TextCapitalization.characters,
  MecoTextField.remarks: TextCapitalization.sentences,
};
