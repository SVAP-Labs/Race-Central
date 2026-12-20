import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Skip" in the top-right corner of the login and create-account screens.
///
/// Guest mode (App Review 5.1.1(v), 2026-12-20): opens the read-only list of
/// public events, so people can browse without an account. Place it as the
/// last child of a full-screen [Stack].
class GuestSkipButton extends StatelessWidget {
  const GuestSkipButton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return SafeArea(
      child: Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextButton(
            onPressed: () => context.pushNamed(GuestEventsPageWidget.routeName),
            style: TextButton.styleFrom(
              backgroundColor: Colors.transparent,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.0),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Skip',
                  style: theme.titleSmall.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    color: theme.tertiary,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4.0),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 18.0,
                  color: theme.tertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
