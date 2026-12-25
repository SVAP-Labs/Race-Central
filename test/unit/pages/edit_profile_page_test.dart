// Edit Profile on the shared page template (2026-12-26): the layout is new, the
// fields, checks and saving are the ones from before. Back returns to Profile
// (user, same day). No Firebase / Supabase (the page itself is only checked as
// source).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:race_central/authentication/auth_2_edit_profile/auth2_edit_profile_model.dart';
import 'package:race_central/authentication/auth_2_edit_profile/edit_profile_view.dart';
import 'package:race_central/authentication/profile_form_helpers.dart';
import 'package:race_central/flutter_flow/form_field_controller.dart';
import 'package:race_central/index.dart' show UserProfilePageWidget;

const _path =
    'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart';

String _squash(String path) =>
    File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), '');

void main() {
  late Auth2EditProfileModel model;
  final events = <String>[];

  Future<void> pump(
    WidgetTester tester, {
    String firstName = 'TEST',
    String contact = '1234567890',
    String bloodGroup = 'O+',
    String gender = 'MALE',
    DateTime? dob,
    double width = 400,
    double textScale = 1.0,
  }) async {
    events.clear();
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    model = Auth2EditProfileModel()
      ..psDOB = dob
      ..firstNameTextController = TextEditingController(text: firstName)
      ..firstNameFocusNode = FocusNode()
      ..lastNameTextController = TextEditingController(text: 'DRIVER')
      ..lastNameFocusNode = FocusNode()
      ..textController3 = TextEditingController(text: '+91')
      ..textFieldFocusNode = FocusNode()
      ..primarycontactTextFieldTextController =
          TextEditingController(text: contact)
      ..primarycontactTextFieldFocusNode = FocusNode()
      ..parentNameTextController = TextEditingController()
      ..parentNameFocusNode = FocusNode()
      ..parentemailTextController = TextEditingController()
      ..parentemailFocusNode = FocusNode()
      ..dropDownValueController =
          FormFieldController<String>(kProfileDefaultTitle)
      ..bloodDropDownValueController = FormFieldController<String>(bloodGroup)
      ..genderValueController = FormFieldController<String>(gender);
    addTearDown(model.dispose);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: Builder(builder: (context) {
        model.initState(context);
        return EditProfileView(
          model: model,
          photo: const Text('photo block'),
          onBack: () => events.add('back'),
          onTitleChanged: (v) => events.add('title $v'),
          onPickDateOfBirth: () => events.add('dob'),
          onBloodGroupChanged: (v) => events.add('blood $v'),
          onGenderChanged: (v) => events.add('gender $v'),
          onSave: () async =>
              events.add('save ${model.formKey.currentState!.validate()}'),
        );
      }),
    ));
    await tester.pump();
  }

  Finder field(TextEditingController? controller) => find
      .byWidgetPredicate((w) => w is TextField && w.controller == controller);

  testWidgets('every field is there with the stored value', (tester) async {
    await pump(tester, dob: DateTime(2001, 2, 3));
    for (final text in [
      'photo block',
      'Title',
      'First Name',
      'Last Name',
      'Date Of Birth',
      'Blood Group',
      'Gender',
      'Code',
      'Contact Number',
      'Parent / Guardian Name',
      'Parent / Alternate e-mail',
      'Save Changes',
      'Mr.',
      'Feb 3, 2001',
      'O+',
      'MALE',
      'TEST',
      'DRIVER',
      '1234567890',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(TextFormField), findsNWidgets(6));
  });

  testWidgets('nothing stored: boxes ask to select', (tester) async {
    await pump(tester, bloodGroup: '', gender: '');
    expect(find.text('Select date'), findsOneWidget);
    expect(find.text('Select'), findsNWidgets(2));
  });

  testWidgets('back, date and dropdowns call the page', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.ensureVisible(find.text('Select date'));
    await tester.tap(find.text('Select date'));
    await tester.tap(find.text('O+'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AB-').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('MALE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FEMALE').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mr.'));
    await tester.tap(find.text('Mr.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ms.').last);
    await tester.pumpAndSettle();
    expect(events, ['back', 'dob', 'blood AB-', 'gender FEMALE', 'title Ms.']);
  });

  testWidgets('Save checks the first name and the contact number',
      (tester) async {
    await pump(tester, firstName: '', contact: '');
    Future<void> save() async {
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
    }

    await save();
    expect(events, ['save false']);
    expect(
        find.text('Name as per Passport/ Govt ID is required'), findsOneWidget);
    expect(find.text('Contact Number is required'), findsOneWidget);

    model.firstNameTextController!.text = 'AB';
    model.primarycontactTextFieldTextController!.text = '1';
    await save();
    expect(events.last, 'save false');
    expect(find.text('Requires at least 3 characters.'), findsOneWidget);

    model.firstNameTextController!.text = 'ABC';
    await save();
    expect(events.last, 'save true');
  });

  testWidgets('typed text: names in capitals, parent words, e-mail as typed',
      (tester) async {
    await pump(tester);
    Future<String> type(TextEditingController? c, String text) async {
      await tester.ensureVisible(field(c));
      await tester.enterText(field(c), text);
      return c!.text;
    }

    expect(await type(model.firstNameTextController, 'ab cd'), 'AB CD');
    expect(await type(model.lastNameTextController, 'ef'), 'EF');
    expect(await type(model.parentNameTextController, 'gh ij'), 'Gh Ij');
    expect(await type(model.parentemailTextController, 'a@example.com'),
        'a@example.com');
    // The country code stops at 5 characters.
    expect(await type(model.textController3, '+123456'), '+1234');
  });

  testWidgets('no overflow: small phone and tablet, large text',
      (tester) async {
    for (final (width, scale) in [
      (320.0, 1.0),
      (320.0, 2.0),
      (360.0, 1.3),
      (900.0, 2.0),
    ]) {
      await pump(tester,
          firstName: '',
          contact: '',
          gender: 'FEMALE',
          dob: DateTime(2001, 12, 30),
          width: width,
          textScale: scale);
      model.formKey.currentState!.validate();
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$width x$scale');
    }
  });

  group('back returns to Profile', () {
    // Home -> Profile -> Edit Profile, as the nav bar and Profile open them.
    Future<GoRouter> open(WidgetTester tester, {bool direct = false}) async {
      final router = GoRouter(
        initialLocation: direct ? '/edit' : '/',
        routes: [
          GoRoute(path: '/', builder: (_, __) => const Text('home')),
          GoRoute(
            path: '/profile',
            name: UserProfilePageWidget.routeName,
            builder: (_, __) => const Text('profile'),
          ),
          GoRoute(
            path: '/edit',
            builder: (_, __) => BackToProfile(
              builder: (back) => Scaffold(
                body: TextButton(onPressed: back, child: const Text('arrow')),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      if (!direct) {
        router.push('/profile');
        await tester.pumpAndSettle();
        router.push('/edit');
      }
      await tester.pumpAndSettle();
      expect(find.text('arrow'), findsOneWidget);
      return router;
    }

    for (final (name, back) in <(String, Future<void> Function(WidgetTester))>[
      ('header arrow', (tester) => tester.tap(find.text('arrow'))),
      ('phone back', (tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('$name closes only this page', (tester) async {
        final router = await open(tester);
        await back(tester);
        await tester.pumpAndSettle();
        expect(find.text('profile'), findsOneWidget);
        expect(find.text('arrow'), findsNothing);
        // The Profile that was open, with Home still below it.
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('$name after a refresh or direct link', (tester) async {
        await open(tester, direct: true);
        await back(tester);
        await tester.pumpAndSettle();
        expect(find.text('profile'), findsOneWidget);
        expect(find.text('arrow'), findsNothing);
      });
    }
  });

  group('the page is unchanged (source pins)', () {
    final src = _squash(_path);

    test('back is BackToProfile in every state (loading, failed, form)', () {
      expect(src, contains('child:BackToProfile(builder:_page),'));
      expect('onBack:back,'.allMatches(src), hasLength(3));
      expect(src, isNot(contains('goNamed(')));
      expect(src, isNot(contains('PopScope(')));
    });

    test('form only after the user document loaded', () {
      expect(src, contains('if(_profileLoaded){returnEditProfileView('));
      expect('EditProfileView('.allMatches(src), hasLength(1));
      expect(src, contains('waitForUserLoaded(userSource).then('));
    });

    test('Save writes the same data to Supabase and Firestore', () {
      const name = r"'${_model.firstNameTextController.text}"
          r"${_model.lastNameTextController.text}'";
      const contact = r"'${_model.textController3.text}-"
          r"${_model.primarycontactTextFieldTextController.text}'";
      expect(
          src,
          contains('awaitAppUsersTable().update(data:{'
              "'dob':supaSerialize<DateTime>(_model.psDOB),"
              "'age':functions.calculateAge(_model.psDOB),"
              "'bloodGroup':_model.bloodDropDownValue,"
              "'name':$name,"
              "'parentName':_model.parentNameTextController.text,"
              "'parentContact':$contact,"
              "'alternate_email':_model.parentemailTextController.text,"
              "'gender':_model.genderValue,},"
              "matchingRows:(rows)=>rows.eqOrNull('firebase_uid',"
              'currentUserReference?.id,),);'));
      expect(
          src,
          contains('awaitcurrentUserReference!.update(createUsersRecordData('
              'displayName:$name,'));
      expect(
          src,
          contains('lastActiveTime:getCurrentTimestamp,'
              'title:_model.dropDownValue,'
              'dateOfBirth:_model.psDOB,'
              'cuurentAge:functions.calculateAge(_model.psDOB),'
              'bloodGroup:_model.bloodDropDownValue,'
              'parentName:_model.parentNameTextController.text,'
              'emergencyContact:$contact,'
              'firstName:_model.firstNameTextController.text,'
              'lastName:_model.lastNameTextController.text,'
              'alternateEmail:_model.parentemailTextController.text,'
              'gender:_model.genderValue,));'));
    });

    test('dropdowns start at the stored values', () {
      expect(
          src,
          contains('_model.dropDownValue??='
              'profileTitleInitial(currentUserDocument?.title);'));
      expect(
          src,
          contains('_model.bloodDropDownValue??='
              "valueOrDefault(currentUserDocument?.bloodGroup,''),"));
      expect(
          src,
          contains('_model.genderValue??='
              "valueOrDefault(currentUserDocument?.gender,''),"));
    });
  });
}
