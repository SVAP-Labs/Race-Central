import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/review_demo.dart';
import 'package:race_central/backend/supabase/supabase.dart';

EventsRow _event(String uid, String org, {bool? isPublic, String? start}) =>
    EventsRow({
      'event_uid': uid,
      'organiser_id': org,
      'is_public': isPublic,
      'eventStartDate': start,
    });

void main() {
  group('demoOrganiserFor', () {
    test('tester with a configured id gets it', () {
      expect(demoOrganiserFor(isTester: true, demoOrganiserId: ' demo '),
          'demo');
    });
    test('not a tester -> null', () {
      expect(demoOrganiserFor(isTester: false, demoOrganiserId: 'demo'),
          isNull);
    });
    test('no id configured -> null', () {
      expect(demoOrganiserFor(isTester: true, demoOrganiserId: null), isNull);
      expect(demoOrganiserFor(isTester: true, demoOrganiserId: '  '), isNull);
    });
  });

  group('flags from Firestore data', () {
    test('only a real true makes a tester', () {
      expect(isTesterFromData({'is_tester': true}), isTrue);
      expect(isTesterFromData({'is_tester': 'true'}), isFalse);
      expect(isTesterFromData({'is_tester': false}), isFalse);
      expect(isTesterFromData({}), isFalse);
      expect(isTesterFromData(null), isFalse);
    });
    test('demo organiser id must be a non-empty string', () {
      expect(demoOrganiserIdFromData({'demo_organiser_id': 'abc'}), 'abc');
      expect(demoOrganiserIdFromData({'demo_organiser_id': ''}), isNull);
      expect(demoOrganiserIdFromData({'demo_organiser_id': 5}), isNull);
      expect(demoOrganiserIdFromData(null), isNull);
    });
  });

  group('mergeDemoEvents', () {
    final public = [
      _event('p1', 'real', isPublic: true, start: '2026-12-01T00:00:00'),
      _event('p2', 'real', isPublic: true, start: '2028-01-01T00:00:00'),
    ];

    test('nothing to add -> same list returned unchanged', () {
      expect(identical(mergeDemoEvents(public, [], demoOrganiserId: 'demo'),
          public), isTrue);
    });

    test('adds the demo organiser non-public events, by start date', () {
      final out = mergeDemoEvents(
        public,
        [_event('d1', 'demo', isPublic: false, start: '2027-12-01T00:00:00')],
        demoOrganiserId: 'demo',
      );
      expect(out.map((e) => e.eventUid), ['p1', 'd1', 'p2']);
    });

    test('never adds another organiser\'s unpublished events', () {
      final out = mergeDemoEvents(
        public,
        [_event('x1', 'real', isPublic: false)],
        demoOrganiserId: 'demo',
      );
      expect(out.map((e) => e.eventUid), ['p1', 'p2']);
    });

    test('no duplicates when a demo event is already public', () {
      final out = mergeDemoEvents(
        [...public, _event('d1', 'demo', isPublic: true)],
        [_event('d1', 'demo', isPublic: true)],
        demoOrganiserId: 'demo',
      );
      expect(out.map((e) => e.eventUid), ['p1', 'p2', 'd1']);
    });

    test('null is_public counts as not public; no date goes last', () {
      final out = mergeDemoEvents(
        public,
        [_event('d2', 'demo')],
        demoOrganiserId: 'demo',
      );
      expect(out.map((e) => e.eventUid), ['p1', 'p2', 'd2']);
    });
  });

  test('reviewDemoOrganiserId: empty uid -> null without Firebase', () async {
    expect(await reviewDemoOrganiserId(''), isNull);
  });

  test('the app never writes the tester flag or the demo setting', () {
    final hits = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.replaceAll('\\', '/').endsWith('backend/review_demo.dart'))
        .where((f) {
      final s = f.readAsStringSync();
      return s.contains("'is_tester'") || s.contains("'demo_organiser_id'");
    }).map((f) => f.path);
    expect(hits, isEmpty);
  });
}
