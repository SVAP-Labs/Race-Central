import '/auth/firebase_auth/auth_util.dart';
import '/authentication/profile_form_helpers.dart';
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/backend/user_setup.dart';
import '/components/app_empty_state.dart';
import '/components/app_file_upload.dart';
import '/components/app_file_upload_presets.dart';
import '/components/app_message.dart';
import '/components/app_page.dart';
import '/components/app_skeleton.dart';
import '/components/event_visuals.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/flutter_flow/nav/role_guard.dart'
    show UserRoleSource, waitForUserLoaded;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_profile_view.dart';
import 'edit_profile_auth2_model.dart';
export 'edit_profile_auth2_model.dart';

/// The Create Profile form (first save after sign-up): loads the user, picks
/// the photo and date of birth, saves and moves on. The layout is in
/// `create_profile_view.dart`.
class EditProfileAuth2Widget extends StatefulWidget {
  const EditProfileAuth2Widget({
    super.key,
    String? title,
    String? confirmButtonText,
    required this.navigateAction,
  })  : this.title = title ?? 'Edit Profile',
        this.confirmButtonText = confirmButtonText ?? 'Save Changes';

  final String title;
  final String confirmButtonText;
  final Future Function()? navigateAction;

  @override
  State<EditProfileAuth2Widget> createState() => _EditProfileAuth2WidgetState();
}

