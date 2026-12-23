import '/backend/supabase/supabase.dart';
import '/pages/user_pages/iame_pages/iame_form_helpers.dart';
import '/backend/api_requests/api_calls.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'iame_registration_widget.dart' show IameRegistrationWidget;
import 'package:flutter/material.dart';

class IameRegistrationModel extends FlutterFlowModel<IameRegistrationWidget> {
  /// Fee row of this event + category (loaded once by the payment page). Used
  /// to save the same "Total Payable" the page shows as `payment_amount`.
  Future<List<EventCategoriesRow>>? feeRowFuture;
  EventCategoriesRow? feeRow;

  /// Page shown in the PageView (0-based), for the step header.
  int currentStep = 0;

  // Form feedback (design-system.md "Form feedback", 2026-12-09).
  /// Tick on the page-6 "Save" button after a successful save.
  final saveTick = AppSuccessTick();

  /// Shake targets, in form order per page.
  final fmsciLicenseShakeKey = GlobalKey<AppShakeTargetState>();
  final no1DropDownShakeKey = GlobalKey<AppShakeTargetState>();
  final numbersSectionShakeKey = GlobalKey<AppShakeTargetState>();
  final addressLaneShakeKey = GlobalKey<AppShakeTargetState>();
  final streetLaneShakeKey = GlobalKey<AppShakeTargetState>();
  final cityTextShakeKey = GlobalKey<AppShakeTargetState>();
  final stateTextFieldShakeKey = GlobalKey<AppShakeTargetState>();
  final zipcodeTextFieldShakeKey = GlobalKey<AppShakeTargetState>();
  final countryTextFieldShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyTextFieldShakeKey = GlobalKey<AppShakeTargetState>();
  final relationshipTextFieldShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyCodeShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyPhoneShakeKey = GlobalKey<AppShakeTargetState>();
  final emergencyEmailShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantManagerShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantMobileShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantemailShakeKey = GlobalKey<AppShakeTargetState>();
  final entrantFmsciShakeKey = GlobalKey<AppShakeTargetState>();
  final tyrePaymentModeShakeKey = GlobalKey<AppShakeTargetState>();
  final paymentDateShakeKey = GlobalKey<AppShakeTargetState>();
  final paymentRefernceShakeKey = GlobalKey<AppShakeTargetState>();
  final paymentProofShakeKey = GlobalKey<AppShakeTargetState>();
  final declarationShakeKey = GlobalKey<AppShakeTargetState>();

  /// Validated text fields of each Form, in form order: (shake key, the
  /// field's own validator, its controller).
  List<IameValidatedField> get basicInfoFields => [
        (
          key: fmsciLicenseShakeKey,
          validator: fmsciLicenseTextControllerValidator,
          controller: fmsciLicenseTextController,
        ),
      ];

  List<IameValidatedField> get addressFields => [
        (
          key: addressLaneShakeKey,
          validator: addressLaneTextControllerValidator,
          controller: addressLaneTextController,
        ),
        (
          key: streetLaneShakeKey,
          validator: streetLaneTextControllerValidator,
          controller: streetLaneTextController,
        ),
        (
          key: cityTextShakeKey,
          validator: cityTextTextControllerValidator,
          controller: cityTextTextController,
        ),
        (
          key: stateTextFieldShakeKey,
          validator: stateTextFieldTextControllerValidator,
          controller: stateTextFieldTextController,
        ),
        (
          key: zipcodeTextFieldShakeKey,
          validator: zipcodeTextFieldTextControllerValidator,
          controller: zipcodeTextFieldTextController,
        ),
        (
          key: countryTextFieldShakeKey,
          validator: countryTextFieldTextControllerValidator,
          controller: countryTextFieldTextController,
        ),
        (
          key: emergencyTextFieldShakeKey,
          validator: emergencyTextFieldTextControllerValidator,
          controller: emergencyTextFieldTextController,
        ),
        (
          key: relationshipTextFieldShakeKey,
          validator: relationshipTextFieldTextControllerValidator,
          controller: relationshipTextFieldTextController,
        ),
        (
          key: emergencyCodeShakeKey,
          validator: textController10Validator,
          controller: textController10,
        ),
        (
          key: emergencyPhoneShakeKey,
          validator: emergencycontactTextFieldTextController1Validator,
          controller: emergencycontactTextFieldTextController1,
        ),
        (
          key: emergencyEmailShakeKey,
          validator: emergencycontactTextFieldTextController2Validator,
          controller: emergencycontactTextFieldTextController2,
        ),
      ];

