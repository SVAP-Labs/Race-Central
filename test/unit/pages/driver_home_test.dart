// Driver Home and Events redesign (2026-12-21): what the pages show, the data
// each button passes on, and the layouts on small phones, large text and web.
// No Supabase/Firebase: rows are built from maps.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/driver_entries.dart';
import 'package:race_central/backend/supabase/driver_events.dart';
import 'package:race_central/backend/supabase/event_codes.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/components/app_nav_bar.dart';
import 'package:race_central/components/event_visuals.dart';
import 'package:race_central/index.dart';
import 'package:race_central/pages/components/driver_nav_bar/driver_nav_bar_widget.dart';
import 'package:race_central/pages/guest_pages/guest_events_page/guest_events_page_widget.dart';
import 'package:race_central/pages/user_pages/driver_home_page/driver_home_widgets.dart';
import 'package:race_central/pages/user_pages/driver_home_page/event_code_card.dart';
import 'package:race_central/pages/user_pages/event_actions.dart';
import 'package:race_central/pages/user_pages/event_details/event_details_widget.dart';
import 'package:race_central/pages/user_pages/event_display.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/event_registration_guard.dart';
import 'package:race_central/pages/user_pages/user_events_list_page/event_cards.dart';
import 'package:race_central/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart';

/// 21 Dec 2026, 12:00 IST.
final _now = DateTime.utc(2026, 12, 21, 6, 30);

EventsRow _event(
  String id, {
  String? start = '2090-01-09',
  String? end = '2090-01-10',
  String? regStart,
  String? regEnd = '2090-01-08',
  String type = 'Karting',
  String? name,
}) =>
    EventsRow({
      'event_uid': id,
      'event_championship': 'c-$id',
      'event_name': name ?? 'Event $id',
      'eventType': type,
      'eventStartDate': start,
      'eventEndDate': end,
      'eventRegStartDate': regStart,
      'eventRegEndDate': regEnd,
      'raceEventLocation': 'Track name, City',
    });

