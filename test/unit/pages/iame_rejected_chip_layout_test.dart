// IAME payment page: the "rejected" StatusChip replaces Submit (B6, 2026-11-28).
// It sits in the same `Row(mainAxisSize: min)` as the Submit button, which
// gives its child unbounded width, so the chip is wrapped in Flexible
// (QA finding 2026-11-28). Mirrors that structure on small phones.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_message.dart';
import 'package:race_central/components/status_chip.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('rejected chip in the Submit row fits at $width px',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final errors = <FlutterErrorDetails>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('GoogleFonts')) errors.add(d);
      };
      addTearDown(() => FlutterError.onError = old);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 15, 0, 0),
                  // Same as iame_registration_widget.dart (Submit row).
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Builder(
                        builder: (context) => const Flexible(
                          child: StatusChip(
                            type: AppMessageType.error,
                            icon: Icons.block_rounded,
                            label:
                                "This entry was rejected and can't be submitted again.",
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ));
      await tester.pump();
      FlutterError.onError = old;

      expect(errors.map((e) => e.exceptionAsString()).toList(), isEmpty);
    });
  }
}
