// Pure rules for the engine seal page (form feedback, 2026-12-09).

/// What the 'Sign Missing !!' refusal can be about, in form order
/// (ID-card photo section comes before the two signature pads).
enum EngineSealMissing { idCardPhoto, repSignature, scrutineerSignature }

/// The items that block "Seal", in form order. Same test as the Seal button:
/// a signature is missing when null or '', the ID-card photo when it has no
/// bytes. Empty list = nothing missing.
List<EngineSealMissing> engineSealMissingItems({
  required String? repSignature,
  required String? scrutineerSignature,
  required bool idCardPhotoPresent,
}) =>
    [
      if (!idCardPhotoPresent) EngineSealMissing.idCardPhoto,
      if (repSignature == null || repSignature == '')
        EngineSealMissing.repSignature,
      if (scrutineerSignature == null || scrutineerSignature == '')
        EngineSealMissing.scrutineerSignature,
    ];
