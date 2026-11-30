/// Pure rules of the kart scrutiny form (`kart_scrutinycheck_widget.dart`,
/// PG (8a) 2026-11-29): which ids it needs, the exhaust-seal categories, the
/// signature kept after the signature sheet, the check-date display and the
/// exact data each save writes to `kart_scrutiny_check`.
library;

import '/pages/user_pages/registration_form_helpers.dart' show hasMatchId;

/// Display format of the "Check Date" field (`mm` = minutes; it used to be
/// `MM` = month, K5).
const kKartCheckDateFormat = 'y-MMM-d h:mm a';

/// Shown instead of the form when the kart scrutiny or registration id is
/// missing (the form never queries or saves without them).
const kKartScrutinyMissingIdTitle = 'Form not available';
const kKartScrutinyMissingIdMessage =
    'This scrutiny form could not be opened. Please go back and open it again.';

/// Shown instead of the form when the kart scrutiny row could not be loaded.
const kKartScrutinyNotFoundTitle = 'Scrutiny details not found';
const kKartScrutinyNotFoundMessage =
    'The kart scrutiny details could not be loaded. Please check your '
    'connection, go back and open the form again.';

/// Messages after a save.
const kKartScrutinySavedMessage = 'Scrutiny check saved.';
const kKartDraftSavedMessage = 'Draft saved.';
const kKartSubmittedMessage = 'Kart details submitted for scrutiny.';

/// Whether the form may load and save: both ids are needed, because
/// `eqOrNull('id', null)` drops the filter (a query would return any row and
/// an update would hit every row).
bool kartScrutinyIdsPresent(
  String? kartScrutinyId,
  String? eventRegistrationId,
) =>
    hasMatchId(kartScrutinyId) && hasMatchId(eventRegistrationId);

/// Exhaust fields (exhaust number, OEM and organiser seal) are shown, needed
/// for "Scrutiny OK" and saved only for these exact category names.
bool kartCategoryHasExhaust(String? category) =>
    category == 'MicroMAX' || category == 'MiniMAX';

/// Signature after the signature sheet closes: a dismissed sheet returns
/// null (or empty) and must keep the signature drawn before (K7).
String? kartSignatureAfterSheet(String? current, String? returned) =>
    (returned != null && returned.isNotEmpty) ? returned : current;

/// Signature URL saved by the scrutineer: the one drawn in this session,
/// else the one already saved on the row.
String? kartSignatureToSave(String? drawn, String? saved) =>
    (drawn != null && drawn != '') ? drawn : saved;

/// `event_registrations.isScrutineerOK` after a kart save: kart AND driver
/// scrutiny both OK.
bool kartScrutineerOk({bool? kartOK, bool? driverOK}) =>
    kartOK == true && driverOK == true;

/// Kart details typed in the form (driver part, also saved by the scrutineer).
class KartDetailsInput {
  const KartDetailsInput({
    required this.chassisMake,
    required this.chassisNumber,
    required this.mainEngineNumber,
    required this.mainEngineSealNumber,
    required this.spareEngineShared,
    required this.spareEngineNumber,
    required this.spareEngineSealNumber,
    required this.spareEngineSharedWith,
    required this.ballastAvailable,
    required this.ballastWeight,
    required this.exhaustSerialNum,
    required this.exhaustRotaxNo,
    required this.exhaustOrgSeal,
  });

  final String chassisMake;
  final String chassisNumber;
  final String mainEngineNumber;
  final String mainEngineSealNumber;
  final bool? spareEngineShared;
  final String spareEngineNumber;
  final String spareEngineSealNumber;
  final String spareEngineSharedWith;
  final bool? ballastAvailable;
  final String ballastWeight;
  final String exhaustSerialNum;
  final String exhaustRotaxNo;
  final String exhaustOrgSeal;
}

Map<String, dynamic> _kartDetails(KartDetailsInput d) => {
      'chassis_make': d.chassisMake,
      'chassis_number': d.chassisNumber,
      'main_engine_number': d.mainEngineNumber,
      'main_engine_seal_number': d.mainEngineSealNumber,
      'spare_engine_shared': d.spareEngineShared,
      'spare_engine_number': d.spareEngineNumber,
      'spare_engine_seal_number': d.spareEngineSealNumber,
      'spare_engine_shared_with': d.spareEngineSharedWith,
      'ballast_available': d.ballastAvailable,
      'ballast_weight': d.ballastWeight,
    };

Map<String, dynamic> _exhaust(KartDetailsInput d) => {
      'exhaust_serial_Num': d.exhaustSerialNum,
      'exhaust_Rotax_No': d.exhaustRotaxNo,
      'exhaust_org_seal': d.exhaustOrgSeal,
    };

/// Driver "Save Draft": kart details (+ exhaust for MicroMAX/MiniMAX).
Map<String, dynamic> kartDriverDraftData(
  KartDetailsInput d, {
  required String? category,
}) =>
    {
      ..._kartDetails(d),
      if (kartCategoryHasExhaust(category)) ..._exhaust(d),
    };

/// Driver "Submit for Scrutiny": the draft data plus `isSubmited: true`.
Map<String, dynamic> kartDriverSubmitData(
  KartDetailsInput d, {
  required String? category,
}) =>
    {
      ..._kartDetails(d),
      'isSubmited': true,
      if (kartCategoryHasExhaust(category)) ..._exhaust(d),
    };

/// Scrutineer "Save Scrutiny Check": kart details, the check list
/// ([checks], column → value), result, remarks, time (UTC, K6), name and
/// signature (+ exhaust for MicroMAX/MiniMAX). Never writes `isSubmited`.
Map<String, dynamic> kartScrutineerData(
  KartDetailsInput d, {
  required String? category,
  required Map<String, bool?> checks,
  required bool passed,
  required String remarks,
  required DateTime scrutinisedAt,
  required String scrutinisedBy,
  required String? scruitneerSign,
}) =>
    {
      ..._kartDetails(d),
      ...checks,
      'passed': passed,
      'remarks': remarks,
      // Same text as supaSerialize<DateTime>; UTC so timestamptz stores the
      // real time (it used to be local time without an offset, K6).
      'scrutinised_at': scrutinisedAt.toUtc().toIso8601String(),
      'scrutinised_by': scrutinisedBy,
      'scruitneerSign': scruitneerSign,
      if (kartCategoryHasExhaust(category)) ..._exhaust(d),
    };