  List<IameValidatedField> get entrantFields => [
        (
          key: entrantManagerShakeKey,
          validator: entrantManagerTextControllerValidator,
          controller: entrantManagerTextController,
        ),
        (
          key: entrantMobileShakeKey,
          validator: entrantMobileTextControllerValidator,
          controller: entrantMobileTextController,
        ),
        (
          key: entrantemailShakeKey,
          validator: entrantemailTextControllerValidator,
          controller: entrantemailTextController,
        ),
        (
          key: entrantFmsciShakeKey,
          validator: entrantFmsciTextControllerValidator,
          controller: entrantFmsciTextController,
        ),
      ];

  List<IameValidatedField> get paymentFields => [
        (
          key: paymentRefernceShakeKey,
          validator: paymentRefernceTextControllerValidator,
          controller: paymentRefernceTextController,
        ),
      ];

  /// Shake key of the page-6 payment input [input].
  GlobalKey<AppShakeTargetState> paymentInputShakeKey(
          IamePaymentInput input) =>
      switch (input) {
        IamePaymentInput.mode => tyrePaymentModeShakeKey,
        IamePaymentInput.date => paymentDateShakeKey,
        IamePaymentInput.declaration => declarationShakeKey,
      };

  /// "Total Payable": entry (or late) fee + tyre fee + fuel fee.
  int totalPayable(DateTime? lateFeeDate) => iameTotalPayable(
        entryOrLateFee: iameEntryFee(
          entryFee: feeRow?.entryFee,
          lateEntryFee: feeRow?.lateEntryFee,
          now: getCurrentTimestamp,
          lateFeeDate: lateFeeDate,
        ),
        tyreFee: feeRow?.tyreFee,
        fuelFee: feeRow?.fuelFee,
      );

  /// Upper/Title-case the typed text the same way on every platform before a
  /// page is saved (the as-you-type formatter only runs on web/desktop, to
  /// avoid Android keyboard glitches).
  void normalizeTextCase() {
    void apply(TextEditingController? controller, TextCapitalization mode) {
      if (controller == null) {
        return;
      }
      final normalized = controller.text.toCapitalization(mode);
      if (normalized != controller.text) {
        controller.text = normalized;
      }
    }

    const caps = TextCapitalization.characters;
    const words = TextCapitalization.words;
    apply(fmsciLicenseTextController, caps);
    apply(addressLaneTextController, words);
    apply(streetLaneTextController, words);
    apply(cityTextTextController, caps);
    apply(stateTextFieldTextController, caps);
    apply(countryTextFieldTextController, caps);
    apply(emergencyTextFieldTextController, caps);
    apply(relationshipTextFieldTextController, caps);
    apply(entrantManagerTextController, words);
    apply(entrantFmsciTextController, caps);
    apply(paymentRefernceTextController, caps);
  }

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

  ///  State fields for stateful widgets in this page.

