import '/backend/api_requests/api_calls.dart';
import '/backend/backend.dart' show RacingControlAppSupportRecord;
import '/backend/supabase/supabase.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import '/pages/user_pages/meco_pages/meco_form_helpers.dart'
    show MecoTextField, kMecoTextFieldCase;
import '/pages/user_pages/registration_form_helpers.dart'
    show normalizeControllerCase;
import 'meco_registration_widget.dart' show MecoRegistrationWidget;
import 'package:flutter/material.dart';

class MecoRegistrationModel extends FlutterFlowModel<MecoRegistrationWidget> {
  ///  Local state fields for this page.

  String? psCategory;

  DateTime? psFeeTransDate;

  DateTime? psTyreTransDate;

  List<String> psAvailableNumber = [];
  void addToPsAvailableNumber(String item) => psAvailableNumber.add(item);
  void removeFromPsAvailableNumber(String item) =>
      psAvailableNumber.remove(item);
  void removeAtIndexFromPsAvailableNumber(int index) =>
      psAvailableNumber.removeAt(index);
  void insertAtIndexInPsAvailableNumber(int index, String item) =>
      psAvailableNumber.insert(index, item);
  void updatePsAvailableNumberAtIndex(int index, Function(String) updateFn) =>
      psAvailableNumber[index] = updateFn(psAvailableNumber[index]);

  String? psBannerImage;

  List<String> psallCategoryNumbers = [];
  void addToPsallCategoryNumbers(String item) => psallCategoryNumbers.add(item);
  void removeFromPsallCategoryNumbers(String item) =>
      psallCategoryNumbers.remove(item);
  void removeAtIndexFromPsallCategoryNumbers(int index) =>
      psallCategoryNumbers.removeAt(index);
  void insertAtIndexInPsallCategoryNumbers(int index, String item) =>
      psallCategoryNumbers.insert(index, item);
  void updatePsallCategoryNumbersAtIndex(
          int index, Function(String) updateFn) =>
      psallCategoryNumbers[index] = updateFn(psallCategoryNumbers[index]);

  /// Page shown in the PageView (0-5), for the step header (M17).
  int currentStep = 0;

  /// Set once the page has refused an approved/rejected entry (M1/J7).
  bool refusedEntryHandled = false;

  /// Set once the missing-id message has been shown (M2).
  bool missingIdHandled = false;

  /// Queries cached once instead of on every rebuild (M8, as JK J12). The
  /// registration row is re-read after every save.
  Future<List<EventRegistrationsRow>>? registrationRowFuture;
  /// Rows of the last successful load (kept when a re-read fails).
  List<EventRegistrationsRow>? loadedRegistrationRows;
  Future<List<EventsRow>>? eventFuture;
  Future<List<RacingControlAppSupportRecord>>? supportFuture;
  Future<List<EventCategoriesRow>>? categoriesFuture;
  Future<List<EventCategoriesRow>>? categoryFuture;
  /// Result of [categoryFuture] once loaded (null while loading). Used by the
  /// fee pages to tell a free ("0") fee (M9).
  List<EventCategoriesRow>? loadedCategoryRows;

  /// The driver's category row, null while loading or when not found.
  EventCategoriesRow? get loadedCategoryRow {
    final rows = loadedCategoryRows;
    return rows == null || rows.isEmpty ? null : rows.first;
  }

  /// Upper/Title/Sentence-case the typed text the same way on every platform
  /// before a page is saved (M20, as IAME/JK J10; the as-you-type formatter
  /// only runs on web). Same mode as each field's web formatter
  /// ([kMecoTextFieldCase]).
  void normalizeTextCase() {
    final controllers = <MecoTextField, TextEditingController?>{
      MecoTextField.fmsciLicence: fmsciLicenseTextController,
      MecoTextField.addressLane: addressLaneTextController,
      MecoTextField.streetLane: streetLaneTextController,
      MecoTextField.city: cityTextTextController,
      MecoTextField.state: stateTextFieldTextController,
      MecoTextField.country: countryTextFieldTextController,
      MecoTextField.emergencyName: emergencyTextFieldTextController,
      MecoTextField.relationship: relationshipTextFieldTextController,
      MecoTextField.entrantManager: entrantManagerTextController,
      MecoTextField.entrantFmsci: entrantFmsciTextController,
      MecoTextField.entryFeeUtr: feeUTRTextFieldTextController,
      MecoTextField.tyreFeeUtr: textController18,
      MecoTextField.remarks: textController19,
    };
    controllers.forEach((field, controller) =>
        normalizeControllerCase(controller, kMecoTextFieldCase[field]!));
  }

