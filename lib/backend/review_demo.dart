import 'package:cloud_firestore/cloud_firestore.dart';

import '/backend/supabase/supabase.dart';

/// App Review / testing demo setup (task RL3, user decision 2026-11-30).
///
/// Tester accounts (Firestore `users/{uid}.is_tester == true`, set by hand in
/// the Firebase console) also see the NON-public events of ONE demo organiser,
/// whose id is in the Firestore `app_version` doc field `demo_organiser_id`.
/// Real organisers' unpublished events are never shown to anyone. With the
/// flag or the setting missing, every list is exactly as before.
///
/// The app never writes `is_tester` or `demo_organiser_id`.
const kTesterField = 'is_tester';
const kDemoOrganiserField = 'demo_organiser_id';

/// Same doc that `forceUpdateCheck` reads (first doc as fallback).
const kAppConfigDocId = '8MiwZ1QDmRuL2bwExTy0';

/// The demo organiser id to use for this user, or null when demo events must
/// not be shown (not a tester, or no demo organiser configured).
String? demoOrganiserFor({required bool isTester, String? demoOrganiserId}) {
  final id = demoOrganiserId?.trim() ?? '';
  return isTester && id.isNotEmpty ? id : null;
}

/// Reads the `is_tester` flag from a users doc map. Only a real `true` counts.
bool isTesterFromData(Map<String, dynamic>? data) => data?[kTesterField] == true;

/// Reads `demo_organiser_id` from the app config map (string only).
String? demoOrganiserIdFromData(Map<String, dynamic>? data) {
  final v = data?[kDemoOrganiserField];
  return v is String && v.trim().isNotEmpty ? v.trim() : null;
}

/// [publicEvents] plus the [demoEvents] that are not public and belong to
/// [demoOrganiserId], ordered by start date (no date last). When nothing is
/// added, [publicEvents] is returned unchanged (same list, same order).
List<EventsRow> mergeDemoEvents(
  List<EventsRow> publicEvents,
  List<EventsRow> demoEvents, {
  required String demoOrganiserId,
}) {
  final known = publicEvents.map((e) => e.eventUid).toSet();
  final extra = demoEvents
      .where((e) =>
          e.organiserId == demoOrganiserId &&
          e.isPublic != true &&
          !known.contains(e.eventUid))
      .toList();
  if (extra.isEmpty) {
    return publicEvents;
  }
  final merged = [...publicEvents, ...extra];
  merged.sort((a, b) {
    final da = a.eventStartDate;
    final db = b.eventStartDate;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  });
  return merged;
}

/// The demo organiser id for the Firebase user [firebaseUid], or null.
/// Never throws: any error means "no demo events".
Future<String?> reviewDemoOrganiserId(String firebaseUid) async {
  if (firebaseUid.isEmpty) {
    return null;
  }
  try {
    final db = FirebaseFirestore.instance;
    final user = await db.collection('users').doc(firebaseUid).get();
    if (!isTesterFromData(user.data())) {
      return null;
    }
    final versions = db.collection('app_version');
    Map<String, dynamic>? config;
    final byId = await versions.doc(kAppConfigDocId).get();
    if (byId.exists) {
      config = byId.data();
    } else {
      final first = await versions.limit(1).get();
      if (first.docs.isNotEmpty) config = first.docs.first.data();
    }
    return demoOrganiserFor(
      isTester: true,
      demoOrganiserId: demoOrganiserIdFromData(config),
    );
  } catch (_) {
    return null;
  }
}

/// The demo organiser's non-public events for a tester; empty otherwise.
/// Never throws.
Future<List<EventsRow>> reviewDemoEvents(String firebaseUid,
    {String? demoOrganiserId}) async {
  try {
    final id = demoOrganiserId ?? await reviewDemoOrganiserId(firebaseUid);
    if (id == null) {
      return [];
    }
    final rows = await EventsTable().queryRows(
      queryFn: (q) => q.eq('organiser_id', id),
    );
    return rows.where((e) => e.isPublic != true).toList();
  } catch (_) {
    return [];
  }
}
