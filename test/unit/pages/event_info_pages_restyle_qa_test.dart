// QA pins for the AppPage restyle of Schedule, Race Results, Regulations and
// Live Streaming (2026-12-22). Same data and behaviour as before (CLAUDE.md
// rule 2): queries, filters, order, date format, dropdown reset, messages,
// PDF opening and player config are pinned on whitespace-free source (each
// pin was checked against `git show HEAD:` before the restyle). Pumped cases
// use a null / blank id, which never builds a query (no backend).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/flutter_flow/flutter_flow_theme.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/function_pages/regulations/regulations_page/regulations_page_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/results/race_results/race_results_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/results/result_row/result_row_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/schedule/schedule_page/schedule_page_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/videoplayer/streaming_page/streaming_page_widget.dart';

const _dir = 'lib/pages/user_pages/function_pages';
const _schedule = '$_dir/schedule/schedule_page/schedule_page_widget.dart';
const _results = '$_dir/results/race_results/race_results_widget.dart';
const _resultRow = '$_dir/results/result_row/result_row_widget.dart';
const _regulations =
    '$_dir/regulations/regulations_page/regulations_page_widget.dart';
const _streaming =
    '$_dir/videoplayer/streaming_page/streaming_page_widget.dart';

String _src(String path) => File(path).readAsStringSync();

/// Source without `//` comments and whitespace, so formatting and comment
/// changes don't break the pins.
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