  ///  Form feedback (2026-12-09): page 6 "Save" tick and the shake targets
  ///  of refused saves (design-system.md, "Form feedback").

  /// Tick on page 6 "Save" after a successful save (the only save that
  /// keeps the user on the page).
  final saveTick = AppSuccessTick();

  final fmsciLicenseShakeKey = GlobalKey<AppShakeTargetState>();
  final numbersSectionShakeKey = GlobalKey<AppShakeTargetState>();
  final no1DropDownShakeKey = GlobalKey<AppShakeTargetState>();
  final addressLaneShakeKey = GlobalKey<AppShakeTargetState>();
  final streetLaneShakeKey = GlobalKey<AppShakeTargetState>();
  final cityShakeKey = GlobalKey<AppShakeTargetState>();
  final stateShakeKey = GlobalKey<AppShakeTargetState>();
  final zipcodeShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyNameShakeKey = GlobalKey<AppShakeTargetState>();
  final relationshipShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyCodeShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyPhoneShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyEmailShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantManagerShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantMobileShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantEmailShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantFmsciShakeKey = GlobalKey<AppShakeTargetState>();
  final feePayModeShakeKey = GlobalKey<AppShakeTargetState>();
  final feeDateShakeKey = GlobalKey<AppShakeTargetState>();
  final entryFeeAmountShakeKey = GlobalKey<AppShakeTargetState>();
  final feeUtrShakeKey = GlobalKey<AppShakeTargetState>();
  final tyreFeeAmountShakeKey = GlobalKey<AppShakeTargetState>();
  final tyrePayModeShakeKey = GlobalKey<AppShakeTargetState>();
  final tyreDateShakeKey = GlobalKey<AppShakeTargetState>();
  final tyreUtrShakeKey = GlobalKey<AppShakeTargetState>();

  /// The text fields of PageView page [page] (0-5) that have a validator,
  /// in form order: shake target, the field's validator and its controller.
  /// Fields without a validator (country, remarks) never fail and are left
  /// out.
  List<
      ({
        GlobalKey<AppShakeTargetState> target,
        String? Function(BuildContext, String?)? validator,
        TextEditingController? controller,
      })> validatedFields(int page) => switch (page) {
        0 => [
            (
              target: fmsciLicenseShakeKey,
              validator: fmsciLicenseTextControllerValidator,
              controller: fmsciLicenseTextController,
            ),
          ],
        2 => [
            (
              target: addressLaneShakeKey,
              validator: addressLaneTextControllerValidator,
              controller: addressLaneTextController,
            ),
            (
              target: streetLaneShakeKey,
              validator: streetLaneTextControllerValidator,
              controller: streetLaneTextController,
            ),
            (
              target: cityShakeKey,
              validator: cityTextTextControllerValidator,
              controller: cityTextTextController,
            ),
            (
              target: stateShakeKey,
              validator: stateTextFieldTextControllerValidator,
              controller: stateTextFieldTextController,
            ),
            (
              target: zipcodeShakeKey,
              validator: zipcodeTextFieldTextControllerValidator,
              controller: zipcodeTextFieldTextController,
            ),
            (
              target: emergencyNameShakeKey,
              validator: emergencyTextFieldTextControllerValidator,
              controller: emergencyTextFieldTextController,
            ),
            (
              target: relationshipShakeKey,
              validator: relationshipTextFieldTextControllerValidator,
              controller: relationshipTextFieldTextController,
            ),
            (
              target: emergencyCodeShakeKey,
              validator: textController10Validator,
              controller: textController10,
            ),
            (
              target: emergencyPhoneShakeKey,
              validator: emergencycontactTextFieldTextController1Validator,
              controller: emergencycontactTextFieldTextController1,
            ),
            (
              target: emergencyEmailShakeKey,
              validator: emergencycontactTextFieldTextController2Validator,
              controller: emergencycontactTextFieldTextController2,
            ),
          ],
        3 => [
            (
              target: entrantManagerShakeKey,
              validator: entrantManagerTextControllerValidator,
              controller: entrantManagerTextController,
            ),
            (
              target: entrantMobileShakeKey,
              validator: entrantMobileTextControllerValidator,
              controller: entrantMobileTextController,
            ),
            (
              target: entrantEmailShakeKey,
              validator: entrantemailTextControllerValidator,
              controller: entrantemailTextController,
            ),
            (
              target: entrantFmsciShakeKey,
              validator: entrantFmsciTextControllerValidator,
              controller: entrantFmsciTextController,
            ),
          ],
        4 => [
            (
              target: feeUtrShakeKey,
              validator: feeUTRTextFieldTextControllerValidator,
              controller: feeUTRTextFieldTextController,
            ),
          ],
        5 => [
            (
              target: tyreUtrShakeKey,
              validator: textController18Validator,
              controller: textController18,
            ),
          ],
        _ => const [],
      };

