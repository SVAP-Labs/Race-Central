import '/components/app_message.dart';
import '/components/event_visuals.dart';
import '/components/status_chip.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/form_field_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared look of the IAME, JK and MECO Register sheets. Each sheet keeps its
/// own fields, checks and saving; these widgets only draw them.

/// The rounded sheet surface, as tall as its content.
class RegisterSheetSurface extends StatelessWidget {
  const RegisterSheetSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).primaryBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
        ),
        // Scrolls on short windows instead of overflowing.
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.0, 24.0, 20.0,
              24.0 + MediaQuery.viewPaddingOf(context).bottom),
          child: child,
        ),
      );
}

/// Shown while the categories load.
class RegisterSheetLoading extends StatelessWidget {
  const RegisterSheetLoading({super.key});

  @override
  Widget build(BuildContext context) => RegisterSheetSurface(
        child: SizedBox(
          height: 240.0,
          child: SpinKitWave(
            color: FlutterFlowTheme.of(context).primary,
            size: 40.0,
          ),
        ),
      );
}

/// Title, the championship's own [fields], the [error] and the two buttons.
class RegisterSheet extends StatelessWidget {
  const RegisterSheet({
    super.key,
    required this.formKey,
    required this.fields,
    required this.error,
    required this.onRegister,
  });

  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final String? error;
  final Future<void> Function() onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return RegisterSheetSurface(
      child: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.disabled,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Event Registration',
              style: theme.headlineSmall.override(
                font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                color: theme.tertiary,
                fontSize: 22.0,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              'Please fill in the details below to register for the event.',
              style: theme.bodyMedium.override(
                color: theme.secondaryText,
                letterSpacing: 0.0,
              ),
            ),
            for (final field in fields)
              Padding(padding: const EdgeInsets.only(top: 18.0), child: field),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 18.0),
                child: StatusChip(
                  type: AppMessageType.error,
                  icon: Icons.error_outline_rounded,
                  label: error!,
                ),
              ),
            const SizedBox(height: 24.0),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: EventButton(
                    text: 'Cancel',
                    kind: EventButtonKind.outline,
                    height: 44.0,
                    onPressed: () async => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  flex: 3,
                  child: EventButton(
                    text: 'Register',
                    kind: EventButtonKind.primary,
                    height: 44.0,
                    onPressed: onRegister,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A label above a white box holding the dropdown (or its loading spinner).
class RegisterSheetField extends StatelessWidget {
  const RegisterSheetField({
    super.key,
    required this.label,
    required this.child,
    this.wrapBox,
  });

  final String label;
  final Widget child;

  /// Wraps the box only, not the label (IAME: shake on a refused Register).
  final Widget Function(Widget box)? wrapBox;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final box = Container(
      width: double.infinity,
      height: 50.0,
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.accent2),
      ),
      child: child,
    );
    return Column(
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
        wrapBox?.call(box) ?? box,
      ],
    );
  }
}

/// The dropdown inside a [RegisterSheetField].
class RegisterSheetDropdown extends StatelessWidget {
  const RegisterSheetDropdown({
    super.key,
    required this.controller,
    required this.options,
    required this.hint,
    required this.onChanged,
  });

  final FormFieldController<String> controller;
  final List<String> options;
  final String hint;
  final void Function(String? value) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return FlutterFlowDropDown<String>(
      controller: controller,
      options: options,
      onChanged: onChanged,
      height: 48.0,
      textStyle: theme.bodyMedium.override(fontSize: 15.0, letterSpacing: 0.0),
      hintText: hint,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: theme.tertiary,
        size: 24.0,
      ),
      fillColor: theme.secondaryBackground,
      elevation: 2.0,
      borderColor: Colors.transparent,
      borderWidth: 0.0,
      borderRadius: 11.0,
      margin: const EdgeInsetsDirectional.symmetric(horizontal: 14.0),
      hidesUnderline: true,
      isOverButton: false,
      isSearchable: false,
      isMultiSelect: false,
    );
  }
}
