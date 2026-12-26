import '/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'auth2_create_profile_model.dart';
export 'auth2_create_profile_model.dart';

class Auth2CreateProfileWidget extends StatefulWidget {
  const Auth2CreateProfileWidget({super.key});

  static String routeName = 'auth_2_createProfile';
  static String routePath = '/create-profile';

  @override
  State<Auth2CreateProfileWidget> createState() =>
      _Auth2CreateProfileWidgetState();
}

class _Auth2CreateProfileWidgetState extends State<Auth2CreateProfileWidget> {
  late Auth2CreateProfileModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => Auth2CreateProfileModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      // No way back: the profile has to be completed first.
      child: PopScope(
        canPop: false,
        child: wrapWithModel(
          model: _model.editProfileAuth2Model,
          updateCallback: () => safeSetState(() {}),
          child: EditProfileAuth2Widget(
            title: 'Create Driver Profile',
            confirmButtonText: 'Save & Continue',
            navigateAction: () async {
              context.pushNamed(Auth2ProfileWidget.routeName);
            },
          ),
        ),
      ),
    );
  }
}
