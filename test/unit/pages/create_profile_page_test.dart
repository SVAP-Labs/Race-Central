// Create Profile (first save after sign-up) in the shared profile layout
// (2026-12-26): the layout is new; the fields, checks, role rule, saving and
// next page are the ones from before. No Firebase / Supabase (the form widget
// itself is only checked as source).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/authentication/edit_profile_auth_2/create_profile_view.dart';
import 'package:race_central/authentication/edit_profile_auth_2/edit_profile_auth2_model.dart';
import 'package:race_central/authentication/profile_form_helpers.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/flutter_flow/form_field_controller.dart';

const _form =
    'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart';
const _page =
    'lib/authentication/auth_2_create_profile/auth2_create_profile_widget.dart';

/// Source without line comments and whitespace.
String _squash(String path) => File(path)
    .readAsLinesSync()
    .where((line) => !line.trimLeft().startsWith('//'))
    .join()
    .replaceAll(RegExp(r'\s+'), '');

void main() {
  late EditProfileAuth2Model model;
  final events = <String>[];

  Future<void> pump(
    WidgetTester tester, {
    String firstName = 'TEST',
    String lastName = 'DRIVER',
    String contact = '1234567890',
    String bloodGroup = '',
    String gender = '',
    DateTime? dob,
    double width = 400,
    double textScale = 1.0,
  }) async {
    events.clear();
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    model = EditProfileAuth2Model()
      ..firstNameTextController = TextEditingController(text: firstName)
      ..firstNameFocusNode = FocusNode()
      ..lastNameTextController = TextEditingController(text: lastName)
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
      ..genderDropDownValueController = FormFieldController<String>(gender);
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
        return CreateProfileView(
          title: 'Create Driver Profile',
          saveText: 'Save & Continue',
          model: model,
          dateOfBirth: dob,
          photo: const Text('photo block'),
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

  testWidgets('every field is there; no back button', (tester) async {
    await pump(tester,
        dob: DateTime(2001, 2, 3), bloodGroup: 'O+', gender: 'MALE');
    for (final text in [
      'Create Driver Profile',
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
      'Save & Continue',
      'Mr.',
      'Feb 3, 2001',
      'O+',
      'MALE',
      'TEST',
      'DRIVER',
      '+91',
      '1234567890',
    ]) {
      expect(find.text(text), findsAtLeastNWidgets(1), reason: text);
    }
    expect(find.byType(TextFormField), findsNWidgets(6));
    expect(find.byType(AppBackButton), findsNothing);
  });

  testWidgets('new user: date and dropdowns ask to select and call the page',
      (tester) async {
    await pump(tester);
    expect(find.text('Select date'), findsOneWidget);
    expect(find.text('Select'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Select date'));
    await tester.tap(find.text('Select date'));
    await tester.tap(find.text('Select').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AB-').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FEMALE').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mr.'));
    await tester.tap(find.text('Mr.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ms.').last);
    await tester.pumpAndSettle();
    expect(events, ['dob', 'blood AB-', 'gender FEMALE', 'title Ms.']);
  });

  testWidgets('Save checks first name, last name and contact number',
      (tester) async {
    await pump(tester, firstName: '', lastName: '', contact: '');
    Future<void> save() async {
      await tester.ensureVisible(find.text('Save & Continue'));
      await tester.tap(find.text('Save & Continue'));
      await tester.pumpAndSettle();
    }

    await save();
    expect(events, ['save false']);
    expect(
        find.text('Name as per Passport/ Govt ID is required'), findsOneWidget);
    expect(find.text('Last Name is required'), findsOneWidget);
    expect(find.text('Contact Number is required'), findsOneWidget);

    model.firstNameTextController!.text = 'AB';
    model.lastNameTextController!.text = 'CD';
    model.primarycontactTextFieldTextController!.text = '1';
    await save();
    expect(events.last, 'save false');
    expect(find.text('Requires at least 3 characters.'), findsNWidgets(2));

    model.firstNameTextController!.text = 'ABC';
    model.lastNameTextController!.text = 'DEF';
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
          lastName: '',
          contact: '',
          gender: 'FEMALE',
          width: width,
          textScale: scale);
      model.formKey.currentState!.validate();
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$width x$scale');
    }
  });

  group('the form widget is unchanged (source pins)', () {
    final src = _squash(_form);

    test('Save: role kept, missing account row added first, same data', () {
      const name = r"'${_model.firstNameTextController.text}"
          r"${_model.lastNameTextController.text}'";
      const contact = r"'${_model.textController3.text}-"
          r"${_model.primarycontactTextFieldTextController.text}'";
      expect(
          src,
          contains('finalroleToSave=currentUserDocument?.role??UserRole.Driver;'
              'awaitensureAppUserRow(firebaseUid:currentUserUid,'
              'email:currentUserEmail,role:roleToSave,);'
              'finaldobValue=dobToSave(picked:_model.datePicked,'
              'stored:currentUserDocument?.dateOfBirth,);'
              'awaitAppUsersTable().update(data:{'
              "'dob':supaSerialize<DateTime>(dobValue),"
              "'age':functions.calculateAge(dobValue),"
              "'bloodGroup':_model.bloodDropDownValue,"
              "'name':$name,"
              "'parentName':_model.parentNameTextController.text,"
              "'parentContact':$contact,"
              "'role':roleToSave.name,"
              "'profileOK':true,"
              "'alternate_email':_model.parentemailTextController.text,"
              "'gender':_model.genderDropDownValue,},"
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
              'role:roleToSave,'
              'dateOfBirth:dobValue,'
              'cuurentAge:functions.calculateAge(dobValue),'
              'bloodGroup:_model.bloodDropDownValue,'
              'parentName:_model.parentNameTextController.text,'
              'emergencyContact:$contact,'
              'supaBaseUID:_model.supabaseQueriedUID?.firstOrNull?.id,'
              'firstName:_model.firstNameTextController.text,'
              'lastName:_model.lastNameTextController.text,'
              'alternateEmail:_model.parentemailTextController.text,'
              'gender:_model.genderDropDownValue,));'));
    });

    test('after saving: message, next page, then splash (picks the home)', () {
      expect(
          src,
          contains("showAppMessage(context,'Profilehasbeenupdated!',"
              'type:AppMessageType.success,'
              'duration:Duration(milliseconds:4000),);'
              'awaitwidget.navigateAction?.call();'
              'context.goNamed(LandingSplashScreenWidget.routeName);}else{'));
    });

    test('form only after the user document loaded; "Try again" reloads', () {
      expect(src, contains('if(_profileLoaded){returnCreateProfileView('));
      expect('CreateProfileView('.allMatches(src), hasLength(1));
      expect(src, contains('waitForUserLoaded(userSource).then('));
      expect(
          src,
          contains("text:'Tryagain',kind:EventButtonKind.primary,"
              'onPressed:()async{safeSetState(()=>_profileLoadFailed=false);'
              '_loadProfile();},'));
      // No way back in any state.
      expect('showBack:false,'.allMatches(src), hasLength(2));
    });

    test('dropdowns and date start at the stored values', () {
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
          contains('_model.genderDropDownValue??='
              "valueOrDefault(currentUserDocument?.gender,''),"));
      expect(
          src,
          contains('dateOfBirth:_model.csDOBDate??'
              'currentUserDocument?.dateOfBirth,'));
    });

    test('the page: back blocked, same title, button and next page', () {
      expect(
          _squash(_page),
          contains('PopScope(canPop:false,child:wrapWithModel('
              'model:_model.editProfileAuth2Model,'
              'updateCallback:()=>safeSetState((){}),'
              'child:EditProfileAuth2Widget('
              "title:'CreateDriverProfile',"
              "confirmButtonText:'Save&Continue',"
              'navigateAction:()async{'
              'context.pushNamed(Auth2ProfileWidget.routeName);},),),)'));
    });
  });
}
