/// MECO entry form: which field a refused save points at (form feedback,
/// 2026-12-09). Pure; used next to the existing refusal messages to scroll to
/// and shake the field (`revealFirstProblem`). Never changes what is checked,
/// the message or the order of the checks.
library;

import '/pages/user_pages/meco_pages/meco_form_helpers.dart'
    show kMecoPickNumberMessage;

/// Fee fields a payment message can point at.
enum MecoFeeField { amount, mode, date }

/// Same "chosen" test the buttons use: not null, not empty, not [none].
bool _chosen(String? value, String none) =>
    value != null && value != '' && value != none;

/// Entry-fee page (page 5), "Please choose the payment mode and the amount
/// paid." — the missing fields in form order (mode dropdown, then amount
/// radios). Mode is unchosen at null / '' / '-'; the amount is chosen when
/// the late or the early radio holds a value other than '' / '0'.
List<MecoFeeField> mecoEntryFeeMissing({
  required String? paymentMode,
  required String? earlyFeeValue,
  required String? lateFeeValue,
}) =>
    [
      if (!_chosen(paymentMode, '-')) MecoFeeField.mode,
      if (!_chosen(lateFeeValue, '0') && !_chosen(earlyFeeValue, '0'))
        MecoFeeField.amount,
    ];

/// Tyre-fee page (page 6) Save / Submit payment message — the missing fields
/// in form order (amount radio, mode dropdown, transaction date). Same tests
/// as the buttons: mode and amount unchosen at null / '' / '-', date missing
/// when neither a stored nor a picked date exists.
List<MecoFeeField> mecoTyreFeeMissing({
  required String? amount,
  required String? paymentMode,
  required bool hasDate,
}) =>
    [
      if (!_chosen(amount, '-')) MecoFeeField.amount,
      if (!_chosen(paymentMode, '-')) MecoFeeField.mode,
      if (!hasDate) MecoFeeField.date,
    ];

/// Racing-number message (page 2): "choose Option 1" points at the Option 1
/// dropdown; "no numbers" / "still loading" at the whole numbers section.
bool mecoNumberMessageTargetsOption1(String message) =>
    message == kMecoPickNumberMessage;
