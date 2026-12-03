/// IAME entry form helpers: fees (what the payment page shows as "Total
/// Payable" and saves as `payment_amount`), the stored emergency phone and the
/// view-only lock of a submitted entry.
library;

import '/pages/user_pages/event_registration_guard.dart';
import '/pages/user_pages/registration_form_helpers.dart';

// Generic helpers moved to registration_form_helpers.dart (shared with JK,
// 2026-11-29); re-exported so existing IAME imports keep working.
export '/pages/user_pages/registration_form_helpers.dart'
    show keepRadioColoursWhenLocked, splitStoredPhone;

/// Whether the entry form is view-only: every status except
/// `pending_submission` (and no registration row at all) locks all inputs
/// on all six pages (user 2026-11-29). Same rule as [registrationFormLocked].
bool iameFormLocked(String? status) => registrationFormLocked(status);

/// Racing-number options for a LOCKED form; see [lockedNumberOptions].
List<String> iameLockedNumberOptions(List<String> options, String? saved) =>
    lockedNumberOptions(options, saved);

/// Entry fee to charge: the normal entry fee before [lateFeeDate], the late
/// entry fee from that date on (same rule as the "Entry Fee" line). No late
/// fee on the category = the normal entry fee (user 2026-12-04).
String? iameEntryFee({
  required String? entryFee,
  required String? lateEntryFee,
  required DateTime now,
  required DateTime? lateFeeDate,
}) =>
    lateFeeApplies(lateFeeDate, now)
        ? lateOrEntryFee(lateEntryFee, entryFee)
        : entryFee;

/// Parses a fee stored as text ("17,700" → 17700); unreadable or empty → 0.
double _fee(String? value) =>
    double.tryParse((value ?? '').replaceAll(',', '').trim()) ?? 0;

/// Entry (or late) fee + tyre fee + fuel fee, rounded to whole rupees.
int iameTotalPayable({
  required String? entryOrLateFee,
  required String? tyreFee,
  required String? fuelFee,
}) =>
    (_fee(entryOrLateFee) + _fee(tyreFee) + _fee(fuelFee)).round();

/// Indian digit grouping without symbol: 29200 → "29,200", 150000 → "1,50,000".
String formatIndianAmount(int amount) => amount
    .toString()
    .replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+\d$)'), (m) => '${m[1]},');

/// Titles of the six entry-form pages, for the step header.
const kIameFormSteps = [
  'Driver & licence',
  'Racing number',
  'Address & emergency contact',
  'Entrant / team',
  'Medical declaration',
  'Payment',
];
