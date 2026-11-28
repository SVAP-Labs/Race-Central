// ensureAppUserRow (lib/backend/user_setup.dart, PG fix A 2026-11-28):
// an empty uid must return before touching Supabase (SupaFlow is never
// initialised in tests, so any client access would throw).

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/backend/user_setup.dart';

void main() {
  test('empty firebase uid: no query, no insert', () async {
    await expectLater(
      ensureAppUserRow(firebaseUid: '', email: 'a@b.com', role: UserRole.Driver),
      completes,
    );
  });

  test('created_at is serialised the Supabase way (pins signup row)', () {
    final row = newAppUserRowData(
      firebaseUid: 'u',
      email: 'e@x.com',
      role: UserRole.Scruitneer,
      createdAt: DateTime.utc(2026, 11, 28, 10, 30),
    );
    expect(row['role'], 'Scruitneer', reason: 'persisted spelling kept');
    expect(DateTime.parse(row['created_at'] as String).toUtc(),
        DateTime.utc(2026, 11, 28, 10, 30));
  });
}
