import '/auth/firebase_auth/auth_util.dart';
import '/authentication/profile_form_helpers.dart';
import '/components/app_empty_state.dart';
import '/components/app_file_upload.dart';
import '/components/app_file_upload_presets.dart';
import '/components/app_message.dart';
import '/components/app_page.dart';
import '/components/app_skeleton.dart';
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/flutter_flow/nav/role_guard.dart'
    show UserRoleSource, waitForUserLoaded;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'auth2_edit_profile_model.dart';
import 'edit_profile_view.dart';
export 'auth2_edit_profile_model.dart';

/// Edit Profile: loads the user, picks the photo and date of birth, and saves.
/// The layout is in `edit_profile_view.dart`.
class Auth2EditProfileWidget extends StatefulWidget {
  const Auth2EditProfileWidget({super.key});

  static String routeName = 'auth_2_EditProfile';
  static String routePath = '/EditProfile';

  @override
  State<Auth2EditProfileWidget> createState() => _Auth2EditProfileWidgetState();
}

class _Auth2EditProfileWidgetState extends State<Auth2EditProfileWidget> {
  late Auth2EditProfileModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => Auth2EditProfileModel());

    // The form is filled once from the Firestore user document. After a web
    // refresh / direct URL it may not be loaded yet: wait for it (same wait
    // as RoleGate) instead of starting with empty fields that Save would
    // write back as blanks (PR1 E3).
    final userSource = UserRoleSource.firestore();
    if (userSource.isLoaded()) {
      _fillFromUserDocument();
    } else {
      waitForUserLoaded(userSource).then((loaded) {
        if (!mounted) {
          return;
        }
        safeSetState(() {
          if (loaded) {
            _fillFromUserDocument();
          } else {
            _profileLoadFailed = true;
          }
        });
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  /// True once the form has been filled from the loaded user document; the
  /// form (and its Save button) is only built after that.
  bool _profileLoaded = false;

  /// The user document did not load in time (e.g. no Firestore user doc).
  bool _profileLoadFailed = false;

  /// Fills the controllers, dropdowns and DOB once from [currentUserDocument].
  void _fillFromUserDocument() {
    if (_profileLoaded) {
      return;
    }
    _profileLoaded = true;
    _model.psDOB = currentUserDocument?.dateOfBirth;
    _model.dropDownValue ??= profileTitleInitial(currentUserDocument?.title);

    _model.firstNameTextController ??= TextEditingController(
        text: valueOrDefault(currentUserDocument?.firstName, ''));
    _model.firstNameFocusNode ??= FocusNode();

    _model.lastNameTextController ??= TextEditingController(
        text: valueOrDefault(currentUserDocument?.lastName, ''));
    _model.lastNameFocusNode ??= FocusNode();

    _model.textController3 ??= TextEditingController(
        text: valueOrDefault<String>(
      (String var1) {
        return var1.split('-').first;
      }(valueOrDefault(currentUserDocument?.emergencyContact, '')),
      '+91',
    ));
    _model.textFieldFocusNode ??= FocusNode();

    _model.primarycontactTextFieldTextController ??= TextEditingController(
        text: (String var1) {
      return var1.split('-').last;
    }(valueOrDefault(currentUserDocument?.emergencyContact, '')));
    _model.primarycontactTextFieldFocusNode ??= FocusNode();

    _model.parentNameTextController ??= TextEditingController(
        text: valueOrDefault(currentUserDocument?.parentName, ''));
    _model.parentNameFocusNode ??= FocusNode();

    _model.parentemailTextController ??= TextEditingController(
        text: valueOrDefault(currentUserDocument?.alternateEmail, ''));
    _model.parentemailFocusNode ??= FocusNode();

    _model.dropDownValueController ??=
        FormFieldController<String>(_model.dropDownValue);
    _model.bloodDropDownValueController ??= FormFieldController<String>(
      _model.bloodDropDownValue ??=
          valueOrDefault(currentUserDocument?.bloodGroup, ''),
    );
    _model.genderValueController ??= FormFieldController<String>(
      _model.genderValue ??= valueOrDefault(currentUserDocument?.gender, ''),
    );
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Scrutineers return to their own landing page; everyone else keeps going to
  /// the events list.
  void _goBack() {
    if (currentUserDocument?.role == UserRole.Scruitneer) {
      context.goNamed(ScruitneerLandingWidget.routeName);
    } else {
      context.goNamed(UserEventsListPageWidget.routeName);
    }
  }

  Future<void> _pickDateOfBirth() async {
    final _dobFirstDate = DateTime(1900);
    final _dobLastDate = getCurrentTimestamp;
    final _datePickedDate = await showDatePicker(
      context: context,
      // Opens at the saved/selected DOB.
      initialDate: dobPickerInitialDate(
        current: _model.psDOB,
        today: _dobLastDate,
        firstDate: _dobFirstDate,
        lastDate: _dobLastDate,
      ),
      firstDate: _dobFirstDate,
      lastDate: _dobLastDate,
      builder: (context, child) {
        return wrapInMaterialDatePickerTheme(
          context,
          child!,
          headerBackgroundColor: FlutterFlowTheme.of(context).primary,
          headerForegroundColor: FlutterFlowTheme.of(context).info,
          headerTextStyle: FlutterFlowTheme.of(context).headlineLarge.override(
                font: GoogleFonts.interTight(
                  fontWeight: FontWeight.w600,
                  fontStyle:
                      FlutterFlowTheme.of(context).headlineLarge.fontStyle,
                ),
                fontSize: 32.0,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
                fontStyle: FlutterFlowTheme.of(context).headlineLarge.fontStyle,
              ),
          pickerBackgroundColor:
              FlutterFlowTheme.of(context).secondaryBackground,
          pickerForegroundColor: FlutterFlowTheme.of(context).primaryText,
          selectedDateTimeBackgroundColor: FlutterFlowTheme.of(context).primary,
          selectedDateTimeForegroundColor: FlutterFlowTheme.of(context).info,
          actionButtonForegroundColor: FlutterFlowTheme.of(context).primaryText,
          iconSize: 24.0,
        );
      },
    );

    // Cancel keeps the current DOB (PR1 E2).
    if (_datePickedDate != null) {
      _model.datePicked = dobAfterPicker(
        picked: _datePickedDate,
        current: _model.datePicked,
      );
    }
    _model.psDOB = dobAfterPicker(
      picked: _datePickedDate,
      current: _model.psDOB,
    );
    safeSetState(() {});
  }

  Future<void> _save() async {
    if (_model.formKey.currentState == null ||
        !_model.formKey.currentState!.validate()) {
      return;
    }
    if (((_model.uploadedFileUrl_uploadData8ss != '') ||
            (currentUserPhoto != '')) &&
        ((_model.datePicked != null) ||
            (currentUserDocument?.dateOfBirth != null)) &&
        ((_model.bloodDropDownValue != null &&
                _model.bloodDropDownValue != '') ||
            (valueOrDefault(currentUserDocument?.bloodGroup, '') != '')) &&
        (valueOrDefault<bool>(
              _model.genderValue != null && _model.genderValue != '',
              false,
            ) ||
            valueOrDefault<bool>(
              valueOrDefault(currentUserDocument?.gender, '') != '',
              false,
            ))) {
      await AppUsersTable().update(
        data: {
          'dob': supaSerialize<DateTime>(_model.psDOB),
          'age': functions.calculateAge(_model.psDOB),
          'bloodGroup': _model.bloodDropDownValue,
          'name':
              '${_model.firstNameTextController.text} ${_model.lastNameTextController.text}',
          'parentName': _model.parentNameTextController.text,
          'parentContact':
              '${_model.textController3.text}-${_model.primarycontactTextFieldTextController.text}',
          'alternate_email': _model.parentemailTextController.text,
          'gender': _model.genderValue,
        },
        matchingRows: (rows) => rows.eqOrNull(
          'firebase_uid',
          currentUserReference?.id,
        ),
      );
      // updateUserInfo

      await currentUserReference!.update(createUsersRecordData(
        displayName:
            '${_model.firstNameTextController.text} ${_model.lastNameTextController.text}',
        photoUrl: _model.uploadedFileUrl_uploadData8ss != ''
            ? _model.uploadedFileUrl_uploadData8ss
            : currentUserPhoto,
        lastActiveTime: getCurrentTimestamp,
        title: _model.dropDownValue,
        dateOfBirth: _model.psDOB,
        cuurentAge: functions.calculateAge(_model.psDOB),
        bloodGroup: _model.bloodDropDownValue,
        parentName: _model.parentNameTextController.text,
        emergencyContact:
            '${_model.textController3.text}-${_model.primarycontactTextFieldTextController.text}',
        firstName: _model.firstNameTextController.text,
        lastName: _model.lastNameTextController.text,
        alternateEmail: _model.parentemailTextController.text,
        gender: _model.genderValue,
      ));
      if (!mounted) return;
      showAppMessage(
        context,
        'Profile has been updated!',
        type: AppMessageType.success,
        duration: Duration(milliseconds: 4000),
      );
    } else {
      showAppMessage(
        context,
        'Profile Photo / DOB / Blood Group / Gender Missing !!',
        type: AppMessageType.error,
        duration: Duration(milliseconds: 4000),
      );
    }

    safeSetState(() {});
  }

  // UP1: shared upload block; pick/upload rules in the preset.
  Widget _photo() => AuthUserStreamWidget(
        builder: (context) => AppFileUpload(
          spec: kEditProfilePhotoUpload,
          // New upload, else the stored photo (same rule as Save).
          url: _model.uploadedFileUrl_uploadData8ss != ''
              ? _model.uploadedFileUrl_uploadData8ss
              : currentUserPhoto,
          onUploaded: (url, file) {
            safeSetState(() {
              _model.uploadedLocalFile_uploadData8ss = file;
              _model.uploadedFileUrl_uploadData8ss = url;
            });
          },
        ),
      );

  Widget _page() {
    if (_profileLoaded) {
      return EditProfileView(
        model: _model,
        photo: _photo(),
        onBack: _goBack,
        onTitleChanged: (val) => safeSetState(() => _model.dropDownValue = val),
        onPickDateOfBirth: _pickDateOfBirth,
        onBloodGroupChanged: (val) =>
            safeSetState(() => _model.bloodDropDownValue = val),
        onGenderChanged: (val) => safeSetState(() => _model.genderValue = val),
        onSave: _save,
      );
    }
    if (_profileLoadFailed) {
      return AppPage.message(
        title: 'Edit Profile',
        onBack: _goBack,
        message: const AppEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Profile not loaded',
          message:
              'We could not load your profile. Please check your connection and open this page again.',
        ),
      );
    }
    return AppPage.loading(
      title: 'Edit Profile',
      onBack: _goBack,
      skeleton: const AppSkeletonList(padding: EdgeInsets.zero),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PopScope(
        canPop: false,
        child: _page(),
      ),
    );
  }
}
