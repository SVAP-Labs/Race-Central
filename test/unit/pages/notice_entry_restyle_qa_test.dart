// QA pins for the AppPage restyle of Notice Board and Entry List (2026-12-23).
// Same data and behaviour as before (CLAUDE.md rule 2): queries, filters,
// order, date format, PDF sheet, keys and '-' fallbacks are pinned on
// whitespace-free source (each pin marked "HEAD" was checked against
// `git show HEAD:` before the restyle). Pumped cases use a null / blank id,
// which never builds a query (no backend).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/pages/user_pages/function_pages/entry_list/entry_card/entry_card_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/entry_list/of_entry_list_page/of_entry_list_page_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/function_pages/notice_board/notice_board_page/notice_board_page_widget.dart';

const _dir = 'lib/pages/user_pages/function_pages';
const _notice =
    '$_dir/notice_board/notice_board_page/notice_board_page_widget.dart';
const _entryList =
    '$_dir/entry_list/of_entry_list_page/of_entry_list_page_widget.dart';
const _entryCard = '$_dir/entry_list/entry_card/entry_card_widget.dart';

String _src(String path) => File(path).readAsStringSync();

/// Source without `//` comments and whitespace.
String _flat(String path) => _src(path)
    .replaceAll(RegExp(r'(?<![:/])//[^\n]*'), '')
    .replaceAll(RegExp(r'\s+'), '');

void _expectAll(String flat, List<String> pins) {
  for (final p in pins) {
    expect(flat, contains(p), reason: p);
  }
}

void _ignoreFontErrors() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final s = details.exceptionAsString();
    if (s.contains('GoogleFonts') || s.contains('google_fonts')) return;
    previous?.call(details);
  };
  addTearDown(() => FlutterError.onError = previous);
}

const _longName =
    'Averyveryverylong Championship Name Round Seven Kari Motor Speedway Final';