DriverEntry _entry(String status, EventsRow? event) => DriverEntry(
      EventRegistrationsRow({
        'event_id': event?.eventUid,
        'driver_id': 'd1',
        'category': 'Senior',
        'teamName': 'Team',
        'status': status,
      }),
      event,
    );

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: child),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('GoogleFonts') ||
          details.exceptionAsString().contains('google_fonts')) {
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  });

  group('eventDateRange', () {
    test('same month, two months, two years, one day, missing', () {
      expect(eventDateRange(DateTime(2027, 1, 9), DateTime(2027, 1, 10)),
          '9 – 10 Jan 2027');
      expect(eventDateRange(DateTime(2027, 1, 30), DateTime(2027, 2, 2)),
          '30 Jan – 2 Feb 2027');
      expect(eventDateRange(DateTime(2026, 12, 31), DateTime(2027, 1, 2)),
          '31 Dec 2026 – 2 Jan 2027');
      expect(eventDateRange(DateTime(2027, 1, 9), DateTime(2027, 1, 9)),
          '9 Jan 2027');
      expect(eventDateRange(DateTime(2027, 1, 9), null), '9 Jan 2027');
      expect(eventDateRange(null, DateTime(2027, 1, 9)), isNull);
    });
  });

  group('event status and order', () {
    final openLate = _event('late',
        start: '2027-03-01', end: '2027-03-02', regEnd: '2027-02-20');
    final openSoon = _event('soon',
        start: '2027-01-09', end: '2027-01-10', regEnd: '2027-01-08');
    final closed = _event('closed',
        start: '2026-12-26', end: '2026-12-27', regEnd: '2026-12-20');
    final over = _event('over',
        start: '2026-12-19', end: '2026-12-20', regEnd: '2026-12-19');
    final older = _event('older',
        start: '2026-11-01', end: '2026-11-02', regEnd: '2026-10-30');
    final all = [older, over, closed, openSoon, openLate];
    List<String?> ids(List<EventsRow> l) => l.map((e) => e.eventUid).toList();

    test('an event is over the day after its last day (IST)', () {
      expect(eventFinished(over, now: _now), isTrue);
      expect(eventFinished(over, now: DateTime.utc(2026, 12, 20, 18, 29)),
          isFalse);
      expect(eventFinished(EventsRow({}), now: _now), isFalse);
    });

    test('labels follow the Register rule', () {
      expect(eventStatusLabel(openSoon, now: _now), 'Registration Open');
      expect(eventStatusLabel(closed, now: _now),
          kUpcomingRegistrationClosedLabel);
      expect(eventStatusLabel(over, now: _now), 'Completed');
      expect(
          eventStatusLabel(
              _event('n', regStart: '2026-12-22', regEnd: '2027-01-08'),
              now: _now),
          'Registration Opens 22 Dec 2026');
      // Dates the wrong way round: never promise an opening that can't come.
      expect(
          eventStatusLabel(
              _event('w', regStart: '2027-01-15', regEnd: '2026-12-20'),
              now: _now),
          kUpcomingRegistrationClosedLabel);
    });

    test('banner: open first, no finished events, limited', () {
      expect(ids(featuredEvents(all, now: _now)), ['soon', 'late', 'closed']);
      expect(ids(featuredEvents(all, now: _now, limit: 1)), ['soon']);
      expect(featuredEvents([over], now: _now), isEmpty);
    });

    test('list: current first, finished last (latest first), none lost', () {
      expect(ids(currentEventsFirst(all, now: _now)),
          ['closed', 'soon', 'late', 'over', 'older']);
    });
  });

  group('raceDayEntry', () {
    final past = _event('past', start: '2026-12-19', end: '2026-12-20');
    final next = _event('next', start: '2027-01-09', end: '2027-01-10');
    final far = _event('far', start: '2027-05-01', end: '2027-05-02');
    String? pick(List<DriverEntry> entries, {String? chosen}) =>
        raceDayEntry(entries, chosenEventId: chosen, now: _now)
            ?.event
            ?.eventUid;

    test('only approved entries with an event count', () {
      expect(pick([]), isNull);
      expect(
          pick([
            _entry('submitted', next),
            _entry('pending_submission', next),
            _entry('rejected', next),
            _entry('approved', null),
          ]),
          isNull);
    });

    test('chosen event, else the next one, else the latest', () {
      final entries = [
        _entry('approved', far),
        _entry('approved', past),
        _entry('approved', next),
      ];
      expect(pick(entries), 'next');
      expect(pick(entries, chosen: 'far'), 'far');
      expect(pick(entries, chosen: 'past'), 'next');
      expect(pick([_entry('approved', past)]), 'past');
    });
  });

  // Same names and values as the buttons passed before the redesign.
  group('entryFormRoute keeps the form data', () {
    final registration = EventRegistrationsRow({
      'event_id': 'e1',
      'driver_id': 'd1',
      'category': 'Senior',
    });
    EventsRow event(String type) => EventsRow({
          'event_uid': 'e1',
          'eventType': type,
          'eventBanner': 'banner.png',
          'evenLateFeeDate': '2027-01-04',
          'event_pColour': '#0A47A2',
          'event_pText': '#FFFFFF',
          'PaymentQR': 'qr.png',
          'event_notes': 'note',
          'note_enable': true,
        });
    // 'l' = local date, as serializeParam writes it.
    final late = 'l${DateTime(2027, 1, 4).millisecondsSinceEpoch}';
    const common = {
      'eventID': 'e1',
      'driverID': 'd1',
      'category': 'Senior',
      'banner': 'banner.png',
      'eventpColour': '#0A47A2',
      'eventpText': '#FFFFFF',
    };

    test('IAME', () {
      for (final readOnly in [true, false]) {
        expect(
            entryFormRoute(registration, event('Karting_IAME'),
                    readOnly: readOnly)!
                .params,
            {...common, 'lateFeeDate': late, 'paymentQR': 'qr.png'});
      }
    });

    test('JK: read-only only when viewing a submitted entry', () {
      for (final readOnly in [true, false]) {
        expect(
            entryFormRoute(registration, event('Racing'), readOnly: readOnly)!
                .params,
            {...common, 'enableNote': 'false', 'isReadOnly': '$readOnly'});
      }
    });

    test('MECO', () {
      expect(
          entryFormRoute(registration, event('Karting'), readOnly: false)!
              .params,
          {
            ...common,
            'lateFeeDate': late,
            'eventNote': 'note',
            'enableNote': 'true',
          });
    });

    test('empty event fields are left out, not sent as text', () {
      final params = entryFormRoute(
              registration, EventsRow({'eventType': 'Karting'}),
              readOnly: false)!
          .params;
      expect(params, {'eventID': 'e1', 'driverID': 'd1', 'category': 'Senior'});
    });
  });

  group('event cards', () {
    testWidgets('open: Register and View; closed: View only', (tester) async {
      await _pump(tester, UpcomingEventCard(event: _event('a')));
      expect(find.text('Registration Open'), findsOneWidget);
      expect(find.text('Register Now'), findsOneWidget);
      expect(find.text('View Event'), findsOneWidget);

      await _pump(
          tester, UpcomingEventCard(event: _event('b', regEnd: '2020-01-01')));
      expect(find.text(kUpcomingRegistrationClosedLabel), findsOneWidget);
      expect(find.text('Register Now'), findsNothing);
      expect(find.text('View Event'), findsOneWidget);
    });

    testWidgets('registration status decides the label and button',
        (tester) async {
      const cases = {
        'approved': ('Approved', 'Go to Race Day'),
        'submitted': ('Submitted', 'View Registration'),
        'rejected': ('Rejected / Withdrawn', null),
        'pending_submission': ('Not Submitted Yet', 'Continue Registration'),
      };
      for (final MapEntry(key: status, value: (label, button))
          in cases.entries) {
        await _pump(
            tester, RegisteredEventCard(entry: _entry(status, _event('a'))));
        expect(find.text(label), findsOneWidget, reason: status);
        expect(find.text('Team'), findsOneWidget, reason: status);
        expect(find.byType(EventButton),
            button == null ? findsNothing : findsOneWidget,
            reason: status);
        if (button != null) {
          expect(find.text(button), findsOneWidget, reason: status);
        }
      }
    });

    testWidgets('unfinished entry after the deadline: no button',
        (tester) async {
      await _pump(
          tester,
          RegisteredEventCard(
              entry: _entry(
                  'pending_submission', _event('a', regEnd: '2020-01-01'))));
      expect(find.text(kRegistrationClosedLabel), findsOneWidget);
      expect(find.byType(EventButton), findsNothing);
    });

    testWidgets('before the opening date: no Register, no Continue',
        (tester) async {
      final event = _event('a', regStart: '2090-01-01');
      const label = 'Registration Opens 1 Jan 2090';
      await _pump(tester, UpcomingEventCard(event: event));
      expect(find.text(label), findsOneWidget);
      expect(find.text('Register Now'), findsNothing);
      expect(find.text('View Event'), findsOneWidget);

      await _pump(tester,
          RegisteredEventCard(entry: _entry('pending_submission', event)));
      expect(find.text(label), findsOneWidget);
      expect(find.byType(EventButton), findsNothing);

      await _pump(
          tester,
          FeaturedEventsBanner(
            events: [event],
            scroll: ScrollController(),
            onRegister: (_) async {},
            onView: (_) async {},
          ));
      expect(find.text(label), findsOneWidget);
      expect(find.text('Register Now'), findsNothing);
    });

    testWidgets('missing event row: no card', (tester) async {
      await _pump(tester, RegisteredEventCard(entry: _entry('approved', null)));
      expect(find.byType(EventPhoto), findsNothing);
    });
  });

  group('event codes (EV1)', () {
    const access = EventAccess(
      openChampionshipIds: {'c-open'},
      unlocked: [
        UnlockedChampionship(
            code: 'ABCD26', championshipId: 'c-mine', name: 'Championship'),
      ],
    );
    final events = [
      _event('open'),
      _event('mine'),
      _event('other'),
      _event('registered'),
    ];
    List<String?> ids(List<EventsRow> l) => l.map((e) => e.eventUid).toList();

    test('typed codes: spaces and small letters are fine', () {
      expect(normalizeEventCode(' iame 2026 '), 'IAME2026');
      expect(isEventCodeFormat('IAME-2026'), isTrue);
      expect(isEventCodeFormat('RMC'), isTrue);
      expect(isEventCodeFormat(''), isFalse);
      expect(isEventCodeFormat('IAME%'), isFalse);
      expect(isEventCodeFormat('AB,CD)'), isFalse);
    });

    test('visible: no code needed, code entered or registered', () {
      expect(ids(access.visible(events, registeredEventIds: {'registered'})),
          ['open', 'mine', 'registered']);
      expect(ids(access.visible(events)), ['open', 'mine']);
    });

    test('registrations that fail to load hide nothing else', () async {
      expect(await registeredEventIdsFrom(Future.error(Exception('offline'))),
          isEmpty);
      expect(
          await registeredEventIdsFrom(
              Future.value([_entry('approved', _event('x')).registration])),
          {'x'});
    });

    testWidgets('box: shows the problem, clears after success, removes',
        (tester) async {
      String? answer = 'Not valid';
      final typed = <String>[];
      UnlockedChampionship? removed;
      await _pump(
          tester,
          SingleChildScrollView(
            child: EventCodeCard(
              unlocked: access.unlocked,
              onAdd: (code) async {
                typed.add(code);
                return answer;
              },
              onRemove: (c) => removed = c,
            ),
          ),
          size: const Size(320, 640),
          textScale: 1.3);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'abcd');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Not valid'), findsOneWidget);
      expect(find.text('abcd'), findsOneWidget);

      answer = null;
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Not valid'), findsNothing);
      expect(find.text('abcd'), findsNothing);
      expect(typed, ['abcd', 'abcd']);

      await tester.tap(find.byTooltip('Remove ABCD26'));
      expect(removed?.code, 'ABCD26');
    });
  });

  group('View Event sheet', () {
    EventsRow event({String? timing = 'https://timing'}) => EventsRow({
          'event_uid': 'e1',
          'event_name': 'A Long National Racing Championship Name Round 10',
          'event_championship': 'c1',
          'track_details': 't1',
          'eventLiveTimingLink': timing,
          'eventStartDate': '2090-01-09',
          'eventEndDate': '2090-01-10',
        });

    // Same pages and values as the buttons passed before the redesign.
    testWidgets('each button opens its page with the same data', (tester) async {
      final pages = {
        'Schedule': (
          SchedulePageWidget.routeName,
          {'eventName': event().eventName, 'eventID': 'e1'}
        ),
        'Track Info': (TrackdetailsWidget.routeName, {'trackID': 't1'}),
        'Race Results': (RaceResultsWidget.routeName, {'eventID': 'e1'}),
        'Regulations': (
          RegulationsPageWidget.routeName,
          {'championshipId': 'c1'}
        ),
        'Live Stream': (StreamingPageWidget.routeName, {'eventID': 'e1'}),
        // Live Timing hidden on View Details (user 2026-12-23), see below.
      };
      Map<String, String>? got;
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, __) =>
              Scaffold(body: EventDetailsContent(event: event())),
        ),
        for (final (name, _) in pages.values)
          GoRoute(
            path: '/$name',
            name: name,
            builder: (_, state) {
              got = state.uri.queryParameters;
              return Text('page $name');
            },
          ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.byType(ElevatedButton), findsNWidgets(pages.length));
      for (final MapEntry(key: label, value: (name, params))
          in pages.entries) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text('page $name'), findsOneWidget, reason: label);
        expect(got, params, reason: label);
        router.pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'Live Timing hidden on View Details even with a link (user 2026-12-23)',
        (tester) async {
      expect(kShowLiveTimingInEventDetails, isFalse);
      await _pump(tester, EventDetailsContent(event: event()));
      expect(find.text('Live Timing'), findsNothing);
      expect(find.byType(ElevatedButton), findsNWidgets(5));
    });

    test('Race Day keeps its Live Timing button (user 2026-12-23)', () {
      final src = File(
              'lib/pages/user_pages/user_home_page/user_home_page_widget.dart')
          .readAsStringSync();
      expect(src, contains('LiveTimingViewWidget.routeName'));
      expect(src, isNot(contains('kShowLiveTimingInEventDetails')));
    });

    testWidgets('no live timing link: no button; missing texts show -',
        (tester) async {
      for (final link in [null, '']) {
        await _pump(tester, EventDetailsContent(event: event(timing: link)));
        expect(find.text('Live Timing'), findsNothing);
        expect(find.byType(ElevatedButton), findsNWidgets(5));
      }
      await _pump(tester, EventDetailsContent(event: EventsRow({})));
      expect(tester.takeException(), isNull);
      expect(find.text('-'), findsNWidgets(2));
    });

    for (final size in const [Size(320, 640), Size(844, 390), Size(1400, 900)]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('opens, fits and closes: $size ${scale}x', (tester) async {
          await _pump(
              tester,
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => MediaQuery(
                      data: MediaQuery.of(context),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: size.height * 0.9),
                        child: EventDetailsContent(event: event()),
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
              size: size,
              textScale: scale);
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('9 – 10 Jan 2090'), findsOneWidget);
          await tester.ensureVisible(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          expect(find.byType(EventDetailsContent), findsNothing);
        });
      }
    }
  });

  group('guest page', () {
    for (final (size, scale) in [
      (const Size(320, 640), 1.0),
      (const Size(320, 640), 2.0),
      (const Size(1400, 900), 1.0),
    ]) {
      testWidgets('all events, login only, no overflow: $size ${scale}x',
          (tester) async {
        var logins = 0;
        await _pump(
            tester,
            GuestEventsContent(
              events: [
                _event('a'),
                _event('b', regEnd: '2020-01-01'),
                _event('over',
                    start: '2020-01-01', end: '2020-01-02', regEnd: null),
              ],
              onLogin: () => logins++,
            ),
            size: size,
            textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.byType(EventCard), findsNWidgets(3));
        for (final text in [
          'Register Now',
          'View Event',
          'Registration Open',
          kUpcomingRegistrationClosedLabel,
          'Completed',
        ]) {
          expect(find.text(text), findsNothing, reason: text);
        }
        await tester.tap(find.text('Log in'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Log in to Register').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Log in to Register').first);
        await tester.pumpAndSettle();
        expect(logins, 2);
      });
    }

    testWidgets('no events', (tester) async {
      await _pump(tester, GuestEventsContent(events: const [], onLogin: () {}));
      expect(tester.takeException(), isNull);
      expect(find.text('No events yet'), findsOneWidget);
    });
  });

  group('layouts', () {
    const sizes = [Size(320, 640), Size(390, 844), Size(1400, 900)];
    final long = _event('long',
        name: 'A Very Long National Racing Championship Event Name 2026 '
            'Round 10 With Even More Words');

    var codeTaps = 0;
    Widget home(List<EventsRow> events, ScrollController scroll) =>
        SingleChildScrollView(
          controller: scroll,
          child: Column(children: [
            FeaturedEventsBanner(
              events: events,
              scroll: scroll,
              onEventCode: () => codeTaps++,
              onRegister: (_) async {},
              onView: (_) async {},
            ),
            HomeSectionHeader(
              title: 'Race Day',
              subtitle: long.eventName!,
              linkLabel: 'Open',
              onLink: () {},
            ),
            RaceDayShortcutGrid(onOpen: (_) {}),
          ]),
        );

    for (final size in sizes) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('no overflow at $size, text ${scale}x', (tester) async {
          final scroll = ScrollController();
          addTearDown(scroll.dispose);
          await _pump(tester, home([long, _event('b')], scroll),
              size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          // The name stays below the logo.
          final logo = tester.getRect(find.byType(BrandLogo));
          final pill = tester.getRect(find.text('Registration Open').first);
          expect(pill.top, greaterThan(logo.bottom));
          // The code button is beside the logo, on the first screen.
          final code = tester.getRect(find.text('Event Code'));
          expect(code.left, greaterThan(logo.right));
          expect(code.right, lessThan(size.width));
          expect(pill.top, greaterThan(code.bottom));
          codeTaps = 0;
          await tester.tap(find.text('Event Code'));
          expect(codeTaps, 1);

          await _pump(
              tester,
              home([_event('n', regStart: '2090-01-01', name: long.eventName)],
                  scroll),
              size: size,
              textScale: scale);
          expect(tester.takeException(), isNull);

          await _pump(tester, home(const [], scroll),
              size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(tester.getRect(find.text('No events open right now')).top,
              greaterThan(tester.getRect(find.byType(BrandLogo)).bottom));

          await _pump(
              tester,
              SingleChildScrollView(
                child: Column(children: [
                  UpcomingEventCard(event: long),
                  RegisteredEventCard(
                      entry: _entry('pending_submission',
                          _event('x', regEnd: '2020-01-01'))),
                  SizedBox(
                    height: 90.0 + 110.0 * scale,
                    child: EventRailCard(event: long, onTap: () {}),
                  ),
                ]),
              ),
              size: size,
              textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('bottom bar: 4 tabs fit on a 320 px phone', (tester) async {
      await _pump(tester, const DriverNavBarWidget(current: DriverTab.home),
          size: const Size(320, 640), textScale: 1.3);
      expect(tester.takeException(), isNull);
      for (final label in ['Home', 'Events', 'Race', 'Profile']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.widget<AppNavBar>(find.byType(AppNavBar)).currentIndex, 0);
    });

    testWidgets('swiping the banner shows and acts on the next event',
        (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      EventsRow? registered;
      await _pump(
          tester,
          SingleChildScrollView(
            controller: scroll,
            child: FeaturedEventsBanner(
              events: [_event('a'), _event('b')],
              scroll: scroll,
              onRegister: (e) async => registered = e,
              onView: (_) async {},
            ),
          ));
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Event b'), findsOneWidget);
      await tester.tap(find.text('Register Now'));
      await tester.pumpAndSettle();
      expect(registered?.eventUid, 'b');
    });

    testWidgets('Events header switches tabs', (tester) async {
      final controller = TabController(length: 2, vsync: tester);
      addTearDown(controller.dispose);
      await _pump(tester, EventsHeader(controller: controller),
          size: const Size(320, 640), textScale: 1.3);
      expect(tester.takeException(), isNull);
      // Registered is the first tab (user 2026-12-22).
      expect(tester.getCenter(find.text('Registered')).dx,
          lessThan(tester.getCenter(find.text('Upcoming')).dx));
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      expect(controller.index, 1);
    });
  });
}