class _EditProfileAuth2WidgetState extends State<EditProfileAuth2Widget> {
  late EditProfileAuth2Model _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => EditProfileAuth2Model());

    // The form is filled once from the Firestore user document. After a web
    // refresh / direct URL it may not be loaded yet: wait for it (same wait
    // as RoleGate and Edit Profile) instead of starting with empty fields and
    // the default title.
    _loadProfile();

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  /// True once the form has been filled from the loaded user document; the
  /// form (and its Save button) is only built after that.
  bool _profileLoaded = false;

  /// The user document did not load in time (e.g. no Firestore user doc).
  bool _profileLoadFailed = false;

  /// Fills the form at once when the user document is loaded, else waits for
  /// it (spinner); a timeout shows the "Profile not loaded" card with a
  /// "Try again" button that calls this again (the Create Profile page has
  /// no back button).
  void _loadProfile() {
    final userSource = UserRoleSource.firestore();
    if (userSource.isLoaded()) {
      _fillFromUserDocument();
      return;
    }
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

  /// Fills the controllers and dropdowns once from [currentUserDocument] (the
  /// DOB box reads it when the form builds).
  void _fillFromUserDocument() {
    if (_profileLoaded) {
      return;
    }
    _profileLoaded = true;
    _profileLoadFailed = false;
    // Start from the saved title so saving keeps a stored 'Ms.'.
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
    _model.genderDropDownValueController ??= FormFieldController<String>(
      _model.genderDropDownValue ??=
          valueOrDefault(currentUserDocument?.gender, ''),
    );
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final _dobFirstDate = DateTime(1900);
    final _dobLastDate = getCurrentTimestamp;
    final _datePickedDate = await showDatePicker(
      context: context,
      // Opens at the selected / already saved DOB.
      initialDate: dobPickerInitialDate(
        current: _model.datePicked ?? currentUserDocument?.dateOfBirth,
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

    // Cancel keeps the current DOB (PR1 C1).
    _model.datePicked = dobAfterPicker(
      picked: _datePickedDate,
      current: _model.datePicked,
    );
    _model.csDOBDate = _model.datePicked;
    safeSetState(() {});
  }

  Future<void> _save() async {
    if (_model.formKey.currentState == null ||
        !_model.formKey.currentState!.validate()) {
      return;
    }
    if (_model.genderDropDownValue == null) {
      return;
    }
    if (((_model.uploadedFileUrl_uploadData8edit != '') ||
            (currentUserPhoto != '')) &&
        ((_model.datePicked != null) ||
            (currentUserDocument?.dateOfBirth != null)) &&
        ((_model.bloodDropDownValue != null &&
                _model.bloodDropDownValue != '') ||
            (valueOrDefault(currentUserDocument?.bloodGroup, '') != '')) &&
        ((_model.genderDropDownValue != null &&
                _model.genderDropDownValue != '') ||
            (valueOrDefault(currentUserDocument?.gender, '') != ''))) {
      // Keep the user's existing role (Scrutineer stays
      // Scrutineer); Driver only when there is none yet.
      final roleToSave = currentUserDocument?.role ?? UserRole.Driver;
      // Signup may have failed before creating the
      // app_users row; add it so the update below lands.
      await ensureAppUserRow(
        firebaseUid: currentUserUid,
        email: currentUserEmail,
        role: roleToSave,
      );
      // New pick, else the DOB already stored (PR1 C1).
      final dobValue = dobToSave(
        picked: _model.datePicked,
        stored: currentUserDocument?.dateOfBirth,
      );
      await AppUsersTable().update(
        data: {
          'dob': supaSerialize<DateTime>(dobValue),
          'age': functions.calculateAge(dobValue),
          'bloodGroup': _model.bloodDropDownValue,
          'name':
              '${_model.firstNameTextController.text} ${_model.lastNameTextController.text}',
          'parentName': _model.parentNameTextController.text,
          'parentContact':
              '${_model.textController3.text}-${_model.primarycontactTextFieldTextController.text}',
          'role': roleToSave.name,
          'profileOK': true,
          'alternate_email': _model.parentemailTextController.text,
          'gender': _model.genderDropDownValue,
        },
        matchingRows: (rows) => rows.eqOrNull(
          'firebase_uid',
          currentUserReference?.id,
        ),
      );
      _model.supabaseQueriedUID = await AppUsersTable().queryRows(
        queryFn: (q) => q.eqOrNull(
          'firebase_uid',
          currentUserUid,
        ),
      );
      // updateUserInfo

      await currentUserReference!.update(createUsersRecordData(
        displayName:
            '${_model.firstNameTextController.text} ${_model.lastNameTextController.text}',
        photoUrl: _model.uploadedFileUrl_uploadData8edit != ''
            ? _model.uploadedFileUrl_uploadData8edit
            : currentUserPhoto,
        lastActiveTime: getCurrentTimestamp,
        title: _model.dropDownValue,
        role: roleToSave,
        dateOfBirth: dobValue,
        cuurentAge: functions.calculateAge(dobValue),
        bloodGroup: _model.bloodDropDownValue,
        parentName: _model.parentNameTextController.text,
        emergencyContact:
            '${_model.textController3.text}-${_model.primarycontactTextFieldTextController.text}',
        supaBaseUID: _model.supabaseQueriedUID?.firstOrNull?.id,
        firstName: _model.firstNameTextController.text,
        lastName: _model.lastNameTextController.text,
        alternateEmail: _model.parentemailTextController.text,
        gender: _model.genderDropDownValue,
      ));
      showAppMessage(
        context,
        'Profile has been updated!',
        type: AppMessageType.success,
        duration: Duration(milliseconds: 4000),
      );
      await widget.navigateAction?.call();

      context.goNamed(LandingSplashScreenWidget.routeName);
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
          spec: kCreateProfilePhotoUpload,
          // New upload, else the stored photo (same rule as Save).
          url: _model.uploadedFileUrl_uploadData8edit != ''
              ? _model.uploadedFileUrl_uploadData8edit
              : currentUserPhoto,
          onUploaded: (url, file) {
            safeSetState(() {
              _model.uploadedLocalFile_uploadData8edit = file;
              _model.uploadedFileUrl_uploadData8edit = url;
            });
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_profileLoaded) {
      return CreateProfileView(
        title: widget.title,
        saveText: widget.confirmButtonText,
        model: _model,
        dateOfBirth: _model.csDOBDate ?? currentUserDocument?.dateOfBirth,
        photo: _photo(),
        onTitleChanged: (val) => safeSetState(() => _model.dropDownValue = val),
        onPickDateOfBirth: _pickDateOfBirth,
        onBloodGroupChanged: (val) =>
            safeSetState(() => _model.bloodDropDownValue = val),
        onGenderChanged: (val) =>
            safeSetState(() => _model.genderDropDownValue = val),
        onSave: _save,
      );
    }
    if (_profileLoadFailed) {
      return AppPage.message(
        title: widget.title,
        showBack: false,
        message: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppEmptyState(
              icon: Icons.person_off_outlined,
              title: 'Profile not loaded',
              message:
                  'We could not load your profile. Please check your connection and try again.',
            ),
            SizedBox(
              width: 220.0,
              child: EventButton(
                text: 'Try again',
                kind: EventButtonKind.primary,
                onPressed: () async {
                  safeSetState(() => _profileLoadFailed = false);
                  _loadProfile();
                },
              ),
            ),
          ],
        ),
      );
    }
    return AppPage.loading(
      title: widget.title,
      showBack: false,
      skeleton: const AppSkeletonList(padding: EdgeInsets.zero),
    );
  }
}
