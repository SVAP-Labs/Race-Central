import '/authentication/profile_form_helpers.dart';
import '/components/app_page.dart';
import '/components/event_visuals.dart';
import '/components/register_sheet.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const kBloodGroupOptions = <String>[
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
  'Other',
];

const kGenderOptions = <String>['MALE', 'FEMALE'];

/// One text field's state, owned by the page's model.
class ProfileTextInput {
  const ProfileTextInput({
    required this.controller,
    required this.focusNode,
    required this.validator,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final FormFieldValidator<String>? validator;
}

/// The profile form's layout on the shared page template (2026-12-26), used by
/// Edit Profile (`EditProfileView`) and Create Profile (`CreateProfileView`).
/// Layout only: each page keeps its own model, required checks and saving.
class ProfileFormView extends StatelessWidget {
  const ProfileFormView({
    super.key,
    required this.title,
    required this.formKey,
    required this.photo,
    required this.nameNote,
    required this.titleController,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.bloodGroupController,
    required this.genderController,
    required this.code,
    required this.contactNumber,
    required this.parentName,
    required this.parentEmail,
    required this.saveText,
    required this.onTitleChanged,
    required this.onPickDateOfBirth,
    required this.onBloodGroupChanged,
    required this.onGenderChanged,
    required this.onSave,
    this.onBack,
    this.onEdited,
  });

  final String title;
  final GlobalKey<FormState> formKey;

  /// The photo upload block.
  final Widget photo;

  /// Which document the name must match.
  final String nameNote;
  final FormFieldController<String> titleController;
  final ProfileTextInput firstName;
  final ProfileTextInput lastName;
  final DateTime? dateOfBirth;
  final FormFieldController<String> bloodGroupController;
  final FormFieldController<String> genderController;
  final ProfileTextInput code;
  final ProfileTextInput contactNumber;
  final ProfileTextInput parentName;
  final ProfileTextInput parentEmail;
  final String saveText;

  final ValueChanged<String?> onTitleChanged;
  final VoidCallback onPickDateOfBirth;
  final ValueChanged<String?> onBloodGroupChanged;
  final ValueChanged<String?> onGenderChanged;
  final Future<void> Function() onSave;

  /// Null = no back button (Create Profile).
  final VoidCallback? onBack;

  /// The user typed in a text field.
  final VoidCallback? onEdited;

  @override
  Widget build(BuildContext context) {
    // Room for the short boxes (title, code), wider with larger text.
    final textScaler = MediaQuery.textScalerOf(context);
    final dob = dateOfBirth;

    return Form(
      key: formKey,
      autovalidateMode: AutovalidateMode.disabled,
      child: AppPage(
        title: title,
        showBack: onBack != null,
        onBack: onBack,
        children: [
          AppCard(child: Center(child: photo)),
          const AppSectionHeading('Name'),
          _FieldCard(
            note: nameNote,
            children: [
              _FieldPair(
                firstWidth: 54.0 + textScaler.scale(34.0),
                first: MergeSemantics(
                  child: RegisterSheetField(
                    label: 'Title',
                    child: RegisterSheetDropdown(
                      controller: titleController,
                      options: kProfileTitleOptions,
                      hint: kProfileDefaultTitle,
                      onChanged: onTitleChanged,
                    ),
                  ),
                ),
                second: _ProfileTextField(
                  label: 'First Name',
                  onEdited: onEdited,
                  input: firstName,
                  nameAutofill: true,
                  capitalization: TextCapitalization.characters,
                ),
              ),
              _ProfileTextField(
                label: 'Last Name',
                onEdited: onEdited,
                input: lastName,
                nameAutofill: true,
                capitalization: TextCapitalization.characters,
              ),
            ],
          ),
          const AppSectionHeading('Personal Details'),
          _FieldCard(
            children: [
              _DateField(
                label: 'Date Of Birth',
                value: dob == null ? null : dateTimeFormat('yMMMd', dob),
                onTap: onPickDateOfBirth,
              ),
              _FieldPair(
                first: MergeSemantics(
                  child: RegisterSheetField(
                    label: 'Blood Group',
                    child: RegisterSheetDropdown(
                      controller: bloodGroupController,
                      options: kBloodGroupOptions,
                      hint: 'Select',
                      onChanged: onBloodGroupChanged,
                    ),
                  ),
                ),
                second: MergeSemantics(
                  child: RegisterSheetField(
                    label: 'Gender',
                    child: RegisterSheetDropdown(
                      controller: genderController,
                      options: kGenderOptions,
                      hint: 'Select',
                      onChanged: onGenderChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const AppSectionHeading('Contact'),
          _FieldCard(
            children: [
              _FieldPair(
                firstWidth: 34.0 + textScaler.scale(50.0),
                first: _ProfileTextField(
                  label: 'Code',
                  onEdited: onEdited,
                  hint: '+91',
                  input: code,
                  maxLength: 5,
                  keyboardType: FFKeyboardType.signedDecimal.flutterValue,
                ),
                second: _ProfileTextField(
                  label: 'Contact Number',
                  onEdited: onEdited,
                  input: contactNumber,
                  keyboardType: FFKeyboardType.signedDecimal.flutterValue,
                ),
              ),
            ],
          ),
          const AppSectionHeading('Parent / Guardian'),
          _FieldCard(
            note: 'In case of a minor',
            children: [
              _ProfileTextField(
                label: 'Parent / Guardian Name',
                onEdited: onEdited,
                hint: 'Father / Mother / Guardian Name',
                input: parentName,
                nameAutofill: true,
                capitalization: TextCapitalization.words,
              ),
              _ProfileTextField(
                label: 'Parent / Alternate e-mail',
                onEdited: onEdited,
                input: parentEmail,
                nameAutofill: true,
                capitalization: TextCapitalization.none,
              ),
            ],
          ),
          EventButton(
            text: saveText,
            kind: EventButtonKind.primary,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}

/// White card with an optional [note] and fields 16 dp apart.
class _FieldCard extends StatelessWidget {
  const _FieldCard({this.note, required this.children});

  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null) ...[
            Text(
              note!,
              style: theme.bodyMedium.override(
                color: theme.secondaryText,
                letterSpacing: 0.0,
              ),
            ),
            const SizedBox(height: 16.0),
          ],
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 16.0),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Two fields side by side; one above the other when there is no room (small
/// phone or large text). [firstWidth] null = equal widths.
class _FieldPair extends StatelessWidget {
  const _FieldPair({
    required this.first,
    required this.second,
    this.firstWidth,
  });

  final Widget first;
  final Widget second;
  final double? firstWidth;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final minSecond = MediaQuery.textScalerOf(context).scale(124.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final firstNeeds = firstWidth ?? minSecond;
        if (constraints.maxWidth < firstNeeds + gap + minSecond) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 16.0), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            firstWidth == null
                ? Expanded(child: first)
                : SizedBox(width: firstWidth, child: first),
            const SizedBox(width: gap),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

/// Label above a text box that matches [RegisterSheetField].
class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.label,
    required this.input,
    required this.onEdited,
    this.hint,
    this.nameAutofill = false,
    this.capitalization,
    this.keyboardType,
    this.maxLength,
  });

  final String label;
  final String? hint;
  final ProfileTextInput input;
  final VoidCallback? onEdited;
  final bool nameAutofill;

  /// Also applied to typed text where there is no phone keyboard to do it
  /// (web). Null = as typed.
  final TextCapitalization? capitalization;
  final TextInputType? keyboardType;
  final int? maxLength;

  OutlineInputBorder _border(Color color, [double width = 1.0]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final caps = capitalization;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.bodyMedium.override(
              font: GoogleFonts.inter(fontWeight: FontWeight.w500),
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8.0),
          TextFormField(
            controller: input.controller,
            focusNode: input.focusNode,
            onChanged: (_) => onEdited?.call(),
            autofillHints: nameAutofill ? const [AutofillHints.name] : null,
            textCapitalization: caps ?? TextCapitalization.none,
            keyboardType: keyboardType,
            maxLength: maxLength,
            buildCounter: (context,
                    {required currentLength, required isFocused, maxLength}) =>
                null,
            style: theme.bodyMedium.override(
              color: theme.primaryText,
              fontSize: 15.0,
              letterSpacing: 0.0,
            ),
            cursorColor: theme.tertiary,
            validator: input.validator,
            inputFormatters: [
              if (caps != null && !isAndroid && !isiOS)
                TextInputFormatter.withFunction(
                  (oldValue, newValue) => TextEditingValue(
                    selection: newValue.selection,
                    text: newValue.text.toCapitalization(caps),
                  ),
                ),
            ],
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: theme.bodyMedium.override(
                color: theme.secondaryText,
                fontSize: 15.0,
                letterSpacing: 0.0,
              ),
              errorMaxLines: 3,
              errorStyle: theme.bodySmall.override(
                color: theme.error,
                letterSpacing: 0.0,
              ),
              filled: true,
              fillColor: theme.secondaryBackground,
              constraints: const BoxConstraints(minHeight: 50.0),
              // Same height and text start as the dropdown boxes (the outline
              // border adds 4 dp at the sides).
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 11.0, vertical: 13.0),
              enabledBorder: _border(theme.accent2),
              focusedBorder: _border(theme.tertiary, 2.0),
              errorBorder: _border(theme.error),
              focusedErrorBorder: _border(theme.error, 2.0),
            ),
          ),
        ],
      ),
    );
  }
}

/// Date box: the whole box opens the picker.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: RegisterSheetField(
          label: label,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(11.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value ?? 'Select date',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyMedium.override(
                          color: value == null
                              ? theme.secondaryText
                              : theme.primaryText,
                          fontSize: 15.0,
                          letterSpacing: 0.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Icon(
                      Icons.calendar_month_outlined,
                      color: theme.tertiary,
                      size: 22.0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
