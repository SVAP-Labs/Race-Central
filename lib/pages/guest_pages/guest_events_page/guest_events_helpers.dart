/// Pure helpers for the guest (logged-out) events page.
///
/// Kept free of Flutter/Supabase imports so they can be unit tested directly.

/// Date line for a guest event card, e.g. "Jan 12, 2027 - Jan 14, 2027".
///
/// [format] formats a single date (the app's `dateTimeFormat("yMMMd", …)`).
/// A one-day event (or a missing end date) shows a single date; a missing
/// start date returns null so the card can hide the line.
String? guestEventDateLine(
  DateTime? start,
  DateTime? end,
  String Function(DateTime date) format,
) {
  if (start == null) {
    return null;
  }
  final startText = format(start);
  if (end == null) {
    return startText;
  }
  final endText = format(end);
  return startText == endText ? startText : '$startText - $endText';
}
