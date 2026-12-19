import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/custom_code/app_update/app_update_policy.dart';

AppUpdateConfig cfg({String min = '0.0.0', String latest = '0.0.0'}) =>
    AppUpdateConfig(
      minRequiredVersion: min,
      latestVersion: latest,
      updateMessage: AppUpdateConfig.defaultUpdateMessage,
      androidStoreUrl: '',
      iosStoreUrl: '',
    );

void main() {
  group('isVersionOlder', () {
    test('compares numerically, part by part', () {
      expect(isVersionOlder('1.0.3', '1.0.4'), isTrue);
      expect(isVersionOlder('1.0.4', '1.0.3'), isFalse);
      expect(isVersionOlder('1.0.9', '1.0.10'), isTrue);
      expect(isVersionOlder('1.9.0', '2.0.0'), isTrue);
    });

    test('equal is not older; missing parts count as 0', () {
      expect(isVersionOlder('1.0.4', '1.0.4'), isFalse);
      expect(isVersionOlder('1.2', '1.2.0'), isFalse);
      expect(isVersionOlder('1.2', '1.2.1'), isTrue);
    });

    test('ignores non-digits inside a part', () {
      expect(parseVersion('1.0.4-beta'), [1, 0, 4]);
      expect(isVersionOlder('v1.0.3', '1.0.4'), isTrue);
    });
  });

  group('decideUpdateLevel', () {
    test('below min -> force (even when also below latest)', () {
      expect(decideUpdateLevel('1.0.3', cfg(min: '1.0.4', latest: '1.0.5')),
          AppUpdateLevel.force);
    });

    test('between min and latest -> optional', () {
      expect(decideUpdateLevel('1.0.4', cfg(min: '1.0.3', latest: '1.0.5')),
          AppUpdateLevel.optional);
    });

    test('at or above latest -> none; defaults never ask', () {
      expect(decideUpdateLevel('1.0.5', cfg(min: '1.0.3', latest: '1.0.5')),
          AppUpdateLevel.none);
      expect(decideUpdateLevel('1.0.4', cfg()), AppUpdateLevel.none);
    });
  });

  group('AppUpdateConfig.fromData', () {
    test('reads the Firestore fields', () {
      final c = AppUpdateConfig.fromData({
        'min_required_version': '1.0.4',
        'latest_version': '1.0.5',
        'update_message': 'Please update.',
        'android_store_url': 'https://play.example/a',
        'ios_store_url': 'https://apps.example/i',
      });
      expect(c.minRequiredVersion, '1.0.4');
      expect(c.latestVersion, '1.0.5');
      expect(c.updateMessage, 'Please update.');
      expect(c.storeUrlFor(isIOS: false), 'https://play.example/a');
      expect(c.storeUrlFor(isIOS: true), 'https://apps.example/i');
    });

    test('missing or wrong-typed fields fall back to safe defaults', () {
      final c = AppUpdateConfig.fromData({'min_required_version': 2});
      expect(c.minRequiredVersion, '0.0.0');
      expect(c.latestVersion, '0.0.0');
      expect(c.updateMessage, AppUpdateConfig.defaultUpdateMessage);
      expect(c.storeUrlFor(isIOS: false), '');
      expect(c.storeUrlFor(isIOS: true), '');
      expect(decideUpdateLevel('1.0.0', c), AppUpdateLevel.none);
    });
  });

  group('shouldCheckOnResume', () {
    final t0 = DateTime(2026, 12, 10, 10);
    test('first check always runs', () {
      expect(shouldCheckOnResume(null, t0), isTrue);
    });
    test('throttled to the interval', () {
      expect(shouldCheckOnResume(t0, t0.add(const Duration(minutes: 4))),
          isFalse);
      expect(shouldCheckOnResume(t0, t0.add(kResumeCheckInterval)), isTrue);
    });
  });

  group('shouldPromptOptional', () {
    final t0 = DateTime(2026, 12, 10, 10);
    test('never prompted -> prompt', () {
      expect(
          shouldPromptOptional(
              latestVersion: '1.0.5',
              lastPromptedVersion: null,
              lastPromptAt: null,
              now: t0),
          isTrue);
    });
    test('same version stays quiet for the quiet period', () {
      bool at(Duration d) => shouldPromptOptional(
          latestVersion: '1.0.5',
          lastPromptedVersion: '1.0.5',
          lastPromptAt: t0,
          now: t0.add(d));
      expect(at(const Duration(hours: 11)), isFalse);
      expect(at(kOptionalPromptQuietPeriod), isTrue);
    });
    test('a newer latest version prompts again at once', () {
      expect(
          shouldPromptOptional(
              latestVersion: '1.0.6',
              lastPromptedVersion: '1.0.5',
              lastPromptAt: t0,
              now: t0.add(const Duration(minutes: 1))),
          isTrue);
    });
  });

  group('AppStoreListing.fromLookup', () {
    test('reads version and link of the first result', () {
      final l = AppStoreListing.fromLookup({
        'resultCount': 1,
        'results': [
          {'version': '1.0.5', 'trackViewUrl': 'https://apps.apple.com/app/x'}
        ],
      });
      expect(l?.version, '1.0.5');
      expect(l?.url, 'https://apps.apple.com/app/x');
    });

    test('not listed / bad data -> null; missing link -> empty url', () {
      expect(AppStoreListing.fromLookup({'resultCount': 0, 'results': []}),
          isNull);
      expect(AppStoreListing.fromLookup({}), isNull);
      expect(
          AppStoreListing.fromLookup({
            'results': [
              {'version': 5}
            ]
          }),
          isNull);
      expect(
          AppStoreListing.fromLookup({
            'results': [
              {'version': '1.0.5'}
            ]
          })?.url,
          '');
    });
  });

  group('decideIosUpdateLevel', () {
    test('App Store unknown -> none (fail open)', () {
      expect(decideIosUpdateLevel('1.0.3', cfg(min: '1.0.5'), null),
          AppUpdateLevel.none);
    });

    test('force only when the App Store has min_required_version', () {
      expect(decideIosUpdateLevel('1.0.3', cfg(min: '1.0.5'), '1.0.5'),
          AppUpdateLevel.force);
      expect(decideIosUpdateLevel('1.0.3', cfg(min: '1.0.5'), '1.0.6'),
          AppUpdateLevel.force);
    });

    test('store behind min: optional if the store is newer, else none', () {
      expect(decideIosUpdateLevel('1.0.3', cfg(min: '1.0.5'), '1.0.4'),
          AppUpdateLevel.optional);
      expect(decideIosUpdateLevel('1.0.4', cfg(min: '1.0.5'), '1.0.4'),
          AppUpdateLevel.none);
    });

    test('optional only when the App Store has a newer version', () {
      expect(decideIosUpdateLevel('1.0.4', cfg(latest: '1.0.5'), '1.0.5'),
          AppUpdateLevel.optional);
      // Firestore raised before Apple approved: don't ask yet.
      expect(decideIosUpdateLevel('1.0.4', cfg(latest: '1.0.5'), '1.0.4'),
          AppUpdateLevel.none);
    });

    test('Firestore says up to date -> none even if the store is newer', () {
      expect(decideIosUpdateLevel('1.0.4', cfg(latest: '1.0.4'), '1.0.5'),
          AppUpdateLevel.none);
    });
  });
}