void main() {
  group('Notice Board source pins', () {
    test('query: eq(event_id) + order(notice_order); only with an id (HEAD)',
        () {
      _expectAll(_flat(_notice), [
        "EventNoticeboardTable().queryRows(queryFn:(q)=>q.eq('event_id',"
            "widget.eventId!,).order('notice_order'),)",
        'if(hasEventInfoId(widget.eventId)){_noticesFuture=_loadNotices();}',
        'onRetry:()=>safeSetState(()=>_noticesFuture=_loadNotices())',
        'if(_noticesFuture==null){',
      ]);
      expect(RegExp(r'Table\(\)').allMatches(_src(_notice)).length, 1);
      expect(_flat(_notice), isNot(contains('eqOrNull')));
    });

    test('date format, PDF sheet, keys and empty state unchanged (HEAD)', () {
      final flat = _flat(_notice);
      _expectAll(flat, [
        'dateTimeFormat("dd-MM-yh:mma",',
        '.publishedAt)',
        'showModalBottomSheet(isScrollControlled:true,'
            'backgroundColor:Colors.transparent,isDismissible:false,'
            'enableDrag:false,context:context,',
        'returnWebViewAware(',
        'padding:MediaQuery.viewInsetsOf(context),',
        'height:MediaQuery.sizeOf(context).height*0.85,',
        '.then((value)=>safeSetState((){}))',
        'title:kNoticesEmptyTitle,message:kNoticesEmptyMessage',
        'icon:Icons.sticky_note_2_outlined',
      ]);
      expect(
          RegExp(r'AsAPdfWidget\(fileName:\w+\.noticeTitle,fileUrl:\w+\.fileUrl,\)')
              .hasMatch(flat),
          isTrue);
      expect(
          RegExp(r"Key\('Key7w8_\$\{\w+\}_of_\$\{\w+\.length\}'\)")
              .hasMatch(flat),
          isTrue);
      // Each tile shows title, published date and description.
      _expectAll(flat, [
        'title:notices[i].noticeTitle',
        'description:notices[i].noticeDescription',
        'onTap:()=>_openNotice(notices[i])',
      ]);
    });

    test('header subtitle = event name or "-"', () {
      _expectAll(_flat(_notice), [
        'Stringget_eventName=>valueOrDash(widget.eventName);',
        "staticconstString_title='NoticeBoard';",
      ]);
    });

    test('tile: Material > InkWell > Ink (ripple visible), button semantics',
        () {
      final flat = _flat(_notice);
      expect(
          RegExp(r'Material\(color:theme\.secondaryBackground,.*?child:InkWell\(onTap:onTap,child:Ink\(')
              .hasMatch(flat),
          isTrue);
      expect(flat, contains('Semantics(button:true,'));
      // Orange accent replaced by a token badge.
      expect(flat, isNot(contains('0xFFE57F15')));
    });
  });

  group('Entry List source pins', () {
    test(
        'approved entries for event + category, sorted; names in 1 query '
        '(HEAD)', () {
      _expectAll(_flat(_entryList), [
        "EventRegistrationsTable().queryRows(queryFn:(q)=>q.eq('status',"
            "kEntryListStatus,).eq('event_id',widget.eventID!,)"
            ".eq('category',widget.category!,),)",
        'finalentries=entryListRows(rows);',
        'finalids=entryDriverIds(entries);',
        'finalusers=ids.isEmpty?<AppUsersRow>[]:awaitAppUsersTable()'
            ".queryRows(queryFn:(q)=>q.inFilter('id',ids),);",
        'if(u.id!=null)u.id!:u.name,',
        'returnentries;',
        'if(hasEventInfoId(widget.eventID)&&hasEventInfoId(widget.category))'
            '{_entriesFuture=_loadEntries();}',
        'onRetry:()=>safeSetState(()=>_entriesFuture=_loadEntries())',
        'if(_entriesFuture==null){',
      ]);
      expect(RegExp(r'Table\(\)').allMatches(_src(_entryList)).length, 2);
      expect(_flat(_entryList), isNot(contains('eqOrNull')));
      // Dead category dropdown (`if (false)`, E19) removed.
      expect(_flat(_entryList), isNot(contains('if(false)')));
    });

    test('card: same three fields, key, event name / category fallback (HEAD)',
        () {
      final flat = _flat(_entryList);
      expect(
          RegExp(r'compNumber:\w+(\[i\])?\.entryNumber\?\.toString\(\),')
              .hasMatch(flat),
          isTrue);
      expect(
          RegExp(r'name:_driverNames\[\w+(\[i\])?\.driverId\],').hasMatch(flat),
          isTrue);
      expect(RegExp(r'teamName:\w+(\[i\])?\.teamName,').hasMatch(flat), isTrue);
      expect(
          RegExp(r"Key\('Keyo6a_\$\{\w+\}_of_\$\{entryList\.length\}'\)")
              .hasMatch(flat),
          isTrue);
      for (final f in ['eventName', 'category']) {
        expect(
            RegExp("valueOrDefault<String>\\(widget\\.$f,'-',?\\)")
                .allMatches(flat)
                .length,
            greaterThanOrEqualTo(1),
            reason: f);
      }
      _expectAll(flat, [
        "'ConfirmedDrivers'",
        'title:kEntryListEmptyTitle,message:kEntryListEmptyMessage',
        'icon:Icons.people_rounded',
      ]);
    });

    test('entry card keeps its constructor and fallbacks (HEAD)', () {
      _expectAll(_flat(_entryCard), [
        'this.compNumber=compNumber??kMissingValue,'
            'this.name=name??kMissingValue;',
        'valueOrDash(widget.teamName)',
      ]);
      for (final f in ['compNumber', 'name']) {
        expect(
            RegExp('valueOrDefault<String>\\(widget\\.$f,kMissingValue,?\\)')
                .hasMatch(_flat(_entryCard)),
            isTrue,
            reason: f);
      }
    });
  });

  test('tokens only, no web/IO-only imports, no AppBar, built on AppPage', () {
    for (final p in [_notice, _entryList, _entryCard]) {
      final src = _src(p);
      expect(src, isNot(contains('Color(0x')), reason: p);
      expect(src, isNot(contains('dart:io')), reason: p);
      expect(src, isNot(contains('dart:html')), reason: p);
      expect(src, isNot(contains('AppBar(')), reason: p);
    }
    expect(_src(_notice), contains('AppPage('));
    expect(_src(_entryList), contains('AppPage('));
  });

  group('pages without ids: styled missing card at 320 dp, no backend', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(_ignoreFontErrors);

    Future<void> pumpPage(WidgetTester tester, Widget page) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump(const Duration(seconds: 1));
    }

    for (final id in <String?>[null, '  ']) {
      final label = id == null ? 'null' : 'blank';
      testWidgets('Notice Board, id $label, long event name', (tester) async {
        await pumpPage(
            tester, NoticeBoardPageWidget(eventId: id, eventName: _longName));
        expect(tester.takeException(), isNull);
        expect(find.byType(AppPage), findsOneWidget);
        expect(find.text('Notice Board'), findsOneWidget);
        expect(find.text(_longName), findsOneWidget);
        expect(find.byType(EventInfoMissingState), findsOneWidget);
        expect(
            tester.getSize(find.byType(AppBackButton)), const Size(48.0, 48.0));
      });

      testWidgets('Entry List, event id $label', (tester) async {
        await pumpPage(
            tester,
            OfEntryListPageWidget(
                eventID: id, eventName: _longName, category: 'Micro Max'));
        expect(tester.takeException(), isNull);
        expect(find.byType(AppPage), findsOneWidget);
        expect(find.text('Entry List'), findsOneWidget);
        expect(find.text(_longName), findsOneWidget);
        expect(find.byType(EventInfoMissingState), findsOneWidget);
        expect(
            tester.getSize(find.byType(AppBackButton)), const Size(48.0, 48.0));
      });

      testWidgets('Entry List, category $label (event id set)', (tester) async {
        await pumpPage(
            tester,
            OfEntryListPageWidget(
                eventID: 'e1', eventName: 'Event', category: id));
        expect(tester.takeException(), isNull);
        expect(find.byType(EventInfoMissingState), findsOneWidget);
      });
    }

    testWidgets('missing event name -> subtitle "-" on both pages',
        (tester) async {
      await pumpPage(
          tester, const NoticeBoardPageWidget(eventId: null, eventName: null));
      expect(find.text('-'), findsOneWidget);
      await pumpPage(
          tester,
          const OfEntryListPageWidget(
              eventID: null, eventName: '', category: null));
      expect(find.text('-'), findsOneWidget);
    });
  });

  group('EntryCardWidget rendering', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(_ignoreFontErrors);

    Future<void> pumpCard(WidgetTester tester, EntryCardWidget card,
        {double width = 320}) async {
      tester.view.physicalSize = Size(width, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          // AppPage margin 20 + AppCard padding 12 on each side.
          body: Padding(padding: const EdgeInsets.all(32), child: card),
        ),
      ));
      await tester.pump();
    }

    testWidgets('null number / name / team -> "-" x3', (tester) async {
      await pumpCard(tester, const EntryCardWidget());
      expect(tester.takeException(), isNull);
      expect(find.text('-'), findsNWidgets(3));
    });

    testWidgets('empty / blank strings -> "-" (same as before)',
        (tester) async {
      await pumpCard(tester,
          const EntryCardWidget(compNumber: '', name: '', teamName: '   '));
      expect(find.text('-'), findsNWidgets(3));
    });

    testWidgets('long name, team and number at 320 dp: no overflow',
        (tester) async {
      await pumpCard(
          tester,
          const EntryCardWidget(
              compNumber: '123456789',
              name: 'Averyveryverylong Firstname Middlename Surname Junior',
              teamName: 'Extremely Long Racing Team Name Motorsport Academy'));
      expect(tester.takeException(), isNull);
      final name = tester.widget<Text>(
          find.text('Averyveryverylong Firstname Middlename Surname Junior'));
      expect(name.maxLines, 2);
      expect(name.overflow, TextOverflow.ellipsis);
      final team = tester.widget<Text>(
          find.text('Extremely Long Racing Team Name Motorsport Academy'));
      expect(team.overflow, TextOverflow.ellipsis);
      expect(find.text('123456789'), findsOneWidget);
      // Number badge never grows past 72 dp (FittedBox scales the text down).
      final badge = find
          .ancestor(
              of: find.text('123456789'), matching: find.byType(Container))
          .first;
      expect(tester.getSize(badge).width, lessThanOrEqualTo(72.0));
    });

    testWidgets('one semantics label with number, name and team',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCard(tester,
          const EntryCardWidget(compNumber: '7', name: 'A B', teamName: null));
      expect(find.bySemanticsLabel('Number 7, A B, team -'), findsOneWidget);
      handle.dispose();
    });
  });
}
