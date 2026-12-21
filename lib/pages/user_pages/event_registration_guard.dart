import '/backend/supabase/driver_race_history.dart' show istToday;
import '/backend/supabase/supabase.dart';

/// Event fields an organiser may leave empty must not crash the driver's
/// event list or entry forms (2026-12-03: JK Racing Festival R2 went public
/// without a banner and its Register button threw "Unexpected null value").

/// An event can only be opened for details or registration with its id and
/// championship; everything else (banner, colours, late-fee date, payment QR)
/// has a fallback.
bool eventReadyForRegistration(EventsRow event) =>
    (event.eventUid ?? '').trim().isNotEmpty &&
    (event.eventChampionship ?? '').trim().isNotEmpty;

const kEventNotReadyMessage =
    'This event isn\'t set up for registration yet. Please try again later.';

/// Registration is open up to and including the end date, until 23:59 IST
/// (user 2026-12-19). `eventRegEndDate` is a DATE column, so only its calendar
/// day counts — it used to be compared as 00:00, which closed registration at
/// the start of the last day. No end date = closed (as before). The same rule
/// applies to new entries and to unfinished (`pending_submission`) ones: the
/// deadline is firm for everyone.
bool registrationOpen(DateTime? regEndDate, {DateTime? now}) {
  if (regEndDate == null) {
    return false;
  }
  final lastDay = DateTime(regEndDate.year, regEndDate.month, regEndDate.day);
  return !istToday(now: now).isAfter(lastDay);
}

/// True before the registration opening date (user 2026-12-22); it opens at
/// 00:00 IST on that day. No opening date = nothing to wait for.
bool registrationNotStarted(DateTime? regStartDate, {DateTime? now}) =>
    regStartDate != null &&
    istToday(now: now).isBefore(
        DateTime(regStartDate.year, regStartDate.month, regStartDate.day));

/// Whether drivers can register for [event] now: from the opening date up to
/// and including the end date. Applies to new and unfinished entries.
bool eventRegistrationOpen(EventsRow event, {DateTime? now}) =>
    !registrationNotStarted(event.eventRegStartDate, now: now) &&
    registrationOpen(event.eventRegEndDate, now: now);

/// Card chip for an unfinished entry once registration has closed.
const kRegistrationClosedLabel = 'Registration Closed - Contact Organiser';

/// Upcoming Events card, in place of the Register button once registration
/// has closed (user 2026-12-21).
const kUpcomingRegistrationClosedLabel = 'Registration Closed';

/// Late entry fee applies from the late-fee date on. No late-fee date = the
/// normal entry fee (same rule as `iameEntryFee`).
bool lateFeeApplies(DateTime? lateFeeDate, DateTime now) =>
    lateFeeDate != null && !now.isBefore(lateFeeDate);

/// The fee charged in the late period: the late entry fee, or the normal entry
/// fee when the category has no late fee (user 2026-12-04). Only the entry
/// fee has a late version; tyre and fuel fees never do.
String? lateOrEntryFee(String? lateEntryFee, String? entryFee) =>
    (lateEntryFee ?? '').trim().isEmpty ? entryFee : lateEntryFee;

/// MECO fee options: a category fee the organiser left empty (or a missing
/// category row) is shown and saved as 0 instead of crashing the fee step
/// (user 2026-12-03).
String mecoFeeOrZero(String? fee) => (fee ?? '').trim().isEmpty ? '0' : fee!;

/// Events list "Continue Registration" (M14, 2026-12-05): `Karting_IAME` →
/// IAME form, `Racing` → JK form, `Karting` → MECO form. Any other event type
/// has no entry form; the list shows this message instead of opening the
/// MECO form.
const kEntryFormUnknownMessage =
    "This event's entry form isn't available yet. Please contact the organiser.";
