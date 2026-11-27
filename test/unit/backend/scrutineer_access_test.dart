// Tests for lib/backend/supabase/scrutineer_access.dart (OA1).
// Pure part only — no Supabase calls.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/scrutineer_access.dart';
import 'package:race_central/backend/supabase/supabase.dart';

OrganiserUsersRow link(String organiser, String? role) => OrganiserUsersRow({
      'app_user_id': 'u1',
      'organiser_id': organiser,
      'role': role,
    });

void main() {
  test('scrutiny links give organiser access', () {
    expect(
      scrutinyOrganiserIds([
        link('meco', 'scrutiny'),
        link('ra', 'scrutiny'),
      ]),
      {'meco', 'ra'},
    );
  });

  test('other organiser roles and null role give no scrutineer access', () {
    for (final role in [
      'assistant_scrutineer',
      'org_admin',
      'race_control',
      'steward',
      'time_control',
      'viewer',
      'Scrutiny',
      null,
    ]) {
      expect(scrutinyOrganiserIds([link('jk', role)]), isEmpty,
          reason: 'role $role');
    }
  });

  test('no links → no organisers', () {
    expect(scrutinyOrganiserIds([]), isEmpty);
  });

  test('same organiser via several links/app_users is listed once', () {
    expect(
      scrutinyOrganiserIds([
        link('meco', 'scrutiny'),
        link('meco', 'assistant_scrutineer'),
        link('meco', 'org_admin'),
        link('jk', 'viewer'),
      ]),
      {'meco'},
    );
  });

  test('only the role `scrutiny` gives access (case-sensitive)', () {
    expect(kScrutineerOrganiserRoles, {'scrutiny'});
  });

  test('scrutineerEvents with no signed-in uid returns [] without a query',
      () async {
    // Early return happens before any Supabase client access; if it did
    // query, this would throw because Supabase is not initialised in tests.
    expect(await scrutineerEvents(''), isEmpty);
  });
}
