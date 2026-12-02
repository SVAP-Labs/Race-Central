// Unsaved-changes warning of the scrutiny forms (user decision 2026-12-02):
// go_router with a dummy form, plus source checks on the 8 forms and the hub.
// No backend.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:race_central/custom_code/widgets/back_button_overrider.dart';
import 'package:race_central/pages/user_pages/unsaved_changes.dart';

int urlBackCalls = 0;

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> with UnsavedChangesMixin {
  bool ticked = false;

  void setNothingToSave() => setState(() => nothingToSave = true);

  @override
  Widget build(BuildContext context) => UnsavedSwipeGuard(
        enabled: hasUnsavedChanges && hasPageBelow(context),
        onSwipe: leavePage,
        child: Scaffold(
          body: Column(
            children: [
              const SizedBox(height: 100.0),
              Text(ticked ? 'ticked' : 'form'),
              TextButton(
                  onPressed: () => editState(() => ticked = true),
                  child: const Text('edit')),
              TextButton(
                  onPressed: () {
                    markSaveStarted();
                    markSaved();
                  },
                  child: const Text('save')),
              TextButton(onPressed: leavePage, child: const Text('arrow')),
              TextButton(
                  onPressed: () => context.go('/other'),
                  child: const Text('submit')),
              BackButtonOverrider(
                width: 1.0,
                height: 1.0,
                canPop: canLeaveFreely,
                onBack: () => leavePage(ifNoPageBelow: () {
                  urlBackCalls++;
                  context.go('/other');
                }),
              ),
            ],
          ),
        ),
      );
}

Future<void> pumpApp(WidgetTester tester,
    {String at = '/', TargetPlatform platform = TargetPlatform.iOS}) async {
  urlBackCalls = 0;
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
          path: '/',
          builder: (c, _) => TextButton(
              onPressed: () => c.push('/form'), child: const Text('home'))),
      GoRoute(path: '/form', builder: (_, __) => const _Form()),
      GoRoute(
          path: '/other',
          builder: (_, __) => const Scaffold(body: Text('other'))),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(
    theme: ThemeData(platform: platform),
    routerConfig: router,
  ));
  await tester.pumpAndSettle();
  if (at == '/') {
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }
  expect(find.text('arrow'), findsOneWidget);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> swipe(WidgetTester tester) async {
  await tester.dragFrom(const Offset(5, 500), const Offset(600, 0));
  await tester.pumpAndSettle();
}

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> arrow(WidgetTester tester) => tapText(tester, 'arrow');

/// Source from the bracket at [open] to its match (strings skipped).
String balanced(String s, int open) {
  var depth = 0;
  String? quote;
  for (var i = open; i < s.length; i++) {
    final c = s[i];
    if (quote != null) {
      if (c == r'\') {
        i++;
      } else if (c == quote) {
        quote = null;
      }
    } else if (c == "'" || c == '"') {
      quote = c;
    } else if (s.startsWith('//', i)) {
      i = s.indexOf('\n', i);
    } else if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c) && --depth == 0) {
      return s.substring(open, i + 1);
    }
  }
  throw StateError('unbalanced');
}

