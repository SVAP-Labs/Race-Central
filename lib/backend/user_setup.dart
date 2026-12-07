import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart' show getCurrentTimestamp;

/// Account setup after Firebase signup (task PG, fix A, 2026-11-28).
///
/// Signup writes the Firestore role and the Supabase `app_users` row in
/// separate steps. Each step here is safe to run again, so a signup that
/// failed half-way can be completed by retrying, and the first Create Profile
/// save can add a missing `app_users` row.

/// Role to store for a signing-up user: keeps an existing role (a Scrutineer
/// stays a Scrutineer, rule 4), Driver only when there is none.
UserRole signupRole(UserRole? existing) => existing ?? UserRole.Driver;

/// The `app_users` row written at signup (same fields as before the fix).
Map<String, dynamic> newAppUserRowData({
  required String firebaseUid,
  required String email,
  required UserRole role,
  required DateTime createdAt,
}) =>
    {
      'firebase_uid': firebaseUid,
      'created_at': supaSerializeInstant(createdAt), // timestamptz (B3)
      'emailID': email,
      'role': role.name,
    };

/// Sets email + role on the Firestore user doc (creating the doc if missing)
/// and makes sure the `app_users` row exists. Returns the role stored.
Future<UserRole> completeSignup({
  required String firebaseUid,
  required String email,
}) async {
  final ref = UsersRecord.collection.doc(firebaseUid);
  final snapshot = await ref.get();
  final existingRole =
      snapshot.exists ? UsersRecord.fromSnapshot(snapshot).role : null;
  final role = signupRole(existingRole);
  await ref.set(
    createUsersRecordData(email: email, role: role),
    SetOptions(merge: true),
  );
  await ensureAppUserRow(firebaseUid: firebaseUid, email: email, role: role);
  return role;
}

/// Inserts the user's `app_users` row when there is none yet. Never changes
/// an existing row (`firebase_uid` is unique in the DB).
Future<void> ensureAppUserRow({
  required String firebaseUid,
  required String email,
  required UserRole role,
}) async {
  if (firebaseUid.isEmpty) {
    return;
  }
  final existing = await AppUsersTable().queryRows(
    queryFn: (q) => q.eq('firebase_uid', firebaseUid),
    limit: 1,
  );
  if (existing.isNotEmpty) {
    return;
  }
  try {
    await AppUsersTable().insert(newAppUserRowData(
      firebaseUid: firebaseUid,
      email: email,
      role: role,
      createdAt: getCurrentTimestamp,
    ));
  } on PostgrestException catch (e) {
    // 23505 = unique violation: another call inserted the row meanwhile.
    if (e.code != '23505') {
      rethrow;
    }
  }
}
