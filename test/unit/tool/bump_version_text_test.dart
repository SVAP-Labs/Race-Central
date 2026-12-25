// The deploy step that raises the Profile page's version text.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/bump_version_text.dart';

void main() {
  test('app version from pubspec, build number up by one', () {
    expect(nextVersionText('v 1.0.3_B7.25', '1.0.4+14'), 'v 1.0.4_B7.26');
    expect(nextVersionText('v 1.0.4_B7.26', '1.0.4+14'), 'v 1.0.4_B7.27');
    expect(nextVersionText('v 1.0.4_B7.99', '1.0.5'), 'v 1.0.5_B7.100');
  });

  test('unknown shapes stop instead of writing nonsense', () {
    expect(() => nextVersionText('1.0.4', '1.0.4+14'), throwsFormatException);
    expect(() => nextVersionText('v 1.0.3_B7.25', ''), throwsFormatException);
    expect(() => bumpSource('no text here', 'version: 1.0.4+14'),
        throwsFormatException);
  });

  test('works on the real files and changes only the text', () {
    final page =
        File('lib/pages/user_pages/user_profile_page/profile_view.dart')
            .readAsStringSync();
    final (next, from, to) =
        bumpSource(page, File('pubspec.yaml').readAsStringSync());
    expect(to, isNot(from));
    expect(next.replaceFirst("'$to'", "'$from'"), page);
  });
}
