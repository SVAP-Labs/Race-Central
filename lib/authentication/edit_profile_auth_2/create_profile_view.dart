import '/authentication/profile_form_view.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'edit_profile_auth2_model.dart';
import 'package:flutter/material.dart';

/// Create Profile's form (first save after sign-up) in the shared profile
/// layout. No back button: the profile has to be completed. The form widget
/// fills the [model]'s controllers before building this, and keeps the photo
/// upload and the saving.
class CreateProfileView extends StatelessWidget {
  const CreateProfileView({
    super.key,
    required this.title,
    required this.saveText,
    required this.model,
    required this.dateOfBirth,
    required this.photo,
    required this.onTitleChanged,
    required this.onPickDateOfBirth,
    required this.onBloodGroupChanged,
    required this.onGenderChanged,
    required this.onSave,
  });

  final String title;
  final String saveText;
  final EditProfileAuth2Model model;

  /// The newly picked date, else the stored one.
  final DateTime? dateOfBirth;

  /// The photo upload block.
  final Widget photo;
  final ValueChanged<String?> onTitleChanged;
  final VoidCallback onPickDateOfBirth;
  final ValueChanged<String?> onBloodGroupChanged;
  final ValueChanged<String?> onGenderChanged;
  final Future<void> Function() onSave;

  @override
  Widget build(BuildContext context) => ProfileFormView(
        title: title,
        formKey: model.formKey,
        photo: photo,
        nameNote: 'As per Passport / Govt ID',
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
        dateOfBirth: dateOfBirth,
        bloodGroupController: model.bloodDropDownValueController!,
        genderController: model.genderDropDownValueController!,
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
        saveText: saveText,
        onTitleChanged: onTitleChanged,
        onPickDateOfBirth: onPickDateOfBirth,
        onBloodGroupChanged: onBloodGroupChanged,
        onGenderChanged: onGenderChanged,
        onSave: onSave,
      );
}