  final formKey2 = GlobalKey<FormState>();
  final formKey5 = GlobalKey<FormState>();
  final formKey4 = GlobalKey<FormState>();
  final formKey1 = GlobalKey<FormState>();
  final formKey3 = GlobalKey<FormState>();
  // Stores action output result for [Backend Call - API (getUniqueEntryNumber)] action in iameRegistration widget.
  ApiCallResponse? apiResulto4e8;
  // Stores action output result for [Backend Call - API (getcategorynumbers)] action in iameRegistration widget.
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
  FocusNode? textFieldFocusNode;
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
      return 'Enter vaild e-mail Address';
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
      return '2026 FMSCI LICENCE # of the Number Of Enterant / Team is required';
    }

    if (val.length < 3) {
      return 'Requires at least 3 characters.';
    }

    return null;
  }

  // State field(s) for RadioButton widget.
  FormFieldController<String>? radioButtonValueController;
  // State field(s) for entryFeeRadioButton widget.
  FormFieldController<String>? entryFeeRadioButtonValueController;
  // State field(s) for tyreFeeRadioButton widget.
  FormFieldController<String>? tyreFeeRadioButtonValueController;
  // State field(s) for fuelFeeRadioButton widget.
  FormFieldController<String>? fuelFeeRadioButtonValueController;
  // State field(s) for tyrePaymentMode widget.
  String? tyrePaymentModeValue;
  FormFieldController<String>? tyrePaymentModeValueController;
  DateTime? datePicked;
  // State field(s) for paymentRefernce widget.
  FocusNode? paymentRefernceFocusNode;
  TextEditingController? paymentRefernceTextController;
  String? Function(BuildContext, String?)?
      paymentRefernceTextControllerValidator;
  String? _paymentRefernceTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'UTR Reference is required';
    }

    if (val.length < 3) {
      return 'Requires at least 3 characters.';
    }

    return null;
  }

  bool isDataUploading_uploadDataTrans = false;
  FFUploadedFile uploadedLocalFile_uploadDataTrans =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');
  String uploadedFileUrl_uploadDataTrans = '';

  /// Payment screenshot Remove (UP1 I1, user 2026-12-23): true after the
  /// driver removed it on this form, until a new upload. Only the screen and
  /// the Submit gate use it: Save/Submit still write the saved link when there
  /// is no new upload, and the file stays in storage (replace only).
  bool paymentProofRemoved = false;

  /// Remove button of the payment screenshot: clears the new upload and hides
  /// the saved one. Never touches storage or the database.
  void removePaymentProof() {
    uploadedFileUrl_uploadDataTrans = '';
    uploadedLocalFile_uploadDataTrans =
        FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');
    paymentProofRemoved = true;
  }

  /// Saved link as the Submit gate sees it ('' after Remove).
  String paymentProofStoredLink(String? storedLink) =>
      paymentProofRemoved ? '' : (storedLink ?? '');

  /// The ONE picture shown: the new upload, else the saved link (none after
  /// Remove).
  String paymentProofShownUrl(String? storedLink) =>
      uploadedFileUrl_uploadDataTrans != ''
          ? uploadedFileUrl_uploadDataTrans
          : paymentProofStoredLink(storedLink);

  // State field(s) for Checkbox widget.
  bool? checkboxValue;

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
    paymentRefernceTextControllerValidator =
        _paymentRefernceTextControllerValidator;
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

    textFieldFocusNode?.dispose();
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

    paymentRefernceFocusNode?.dispose();
    paymentRefernceTextController?.dispose();
  }

  /// Additional helper methods.
  String? get radioButtonValue => radioButtonValueController?.value;
  String? get entryFeeRadioButtonValue =>
      entryFeeRadioButtonValueController?.value;
  String? get tyreFeeRadioButtonValue =>
      tyreFeeRadioButtonValueController?.value;
  String? get fuelFeeRadioButtonValue =>
      fuelFeeRadioButtonValueController?.value;
}

/// A validated text field of the IAME form: its shake key, its own validator
/// and its controller.
typedef IameValidatedField = ({
  GlobalKey<AppShakeTargetState> key,
  String? Function(BuildContext, String?)? validator,
  TextEditingController? controller,
});

/// Whether [field]'s validator currently fails on the controller text (the
/// same validator `Form.validate()` just ran; nothing is changed).
bool iameFieldFails(BuildContext context, IameValidatedField field) =>
    field.validator?.call(context, field.controller?.text) != null;

/// Shake keys of the failing [fields], in form order.
List<GlobalKey<AppShakeTargetState>> iameFailingFieldKeys(
        BuildContext context, List<IameValidatedField> fields) =>
    [
      for (final f in fields)
        if (iameFieldFails(context, f)) f.key,
    ];

/// After a refused `formKey.validate()`: scrolls to the first failing field
/// of [fields] and shakes the failing ones. Never awaited by the buttons.
Future<void> revealIameInvalidFields(
    BuildContext context, List<IameValidatedField> fields) {
  final failing = iameFailingFieldKeys(context, fields);
  if (failing.isEmpty) {
    return Future.value();
  }
  return revealFirstProblem(failing.first, alsoShake: failing.skip(1));
}