  /// Shake targets of [page] whose validator rejects the field's current
  /// text (the value `Form.validate()` checked), in form order. Re-runs the
  /// page's own validators; changes nothing.
  List<GlobalKey<AppShakeTargetState>> failingFieldTargets(
          BuildContext context, int page) =>
      [
        for (final field in validatedFields(page))
          if (field.validator != null &&
              field.validator!(context, field.controller?.text) != null)
            field.target,
      ];

  ///  State fields for stateful widgets in this page.

  final formKey3 = GlobalKey<FormState>();
  final formKey2 = GlobalKey<FormState>();
  final formKey1 = GlobalKey<FormState>();
  final formKey4 = GlobalKey<FormState>();
  final formKey5 = GlobalKey<FormState>();
  final formKey6 = GlobalKey<FormState>();
  // Stores action output result for [Backend Call - API (getUniqueEntryNumber)] action in mecoRegistration widget.
  ApiCallResponse? apiResulto4e8;
  // Stores action output result for [Backend Call - API (getcategorynumbers)] action in mecoRegistration widget.
  ApiCallResponse? apiResultallNumbers;
  // State field(s) for PageView widget.
  PageController? pageViewController;

  int get pageViewCurrentIndex => pageViewController != null &&
          pageViewController!.hasClients &&
          pageViewController!.page != null
      ? pageViewController!.page!.round()
      : 0;
  // State field(s) for fmsciLicense widget.
  FocusNode? fmsciLicenseFocusNode;
  TextEditingController? fmsciLicenseTextController;
  String? Function(BuildContext, String?)? fmsciLicenseTextControllerValidator;
  String? _fmsciLicenseTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'FMSCI License Number is required';
    }

    if (val.length < 3) {
      return 'Requires at least 3 characters.';
    }

    return null;
  }

  // State field(s) for No1DropDown widget.
  String? no1DropDownValue;
  FormFieldController<String>? no1DropDownValueController;
  // State field(s) for No2DropDown widget.
  String? no2DropDownValue;
  FormFieldController<String>? no2DropDownValueController;
  // State field(s) for addressLane widget.
  FocusNode? addressLaneFocusNode;
  TextEditingController? addressLaneTextController;
  String? Function(BuildContext, String?)? addressLaneTextControllerValidator;
  String? _addressLaneTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Door No , Address Lane is required';
    }

    return null;
  }

  // State field(s) for streetLane widget.
  FocusNode? streetLaneFocusNode;
  TextEditingController? streetLaneTextController;
  String? Function(BuildContext, String?)? streetLaneTextControllerValidator;
  String? _streetLaneTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Street Address is required';
    }

    return null;
  }

  // State field(s) for cityText widget.
  FocusNode? cityTextFocusNode;
  TextEditingController? cityTextTextController;
  String? Function(BuildContext, String?)? cityTextTextControllerValidator;
  String? _cityTextTextControllerValidator(BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'City is required';
    }

    return null;
  }

  // State field(s) for StateTextField widget.
  FocusNode? stateTextFieldFocusNode;
  TextEditingController? stateTextFieldTextController;
  String? Function(BuildContext, String?)?
      stateTextFieldTextControllerValidator;
  String? _stateTextFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'State/Region is required';
    }

    return null;
  }

  // State field(s) for zipcodeTextField widget.
  FocusNode? zipcodeTextFieldFocusNode;
  TextEditingController? zipcodeTextFieldTextController;
  String? Function(BuildContext, String?)?
      zipcodeTextFieldTextControllerValidator;
  String? _zipcodeTextFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Postal/Zip Code is required';
    }

    return null;
  }

  // State field(s) for DropDown widget.
  String? dropDownValue;
  FormFieldController<String>? dropDownValueController;
  // State field(s) for countryTextField widget.
  FocusNode? countryTextFieldFocusNode;
  TextEditingController? countryTextFieldTextController;
  String? Function(BuildContext, String?)?
      countryTextFieldTextControllerValidator;
  // State field(s) for EmergencyTextField widget.
  FocusNode? emergencyTextFieldFocusNode;
  TextEditingController? emergencyTextFieldTextController;
  String? Function(BuildContext, String?)?
      emergencyTextFieldTextControllerValidator;
  String? _emergencyTextFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Emergency Contact Person Name is required';
    }

    return null;
  }

  // State field(s) for relationshipTextField widget.
  FocusNode? relationshipTextFieldFocusNode;
  TextEditingController? relationshipTextFieldTextController;
  String? Function(BuildContext, String?)?
      relationshipTextFieldTextControllerValidator;
  String? _relationshipTextFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Relationship - Father/Mother/Guardian is required';
    }

    return null;
  }

  // State field(s) for TextField widget.
  FocusNode? textFieldFocusNode1;
  TextEditingController? textController10;
  String? Function(BuildContext, String?)? textController10Validator;
  String? _textController10Validator(BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Code is required';
    }

    return null;
  }

  // State field(s) for EmergencycontactTextField widget.
  FocusNode? emergencycontactTextFieldFocusNode1;
  TextEditingController? emergencycontactTextFieldTextController1;
  String? Function(BuildContext, String?)?
      emergencycontactTextFieldTextController1Validator;
  String? _emergencycontactTextFieldTextController1Validator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Emergency Contact Number is required';
    }

    return null;
  }

  // State field(s) for EmergencycontactTextField widget.
  FocusNode? emergencycontactTextFieldFocusNode2;
  TextEditingController? emergencycontactTextFieldTextController2;
  String? Function(BuildContext, String?)?
      emergencycontactTextFieldTextController2Validator;
  String? _emergencycontactTextFieldTextController2Validator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Emergency Contact email ID is required';
    }

    if (!RegExp(kTextValidatorEmailRegex).hasMatch(val)) {
      return 'Enter a valid e-mail address';
    }
    return null;
  }

  // State field(s) for EntrantManager widget.
  FocusNode? entrantManagerFocusNode;
  TextEditingController? entrantManagerTextController;
  String? Function(BuildContext, String?)?
      entrantManagerTextControllerValidator;
  String? _entrantManagerTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Name Of Entrant / Team Manager is required';
    }

    return null;
  }

  // State field(s) for entrantMobile widget.
  FocusNode? entrantMobileFocusNode;
  TextEditingController? entrantMobileTextController;
  String? Function(BuildContext, String?)? entrantMobileTextControllerValidator;
  String? _entrantMobileTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Mobile Number Of Entrant / Team  is required';
    }

    return null;
  }

  // State field(s) for Entrantemail widget.
  FocusNode? entrantemailFocusNode;
  TextEditingController? entrantemailTextController;
  String? Function(BuildContext, String?)? entrantemailTextControllerValidator;
  String? _entrantemailTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Email Address Of Entrant / Team is required';
    }

    if (!RegExp(kTextValidatorEmailRegex).hasMatch(val)) {
      return 'Enter Valid e-mail ID';
    }
    return null;
  }

  // State field(s) for Entrant_fmsci widget.
  FocusNode? entrantFmsciFocusNode;
  TextEditingController? entrantFmsciTextController;
  String? Function(BuildContext, String?)? entrantFmsciTextControllerValidator;
  String? _entrantFmsciTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return '2026 FMSCI LICENCE # of the Number Of Entrant / Team is required';
    }

    if (val.length < 3) {
      return 'Requires at least 3 characters.';
    }

    return null;
  }

  // State field(s) for feePayModeDropDown widget.
  String? feePayModeDropDownValue;
  FormFieldController<String>? feePayModeDropDownValueController;
  DateTime? datePicked1;
  // State field(s) for RadioButton widget.
  FormFieldController<String>? radioButtonValueController;
  // State field(s) for earlyfeeRadioButton widget.
  FormFieldController<String>? earlyfeeRadioButtonValueController;
  // State field(s) for latefeeRadioButton widget.
  FormFieldController<String>? latefeeRadioButtonValueController;
  // State field(s) for FeeUTRTextField widget.
  FocusNode? feeUTRTextFieldFocusNode;
  TextEditingController? feeUTRTextFieldTextController;
  String? Function(BuildContext, String?)?
      feeUTRTextFieldTextControllerValidator;
  String? _feeUTRTextFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'UTR Reference is required';
    }

    return null;
  }

  // Stores action output result for [Validate Form] action in Button widget.
  bool? aOVValidate;
  // State field(s) for tyreFeeRadioButton widget.
  FormFieldController<String>? tyreFeeRadioButtonValueController;
  // State field(s) for tyrePaymentMode widget.
  String? tyrePaymentModeValue;
  FormFieldController<String>? tyrePaymentModeValueController;
  DateTime? datePicked2;
  // State field(s) for TextField widget.
  FocusNode? textFieldFocusNode2;
  TextEditingController? textController18;
  String? Function(BuildContext, String?)? textController18Validator;
  String? _textController18Validator(BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'UTR Reference is required';
    }

    return null;
  }

  // State field(s) for TextField widget.
  FocusNode? textFieldFocusNode3;
  TextEditingController? textController19;
  String? Function(BuildContext, String?)? textController19Validator;

  @override
  void initState(BuildContext context) {
    fmsciLicenseTextControllerValidator = _fmsciLicenseTextControllerValidator;
    addressLaneTextControllerValidator = _addressLaneTextControllerValidator;
    streetLaneTextControllerValidator = _streetLaneTextControllerValidator;
    cityTextTextControllerValidator = _cityTextTextControllerValidator;
    stateTextFieldTextControllerValidator =
        _stateTextFieldTextControllerValidator;
    zipcodeTextFieldTextControllerValidator =
        _zipcodeTextFieldTextControllerValidator;
    emergencyTextFieldTextControllerValidator =
        _emergencyTextFieldTextControllerValidator;
    relationshipTextFieldTextControllerValidator =
        _relationshipTextFieldTextControllerValidator;
    textController10Validator = _textController10Validator;
    emergencycontactTextFieldTextController1Validator =
        _emergencycontactTextFieldTextController1Validator;
    emergencycontactTextFieldTextController2Validator =
        _emergencycontactTextFieldTextController2Validator;
    entrantManagerTextControllerValidator =
        _entrantManagerTextControllerValidator;
    entrantMobileTextControllerValidator =
        _entrantMobileTextControllerValidator;
    entrantemailTextControllerValidator = _entrantemailTextControllerValidator;
    entrantFmsciTextControllerValidator = _entrantFmsciTextControllerValidator;
    feeUTRTextFieldTextControllerValidator =
        _feeUTRTextFieldTextControllerValidator;
    textController18Validator = _textController18Validator;
  }

  @override
  void dispose() {
    saveTick.dispose();

    fmsciLicenseFocusNode?.dispose();
    fmsciLicenseTextController?.dispose();

    addressLaneFocusNode?.dispose();
    addressLaneTextController?.dispose();

    streetLaneFocusNode?.dispose();
    streetLaneTextController?.dispose();

    cityTextFocusNode?.dispose();
    cityTextTextController?.dispose();

    stateTextFieldFocusNode?.dispose();
    stateTextFieldTextController?.dispose();

    zipcodeTextFieldFocusNode?.dispose();
    zipcodeTextFieldTextController?.dispose();

    countryTextFieldFocusNode?.dispose();
    countryTextFieldTextController?.dispose();

    emergencyTextFieldFocusNode?.dispose();
    emergencyTextFieldTextController?.dispose();

    relationshipTextFieldFocusNode?.dispose();
    relationshipTextFieldTextController?.dispose();

    textFieldFocusNode1?.dispose();
    textController10?.dispose();

    emergencycontactTextFieldFocusNode1?.dispose();
    emergencycontactTextFieldTextController1?.dispose();

    emergencycontactTextFieldFocusNode2?.dispose();
    emergencycontactTextFieldTextController2?.dispose();

    entrantManagerFocusNode?.dispose();
    entrantManagerTextController?.dispose();

    entrantMobileFocusNode?.dispose();
    entrantMobileTextController?.dispose();

    entrantemailFocusNode?.dispose();
    entrantemailTextController?.dispose();

    entrantFmsciFocusNode?.dispose();
    entrantFmsciTextController?.dispose();

    feeUTRTextFieldFocusNode?.dispose();
    feeUTRTextFieldTextController?.dispose();

    textFieldFocusNode2?.dispose();
    textController18?.dispose();

    textFieldFocusNode3?.dispose();
    textController19?.dispose();
  }

  /// Additional helper methods.
  String? get radioButtonValue => radioButtonValueController?.value;
  String? get earlyfeeRadioButtonValue =>
      earlyfeeRadioButtonValueController?.value;
  String? get latefeeRadioButtonValue =>
      latefeeRadioButtonValueController?.value;
  String? get tyreFeeRadioButtonValue =>
      tyreFeeRadioButtonValueController?.value;
}
