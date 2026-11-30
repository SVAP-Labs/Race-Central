import '/backend/review_demo.dart';
import '/backend/supabase/supabase.dart';

/// Scrutineer access (task OA1 — user decision 2026-11-27).
///
/// Who is a scrutineer is decided by the Firebase role only (`Scruitneer`).
/// Which events a scrutineer sees comes from `organiser_users`, managed in the
/// organiser web app: a scrutineer sees an organiser's public events only when
/// linked to that organiser with role `scrutiny`. Read-only here.
const kScrutineerOrganiserRoles = {'scrutiny'};

/// Organiser ids the user scrutinises for, from their `organiser_users` rows.
Set<String> scrutinyOrganiserIds(Iterable<OrganiserUsersRow> links) => links
    .where((l) => kScrutineerOrganiserRoles.contains(l.role))
    .map((l) => l.organiserId)
    .toSet();

/// Public events of the organisers the Firebase user [firebaseUid] is linked
/// to as scrutineer. Empty when the user has no such link.
Future<List<EventsRow>> scrutineerEvents(String firebaseUid) async {
  if (firebaseUid.isEmpty) {
    return [];
  }
  final appUserIds = (await AppUsersTable().queryRows(
    queryFn: (q) => q.eq('firebase_uid', firebaseUid),
  ))
      .map((u) => u.id)
      .whereType<String>()
      .toList();
  if (appUserIds.isEmpty) {
    return [];
  }
  final organiserIds = scrutinyOrganiserIds(await OrganiserUsersTable()
      .queryRows(queryFn: (q) => q.inFilter('app_user_id', appUserIds)));
  if (organiserIds.isEmpty) {
    return [];
  }
  final events = await EventsTable().queryRows(
    queryFn: (q) => q
        .eqOrNull('is_public', true)
        .inFilter('organiser_id', organiserIds.toList()),
  );
  // Tester accounts linked to the demo organiser also see its non-public
  // events (App Review / testing, task RL3). Unchanged for everyone else.
  final demoId = await reviewDemoOrganiserId(firebaseUid);
  if (demoId == null || !organiserIds.contains(demoId)) {
    return events;
  }
  return mergeDemoEvents(
    events,
    await reviewDemoEvents(firebaseUid, demoOrganiserId: demoId),
    demoOrganiserId: demoId,
  );
}
