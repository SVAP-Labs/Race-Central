import '/flutter_flow/flutter_flow_util.dart';
import '/authentication/auth_validators.dart';
import '/index.dart';
import 'auth2_login_widget.dart' show Auth2LoginWidget;
import 'package:flutter/material.dart';

class Auth2LoginModel extends FlutterFlowModel<Auth2LoginWidget> {
  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  // Field errors show only after the first submit, then update while typing.
  AutovalidateMode autovalidateMode = AutovalidateMode.disabled;
  // Guards against a second submit (Enter key) while signing in.
  bool isSubmitting = false;

  // State field(s) for emailAddress widget.
  FocusNode? emailAddressFocusNode;
  TextEditingController? emailAddressTextController;
  String? Function(BuildContext, String?)? emailAddressTextControllerValidator;
  // State field(s) for password widget.
  late FocusNode passwordPasswordVisibilityFocusNode;
  FocusNode? passwordFocusNode;
  TextEditingController? passwordTextController;
  late bool passwordVisibility;
  String? Function(BuildContext, String?)? passwordTextControllerValidator;

  @override
  void initState(BuildContext context) {
    passwordPasswordVisibilityFocusNode = FocusNode();
    passwordVisibility = false;
    emailAddressTextControllerValidator = (_, value) => validateEmail(value);
    passwordTextControllerValidator =
        (_, value) => validateLoginPassword(value);
  }

  @override
  void dispose() {
    emailAddressFocusNode?.dispose();
    emailAddressTextController?.dispose();

    passwordFocusNode?.dispose();
    passwordTextController?.dispose();
    passwordPasswordVisibilityFocusNode.dispose();
  }
}
