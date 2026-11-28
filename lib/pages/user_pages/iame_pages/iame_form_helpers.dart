/// IAME entry form helpers: fees (what the payment page shows as "Total
/// Payable" and saves as `payment_amount`) and the stored emergency phone.

/// Entry fee to charge: the normal entry fee before [lateFeeDate], the late
/// entry fee from that date on (same rule as the "Entry Fee" line).
String? iameEntryFee({
  required String? entryFee,
  required String? lateEntryFee,
  required DateTime now,
  required DateTime? lateFeeDate,
}) =>
    lateFeeDate == null || now.isBefore(lateFeeDate) ? entryFee : lateEntryFee;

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

/// Splits a stored phone "<code>-<number>" at the FIRST "-" (codes may be any
/// length). Without a "-" the whole value is the number and the code is +91.
({String code, String number}) splitStoredPhone(String? stored) {
  final value = (stored ?? '').trim();
  final dash = value.indexOf('-');
  if (dash < 0) {
    return (code: '+91', number: value);
  }
  final code = value.substring(0, dash).trim();
  return (
    code: code.isEmpty ? '+91' : code,
    number: value.substring(dash + 1).trim(),
  );
}

/// Titles of the six entry-form pages, for the step header.
const kIameFormSteps = [
  'Driver & licence',
  'Racing number',
  'Address & emergency contact',
  'Entrant / team',
  'Medical declaration',
  'Payment',
];
