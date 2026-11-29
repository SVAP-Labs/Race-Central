/// Pure helpers shared by the profile forms: the Edit Profile page
/// (`auth_2_edit_profile`) and the first-time Create Profile form
/// (`edit_profile_auth_2`). No Firebase/Supabase access, so they are unit
/// tested directly (task PR1, 2026-11-29).
library;

/// Options of the title dropdown, in display order.
const kProfileTitleOptions = <String>['Mr.', 'Ms.'];

/// Title used when nothing (or an unknown value) is stored.
const kProfileDefaultTitle = 'Mr.';

/// Initial value of the title dropdown: the stored [stored] title when it is
/// one of [options] (surrounding spaces ignored), else [kProfileDefaultTitle].
/// Before PR1 the page always started at 'Mr.', so saving overwrote a stored
/// 'Ms.'.
String profileTitleInitial(
  String? stored, {
  List<String> options = kProfileTitleOptions,
}) {
  final value = (stored ?? '').trim();
  return options.contains(value) ? value : kProfileDefaultTitle;
}

/// Date of birth after the date picker closes: the [picked] day (time
/// dropped) or, when the picker was cancelled ([picked] null), the [current]
/// value unchanged. Cancelling never clears the DOB or sets today.
DateTime? dobAfterPicker({
  required DateTime? picked,
  required DateTime? current,
}) =>
    picked == null ? current : DateTime(picked.year, picked.month, picked.day);

/// Day the DOB picker opens at: [current] (the saved/selected DOB) or [today]
/// when there is none, clamped to [firstDate]..[lastDate] so `showDatePicker`
/// never asserts. Time of day is dropped.
DateTime dobPickerInitialDate({
  required DateTime? current,
  required DateTime today,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  final value = dateOnly(current ?? today);
  final first = dateOnly(firstDate);
  final last = dateOnly(lastDate);
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}

/// DOB the Create Profile form saves: the newly [picked] one, else the
/// [stored] DOB, so a DOB already saved is kept when the user doesn't pick
/// again (before PR1 it was written as null to Supabase).
DateTime? dobToSave({
  required DateTime? picked,
  required DateTime? stored,
}) =>
    picked ?? stored;
