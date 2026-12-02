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
    this.canPop = false,
  });

  final double? width;
  final double? height;
  final Future Function() onBack;

  /// True = system back / iOS swipe-back pops the page normally and [onBack]
  /// is not called. False (default) = back is blocked and [onBack] runs
  /// instead; this also turns the iOS swipe-back gesture off.
  final bool canPop;

  @override
  State<BackButtonOverrider> createState() => _BackButtonOverriderState();
}

class _BackButtonOverriderState extends State<BackButtonOverrider> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.canPop,
      onPopInvokedWithResult: (bool popAllowed, dynamic result) async {
        if (popAllowed && widget.canPop) {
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
