// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

class BackButtonOverrider extends StatefulWidget {
  const BackButtonOverrider({
    super.key,
    this.width,
    this.height,
    required this.onBack,
    this.canPop,
  });

  final double? width;
  final double? height;
  final Future Function() onBack;

  /// True = system back / iOS swipe-back pops the page normally. False = back
  /// is blocked (iOS swipe-back off) and [onBack] runs instead. In both cases
  /// [onBack] is not called after a pop that went through.
  /// Null (default, other pages) = blocked, and [onBack] also runs after one.
  final bool? canPop;

  @override
  State<BackButtonOverrider> createState() => _BackButtonOverriderState();
}

class _BackButtonOverriderState extends State<BackButtonOverrider> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.canPop ?? false,
      onPopInvokedWithResult: (bool popAllowed, dynamic result) async {
        if (popAllowed && widget.canPop != null) {
          return;
        }
        await widget.onBack.call();
      },
      child: SizedBox(
        width: widget.width,
        height: widget.height,
      ),
    );
  }
}