void main() {
  group('Schedule source pins', () {
    test('query: eq(eventID), isPublished, order(order); only with an id', () {
      _expectAll(_flat(_schedule), [
        "PdfScheduleTable().queryRows(queryFn:(q)=>q.eq('eventID',"
            "widget.eventID!,).eqOrNull('isPublished',true,).order('order'),)",
        'if(hasEventInfoId(widget.eventID)){_scheduleFuture=_loadSchedule();}',
        'onRetry:()=>safeSetState(()=>_scheduleFuture=_loadSchedule())',
        'if(_scheduleFuture==null){',
      ]);
      expect(RegExp(r'Table\(\)').allMatches(_src(_schedule)).length, 1);
    });

    test('event name, date format, PDF viewer and missing-doc tap unchanged',
        () {
      _expectAll(_flat(_schedule), [
        'valueOrDefault<String>(widget.eventName,kMissingValue,)',
        'dateTimeFormat("yMMMd",row.eventDate)',
        ':kMissingValue',
        'isUsableLink(row.scheduleLink)',
        'networkPath:row.scheduleLink!.trim()',
        'height:MediaQuery.sizeOf(context).height*0.6',
        'horizontalScroll:false',
        'kScheduleDocMissingMessage,type:AppMessageType.info',
        "'Documentnotavailableyet.'",
        'title:kScheduleEmptyTitle,message:kScheduleEmptyMessage',
      ]);
      // Dead Share / Print block (`if (false)`) removed.
      expect(_flat(_schedule), isNot(contains('if(false)')));
    });
  });

  group('Race Results source pins', () {
    test('event gate, categories, races and search queries unchanged', () {
      _expectAll(_flat(_results), [
        "EventsTable().queryRows(queryFn:(q)=>q.eq('event_uid',"
            'widget.eventID!,),limit:1,)',
        "EventCategoriesTable().queryRows(queryFn:(q)=>q.eq('event_id',"
            "widget.eventID!,).order('category_order',ascending:true),)",
        "EventRacesTable().queryRows(queryFn:(q)=>q.eq('event_id',"
            "widget.eventID!,).eq('category_id',categoryId,),)",
        "EventRacesTable().queryRows(queryFn:(q)=>q.eq('event_id',"
            "widget.eventID!,).eq('category_id',_model.categoryDropdownValue!,)"
            ".eq('race_name',_model.raceDropdownValue!,),)",
        "RaceResultsTable().queryRows(queryFn:(q)=>q.eq('race_id',raceId,)"
            ".order('finish_position',ascending:true),)",
        'if(hasEventInfoId(widget.eventID)){_eventFuture=_loadEvent();}',
        '_categoriesFuture??=_loadCategories();',
      ]);
      expect(RegExp(r'Table\(\)').allMatches(_src(_results)).length, 5);
      expect(_flat(_results), isNot(contains('eqOrNull')));
    });

    test('search guard, messages and dropdown reset logic unchanged', () {
      _expectAll(_flat(_results), [
        'if(_searching){return;}',
        'resultsSearchBlockMessage(categoryId:_model.categoryDropdownValue,'
            'raceName:_model.raceDropdownValue,)',
        'showAppMessage(context,kResultsRaceNotFoundMessage,'
            'type:AppMessageType.info)',
        'showAppMessage(context,kResultsLoadFailedMessage)',
        // E2: a new category clears the race and the shown results.
        'if(val==_model.categoryDropdownValue){return;}'
            '_model.categoryDropdownValue=val;'
            '_model.raceDropdownValue=null;'
            '_model.raceDropdownValueController=null;'
            '_model.psResultsFetchec=[];'
            '_searched=false;',
        r"key:ValueKey('races-${_model.categoryDropdownValue}')",
        'safeSetState(()=>_racesFuture=null)',
        'safeSetState(()=>_categoriesFuture=_loadCategories())',
        'onRetry:_retryAll',
        'onPressed:_searchResults',
        'categories.map((e)=>e.id).withoutNulls.toList()',
        'categories.map((e)=>e.categoryName).toList()',
        'races.map((e)=>e.raceName).toList()',
        'safeSetState(()=>_model.raceDropdownValue=val)',
        'title:kResultsNoneTitle,message:kResultsNoneMessage',
        'title:kResultsChooseTitle,message:kResultsChooseMessage',
      ]);
    });

    test('result rows: same fields (rank, driver, team "-", comp no)', () {
      _expectAll(_flat(_results), [
        'rank:drivers[i].finishPosition',
        'driver:drivers[i].driverName',
        "team:'-'",
        'compNo:drivers[i].entryNumber?.toString()',
        "'POS/DRIVER'",
        "'Comp.No'",
        "'OfficialClassification*'",
      ]);
    });
  });

  group('Regulations source pins', () {
    test('query on chship_ref_id ordered by docu_order; only with an id', () {
      _expectAll(_flat(_regulations), [
        "YenRegulationsTable().queryRows(queryFn:(q)=>q.eq('chship_ref_id',"
            "widget.championshipId!,).order('docu_order',ascending:true),)",
        'if(hasEventInfoId(widget.championshipId)){'
            '_regulationsFuture=_loadRegulations();}',
        'onRetry:()=>safeSetState(()=>_regulationsFuture=_loadRegulations())',
      ]);
      expect(RegExp(r'Table\(\)').allMatches(_src(_regulations)).length, 1);
    });

    test('a card opens the same PDF sheet (85%, not dismissible, no drag)', () {
      _expectAll(_flat(_regulations), [
        'showModalBottomSheet(isScrollControlled:true,'
            'backgroundColor:Colors.transparent,isDismissible:false,'
            'enableDrag:false,',
        'WebViewAware(',
        'height:MediaQuery.sizeOf(context).height*0.85',
        'AsAPdfWidget(fileName:item.docuTitle,fileUrl:item.decuLink,)',
        '.then((value)=>safeSetState((){}))',
        'onTap:()=>_openDocument(docs[i])',
        'title:docs[i].docuTitle',
        "'SportingandTechnicalRegulations'",
        'title:kRegulationsEmptyTitle,message:kRegulationsEmptyMessage',
      ]);
    });
  });

  group('Live Streaming source pins', () {
    test('event query, link checks and channel button unchanged', () {
      _expectAll(_flat(_streaming), [
        "EventsTable().queryRows(queryFn:(q)=>q.eq('event_uid',"
            'widget.eventID!,),limit:1,)',
        'if(hasEventInfoId(widget.eventID)){_eventFuture=_loadEvent();}',
        'isUsableLink(rawStreamingLink)&&'
            'youtubeVideoIdFromUrl(rawStreamingLink!)!=null',
        'title:kStreamMissingTitle,message:kStreamMissingMessage',
        'launchEventInfoLink(context,event?.eventYTChannel,'
            'missingMessage:kChannelMissingMessage,)',
        "'WatchonYouTubeChannel'",
        'color:theme.error',
      ]);
      expect(_src(_streaming), isNot(contains('0xFFFF0000')));
      expect(_flat(_streaming), isNot(contains('if(false)')));
    });

    test('player config and full-screen wrapper unchanged', () {
      _expectAll(_flat(_streaming), [
        'returnYoutubeFullScreenWrapper(',
        'FlutterFlowYoutubePlayer(url:streamingLink,',
        'autoPlay:false,looping:true,mute:true,showControls:true,'
            'showFullScreen:true,strictRelatedVideos:true,',
      ]);
    });
  });

  group('all four pages', () {
    test('route names / paths unchanged', () {
      expect(SchedulePageWidget.routeName, 'schedulePage');
      expect(SchedulePageWidget.routePath, '/schedule');
      expect(RaceResultsWidget.routeName, 'raceResults');
      expect(RaceResultsWidget.routePath, '/raceResults');
      expect(RegulationsPageWidget.routeName, 'regulationsPage');
      expect(RegulationsPageWidget.routePath, '/Regulations');
      expect(StreamingPageWidget.routeName, 'streamingPage');
      expect(StreamingPageWidget.routePath, '/streamingPage');
    });

    test('built on AppPage; no dart:io / dart:html; no new hard-coded colours',
        () {
      for (final p in [_schedule, _results, _regulations, _streaming]) {
        final src = _src(p);
        expect(src, contains('AppPage('), reason: p);
        expect(src, isNot(contains('dart:io')), reason: p);
        expect(src, isNot(contains('dart:html')), reason: p);
        expect(src, isNot(contains('AppBar(')), reason: p);
        final colours = RegExp(r'Color\(0x[0-9A-Fa-f]+\)')
            .allMatches(src)
            .map((m) => m.group(0))
            .toSet();
        // Only the player's drop shadow (already there before) is allowed.
        expect(colours.difference({'Color(0x33000000)'}), isEmpty, reason: p);
      }
      expect(_src(_resultRow), isNot(contains('Color(0x')));
    });
  });

  group('pages without an id: styled missing card, no backend', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(_ignoreFontErrors);

    final pages = <String, Widget Function(String?)>{
      'Schedule': (id) => SchedulePageWidget(eventName: 'Event', eventID: id),
      'Race Results': (id) => RaceResultsWidget(eventID: id),
      'Regulations': (id) => RegulationsPageWidget(championshipId: id),
      'Live Streaming': (id) => StreamingPageWidget(eventID: id),
    };

    for (final entry in pages.entries) {
      for (final id in <String?>[null, '  ']) {
        testWidgets(
            '${entry.key}, id ${id == null ? 'null' : 'blank'}: header, '
            '48 dp back, missing card on 320 dp', (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(home: entry.value(id)));
          await tester.pump(const Duration(seconds: 1));

          expect(tester.takeException(), isNull);
          expect(find.byType(AppPage), findsOneWidget);
          expect(find.text(entry.key), findsOneWidget);
          expect(find.byType(EventInfoMissingState), findsOneWidget);
          expect(tester.getSize(find.byType(AppBackButton)),
              const Size(48.0, 48.0));
        });
      }
    }
  });

  group('ResultRowWidget rendering', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(_ignoreFontErrors);

    Future<void> pumpRow(WidgetTester tester, ResultRowWidget row,
        {double width = 320}) async {
      tester.view.physicalSize = Size(width, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(20), child: row),
        ),
      ));
      await tester.pump();
    }

    BoxDecoration decorationOf(WidgetTester tester, Finder f) =>
        tester.widget<Container>(f).decoration! as BoxDecoration;

    Finder badge() => find
        .ancestor(of: find.text('1'), matching: find.byType(Container))
        .first;

    Finder rowBox() => find
        .descendant(
            of: find.byType(ResultRowWidget), matching: find.byType(Container))
        .first;

    testWidgets('podium: gold badge and gold tint', (tester) async {
      await pumpRow(
          tester,
          const ResultRowWidget(
              rank: 1, isPodium: true, driver: 'Driver A', compNo: '12'));
      final ctx = tester.element(find.byType(ResultRowWidget));
      final theme = FlutterFlowTheme.of(ctx);
      expect(decorationOf(tester, badge()).color, theme.primary);
      expect(decorationOf(tester, rowBox()).color,
          theme.primary.withValues(alpha: 0.14));
      expect(find.text('Driver A'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(
          find.bySemanticsLabel('Position 1, Driver A, competition number 12'),
          findsOneWidget);
    });

    testWidgets('not podium: alternate badge on primaryBackground',
        (tester) async {
      await pumpRow(
          tester,
          const ResultRowWidget(
              rank: 1, isPodium: false, driver: 'Driver B', compNo: '7'));
      final ctx = tester.element(find.byType(ResultRowWidget));
      final theme = FlutterFlowTheme.of(ctx);
      expect(decorationOf(tester, badge()).color, theme.alternate);
      expect(decorationOf(tester, rowBox()).color, theme.primaryBackground);
    });

    testWidgets('default isPodium stays true (constructor unchanged)',
        (tester) async {
      expect(const ResultRowWidget().isPodium, isTrue);
    });

    testWidgets('long driver name at 320 dp: 2 lines, ellipsis, no overflow',
        (tester) async {
      await pumpRow(
          tester,
          const ResultRowWidget(
              rank: 18,
              isPodium: false,
              driver: 'Averyveryverylong Firstname Middlename Surname Junior',
              compNo: '123'));
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(
          find.text('Averyveryverylong Firstname Middlename Surname Junior'));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
    });
  });

  test('podium = finishing positions 1-3 only (missing, 0, negative never)',
      () {
    expect(isPodiumPosition(1), isTrue);
    expect(isPodiumPosition(3), isTrue);
    expect(isPodiumPosition(4), isFalse);
    expect(isPodiumPosition(0), isFalse);
    expect(isPodiumPosition(-1), isFalse);
    expect(isPodiumPosition(null), isFalse);
  });
}
