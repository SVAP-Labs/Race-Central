import '/authentication/profile_form_view.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart' show UserProfilePageWidget;
import '/pages/user_pages/unsaved_changes.dart';
import 'auth2_edit_profile_model.dart';
import 'package:flutter/material.dart';

/// Edit Profile's form in the shared profile layout; for drivers and
/// scrutineers. The page fills the [model]'s controllers before building this,
/// and keeps the photo upload and the saving.
class EditProfileView extends StatelessWidget {
  const EditProfileView({
    super.key,
    required this.model,
    required this.photo,
    required this.onBack,
    required this.onEdited,
    required this.onTitleChanged,
    required this.onPickDateOfBirth,
    required this.onBloodGroupChanged,
    required this.onGenderChanged,
    required this.onSave,
  });

  final Auth2EditProfileModel model;

  /// The photo upload block.
  final Widget photo;

  final VoidCallback onBack;

  /// The user typed in a text field.
  final VoidCallback onEdited;
  final ValueChanged<String?> onTitleChanged;
  final VoidCallback onPickDateOfBirth;
  final ValueChanged<String?> onBloodGroupChanged;
  final ValueChanged<String?> onGenderChanged;
  final Future<void> Function() onSave;

  @override
  Widget build(BuildContext context) => ProfileFormView(
        title: 'Edit Profile',
        formKey: model.formKey,
        photo: photo,
        nameNote: 'As on your Racing License / Passport / Govt ID',
        titleController: model.dropDownValueController!,
        firstName: ProfileTextInput(
          controller: model.firstNameTextController!,
          focusNode: model.firstNameFocusNode!,
          validator:
              model.firstNameTextControllerValidator.asValidator(context),
        ),
        lastName: ProfileTextInput(
          controller: model.lastNameTextController!,
          focusNode: model.lastNameFocusNode!,
          validator: model.lastNameTextControllerValidator.asValidator(context),
        ),
        dateOfBirth: model.psDOB,
        bloodGroupController: model.bloodDropDownValueController!,
        genderController: model.genderValueController!,
        code: ProfileTextInput(
          controller: model.textController3!,
          focusNode: model.textFieldFocusNode!,
          validator: model.textController3Validator.asValidator(context),
        ),
        contactNumber: ProfileTextInput(
          controller: model.primarycontactTextFieldTextController!,
          focusNode: model.primarycontactTextFieldFocusNode!,
          validator: model.primarycontactTextFieldTextControllerValidator
              .asValidator(context),
        ),
        parentName: ProfileTextInput(
          controller: model.parentNameTextController!,
          focusNode: model.parentNameFocusNode!,
          validator:
              model.parentNameTextControllerValidator.asValidator(context),
        ),
        parentEmail: ProfileTextInput(
          controller: model.parentemailTextController!,
          focusNode: model.parentemailFocusNode!,
          validator:
              model.parentemailTextControllerValidator.asValidator(context),
        ),
        saveText: 'Save Changes',
        onBack: onBack,
        onEdited: onEdited,
        onTitleChanged: onTitleChanged,
        onPickDateOfBirth: onPickDateOfBirth,
        onBloodGroupChanged: onBloodGroupChanged,
        onGenderChanged: onGenderChanged,
        onSave: onSave,
      );
}

/// Back from Edit Profile returns to Profile (user 2026-12-26), for drivers and
/// scrutineers: the header arrow (the `back` given to [builder]), the phone's
/// back button and the iOS swipe. Asks first (Stay / Leave, as the scrutiny
/// forms) when [page] has unsaved changes. Profile is the page below; after a
/// web refresh or a direct link there is none, so Profile is opened instead.
class BackToProfile extends StatelessWidget {
  const BackToProfile({super.key, required this.page, required this.builder});

  /// The page's state; it must rebuild this widget when its edits change.
  final UnsavedChangesMixin page;
  final Widget Function(VoidCallback back) builder;

  @override
  Widget build(BuildContext context) {
    final pageBelow = hasPageBelow(context);
    void back() => page.leavePage(
          ifNoPageBelow: () => context.goNamed(UserProfilePageWidget.routeName),
        );

    return UnsavedSwipeGuard(
      enabled: page.hasUnsavedChanges && pageBelow,
      onSwipe: back,
      child: PopScope(
        canPop: !page.hasUnsavedChanges && pageBelow,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            back();
          }
        },
        child: builder(back),
      ),
    );
  }
}
