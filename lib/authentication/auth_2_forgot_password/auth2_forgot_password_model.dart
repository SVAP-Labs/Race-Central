import '/flutter_flow/flutter_flow_util.dart';
import '/authentication/auth_validators.dart';
import '/index.dart';
import 'auth2_forgot_password_widget.dart' show Auth2ForgotPasswordWidget;
import 'package:flutter/material.dart';

class Auth2ForgotPasswordModel
    extends FlutterFlowModel<Auth2ForgotPasswordWidget> {
  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  // Field error shows only after the first submit, then updates while typing.
  AutovalidateMode autovalidateMode = AutovalidateMode.disabled;
  // Guards against a second submit (Enter key) while the email is sent.
  bool isSubmitting = false;

  // State field(s) for emailAddress widget.
  FocusNode? emailAddressFocusNode;
  TextEditingController? emailAddressTextController;
  String? Function(BuildContext, String?)? emailAddressTextControllerValidator;

  @override
  void initState(BuildContext context) {
    emailAddressTextControllerValidator = (_, value) => validateEmail(value);
  }

  @override
  void dispose() {
    emailAddressFocusNode?.dispose();
    emailAddressTextController?.dispose();
  }
}