void main() {
  final ways = {'swipe': swipe, 'system back': systemBack, 'arrow': arrow};
  final warning = find.text(kUnsavedChangesTitle);

  ways.forEach((name, leave) {
    testWidgets('$name, nothing edited: leaves without asking', (t) async {
      await pumpApp(t);
      await leave(t);
      expect(warning, findsNothing);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('$name, edited: Stay keeps the form and its edits', (t) async {
      await pumpApp(t);
      await tapText(t, 'edit');
      await leave(t);
      expect(warning, findsOneWidget);
      await tapText(t, 'Stay');
      expect(find.text('ticked'), findsOneWidget);
      await leave(t);
      expect(warning, findsOneWidget);
    });

    testWidgets('$name, edited: Leave goes back exactly one page', (t) async {
      await pumpApp(t);
      await tapText(t, 'edit');
      await leave(t);
      await tapText(t, 'Leave');
      expect(find.text('home'), findsOneWidget);
      expect(find.text('arrow'), findsNothing);
      expect(urlBackCalls, 0);
      expect(t.takeException(), isNull);
    });

    testWidgets('$name, saved after the edit: leaves without asking',
        (t) async {
      await pumpApp(t);
      await tapText(t, 'edit');
      await tapText(t, 'save');
      await leave(t);
      expect(warning, findsNothing);
      expect(find.text('home'), findsOneWidget);
    });
  });

  testWidgets('edit during a running save still asks', (t) async {
    await pumpApp(t);
    await tapText(t, 'edit');
    final state = t.state<_FormState>(find.byType(_Form));
    state.markSaveStarted();
    await tapText(t, 'edit');
    state.markSaved();
    await t.pumpAndSettle();
    await arrow(t);
    expect(warning, findsOneWidget);
  });

  ways.forEach((name, leave) {
    testWidgets('$name, edited but nothing to save: no warning', (t) async {
      await pumpApp(t);
      await tapText(t, 'edit');
      t.state<_FormState>(find.byType(_Form)).setNothingToSave();
      await t.pumpAndSettle();
      await leave(t);
      expect(warning, findsNothing);
      expect(find.text('home'), findsOneWidget);
    });
  });

  test('nothing to save: only a driver without save buttons', () {
    bool f(bool scrutineer, bool? submitted, bool locked) =>
        scrutinyNothingToSave(
            isScrutineer: scrutineer, isSubmited: submitted, locked: locked);
    expect(f(false, false, false), isFalse); // draft
    expect(f(false, true, false), isTrue); // submitted
    expect(f(false, false, true), isTrue); // approved
    expect(f(true, true, false), isFalse); // scrutineer saves any time
    expect(f(true, true, true), isFalse);
  });

  testWidgets('dismissed warning stays on the form', (t) async {
    await pumpApp(t);
    await tapText(t, 'edit');
    await systemBack(t);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(warning, findsNothing);
    expect(find.text('ticked'), findsOneWidget);
  });

  testWidgets('submit (go) with edits never asks', (t) async {
    await pumpApp(t);
    await tapText(t, 'edit');
    await tapText(t, 'submit');
    expect(find.text('other'), findsOneWidget);
    expect(warning, findsNothing);
    expect(urlBackCalls, 0);
  });

  testWidgets('opened by URL: system back runs the fallback', (t) async {
    await pumpApp(t, at: '/form', platform: TargetPlatform.android);
    await systemBack(t);
    expect(urlBackCalls, 1);
    expect(find.text('other'), findsOneWidget);
  });

  testWidgets('opened by URL, edited: asks, then runs the fallback', (t) async {
    await pumpApp(t, at: '/form', platform: TargetPlatform.android);
    await tapText(t, 'edit');
    await systemBack(t);
    expect(warning, findsOneWidget);
    expect(urlBackCalls, 0);
    await tapText(t, 'Leave');
    expect(urlBackCalls, 1);
  });

  testWidgets('opened by URL: a rebuild under an open dialog does not let '
      'back close the app', (t) async {
    await pumpApp(t, at: '/form', platform: TargetPlatform.android);
    final state = t.state<_FormState>(find.byType(_Form));
    showDialog<void>(
        context: state.context, builder: (_) => const Text('dialog'));
    await t.pumpAndSettle();
    state.safeRebuild();
    await t.pumpAndSettle();
    Navigator.of(state.context).pop();
    await t.pumpAndSettle();
    await systemBack(t);
    expect(urlBackCalls, 1);
  });

  group('source', () {
    final forms = [
      for (final dir in [
        'lib/pages/user_pages/01_vehicle_scrutiny_pages',
        'lib/pages/user_pages/02_driver_scruitny_pages'
      ])
        ...Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('_widget.dart'))
            .map((f) => (f.path, f.readAsStringSync())),
    ];

    test('8 forms use the guard', () {
      expect(forms, hasLength(8));
      for (final (path, s) in forms) {
        for (final part in [
          'with UnsavedChangesMixin',
          'UnsavedSwipeGuard(',
          'canPop: canLeaveFreely,',
          'onBack: () => leavePage(ifNoPageBelow:',
          'await leavePage();',
        ]) {
          expect(part.allMatches(s), hasLength(1), reason: '$path: $part');
        }
        expect(
            RegExp(r'void _re(loadRows|freshKartRow)\(\) \{\s*markSaved\(\);')
                .hasMatch(s),
            isTrue,
            reason: path);
      }
    });

    test('every input marks the form as edited', () {
      final ctor = RegExp(r'\b(TextFormField|FlutterFlowDropDown<\s*String>|'
          r'Checkbox(ListTile)?|Switch(ListTile)?(\.adaptive)?)\(');
      for (final (path, s) in forms) {
        final inputs = ctor.allMatches(s).toList();
        expect(inputs.length, greaterThan(15), reason: path);
        for (final m in inputs) {
          final block = balanced(s, m.end - 1);
          // The handler itself, not only a clear icon inside the field.
          expect(
              RegExp(r'onChanged:\s*\(\w+\)(\s*=>|\s*async\s*\{|\s*\{)\s*'
                      r'(if \(driverLocked\) \{\s*return;\s*\}\s*)?'
                      r'(markEdited|editState)\(')
                  .hasMatch(block),
              isTrue,
              reason: '$path:${'\n'.allMatches(s.substring(0, m.start)).length + 1}');
        }
      }
    });

    test('clear icons, Check all, All OK and signature mark it too', () {
      for (final (path, s) in forms) {
        for (final m in RegExp(r'\?\.clear\(\);\s*(\w+)\(').allMatches(s)) {
          expect(m.group(1), 'editState', reason: path);
        }
        final i = s.indexOf('child: ScrutinyCheckAllButton(');
        expect(balanced(s, s.indexOf('(', i)), contains('editState('),
            reason: path);
        final ok = s.indexOf("?.text = 'All OK';");
        if (ok >= 0) {
          expect(s.substring(ok - 300, ok), contains('editState('),
              reason: path);
        }
        expect(
            RegExp(r'(_model\.returnedSignatureCopy\) \{|returned\.isNotEmpty\) \{)'
                    r'\s*markEdited\(\);')
                .allMatches(s),
            hasLength(1),
            reason: path);
      }
      final touring =
          forms.singleWhere((f) => f.$1.contains('touring_vehicle')).$2;
      expect(
          RegExp(r"psMinimumVehicleWeight \?\? ''\)\) \{\s*markEdited\(\);")
              .allMatches(touring),
          hasLength(3));
    });

    test('save start is marked; no warning without a save button', () {
      for (final (path, s) in forms) {
        expect(
            RegExp(r'(_saving|_model\.isBusy) = true;\s*markSaveStarted\(\);')
                .allMatches(s),
            hasLength(1),
            reason: path);
        expect(
            'nothingToSave = scrutinyNothingToSave('.allMatches(s),
            hasLength(1),
            reason: path);
      }
    });

    test('hub: back pops only with a page below', () {
      expect(
          File('lib/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/'
                  'with_a_drop_page_widget.dart')
              .readAsStringSync(),
          contains('canPop: hasPageBelow(context),'));
    });
  });
}

extension on _FormState {
  // ignore: invalid_use_of_protected_member
  void safeRebuild() => setState(() {});
}
