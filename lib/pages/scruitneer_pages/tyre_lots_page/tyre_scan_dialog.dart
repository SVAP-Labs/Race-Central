// TA1: camera + scanner-gun dialog for tyre barcodes (register, cross-check,
// quick "Scan to check"). The camera (mobile_scanner) works on Android, iOS
// and web (https or localhost only); when it can't start, a styled message
// says so and the scanner-gun / typed field keeps working.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '/flutter_flow/flutter_flow_theme.dart';
import 'tyre_lots_helpers.dart';

Color tyreScanToneColor(FlutterFlowTheme theme, TyreScanTone tone) =>
    switch (tone) {
      TyreScanTone.neutral => theme.tertiary,
      TyreScanTone.success => theme.success,
      TyreScanTone.warning => theme.accent4,
      TyreScanTone.error => theme.error,
    };

IconData tyreScanToneIcon(TyreScanTone tone) => switch (tone) {
      TyreScanTone.neutral => Icons.info_outline_rounded,
      TyreScanTone.success => Icons.check_circle_rounded,
      TyreScanTone.warning => Icons.help_outline_rounded,
      TyreScanTone.error => Icons.error_outline_rounded,
    };

/// Result card (tinted by tone) used in the dialog and on the Check tab.
class TyreScanFeedbackCard extends StatelessWidget {
  const TyreScanFeedbackCard({super.key, required this.feedback});

  final TyreScanFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final accent = tyreScanToneColor(theme, feedback.tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(tyreScanToneIcon(feedback.tone), color: accent, size: 22.0),
          const SizedBox(width: 10.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feedback.title,
                  style: theme.bodyMedium.override(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.0,
                  ),
                ),
                for (final line in feedback.lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 2.0),
                    child: Text(
                      line,
                      style: theme.bodySmall.override(
                        color: theme.secondaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the scan dialog. [onCode] handles one trimmed code and returns what
/// to show (null = ignore silently). [isComplete] closes the dialog shortly
/// after it turns true (full lot). With [showGunField] a focused field takes
/// scanner-gun input (no on-screen keyboard until the keyboard button is
/// tapped). With [keepHistory] every answer stays listed, newest first.
Future<void> showTyreScanDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required TyreScanFeedback? Function(String code) onCode,
  bool Function()? isComplete,
  bool showGunField = false,
  bool keepHistory = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _TyreScanDialog(
      title: title,
      hint: hint,
      onCode: onCode,
      isComplete: isComplete,
      showGunField: showGunField,
      keepHistory: keepHistory,
    ),
  );
}

class _TyreScanDialog extends StatefulWidget {
  const _TyreScanDialog({
    required this.title,
    required this.hint,
    required this.onCode,
    required this.isComplete,
    required this.showGunField,
    required this.keepHistory,
  });

  final String title;
  final String hint;
  final TyreScanFeedback? Function(String code) onCode;
  final bool Function()? isComplete;
  final bool showGunField;
  final bool keepHistory;

  @override
  State<_TyreScanDialog> createState() => _TyreScanDialogState();
}

class _TyreScanDialogState extends State<_TyreScanDialog> {
  final MobileScannerController _controller = MobileScannerController();
  final ScanCooldown _cooldown = ScanCooldown();
  final TextEditingController _gunController = TextEditingController();
  final FocusNode _gunFocus = FocusNode();
  final List<TyreScanFeedback> _history = [];
  TyreScanFeedback? _latest;
  bool _stuck = false;
  bool _closing = false;
  bool _typing = false;
  Timer? _stuckTimer;

  @override
  void initState() {
    super.initState();
    _stuckTimer = Timer(const Duration(seconds: 8), () {
      if (mounted && !_controller.value.isInitialized) {
        setState(() => _stuck = true);
      }
    });
  }

  @override
  void dispose() {
    _stuckTimer?.cancel();
    unawaited(_controller.dispose());
    _gunController.dispose();
    _gunFocus.dispose();
    super.dispose();
  }

  void _handle(String raw) {
    if (_closing) return;
    final code = raw.trim();
    if (code.isEmpty) return;
    final feedback = widget.onCode(code);
    if (feedback == null) return;
    setState(() {
      _latest = feedback;
      if (widget.keepHistory) _history.insert(0, feedback);
    });
    if (widget.isComplete?.call() ?? false) {
      _closing = true;
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    final now = DateTime.now();
    // Every code in the frame: a tyre already handled must not hide the
    // new one next to it.
    for (final b in capture.barcodes) {
      final raw = (b.rawValue ?? '').trim();
      if (!_cooldown.accept(raw, now)) continue;
      _handle(raw);
      if (_closing) break;
    }
  }

  void _onGunSubmit(String value) {
    _gunController.clear();
    _handle(value);
    _gunFocus.requestFocus();
  }

  Widget _cameraMessage(FlutterFlowTheme theme, IconData icon, String text,
      {bool busy = false}) {
    return Container(
      color: theme.accent3,
      padding: const EdgeInsets.all(20.0),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                SizedBox(
                  width: 28.0,
                  height: 28.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.primary,
                  ),
                )
              else
                Icon(icon, color: theme.primary, size: 32.0),
              const SizedBox(height: 12.0),
              Text(
                text,
                textAlign: TextAlign.center,
                style: theme.bodySmall.override(
                  color: theme.secondaryBackground,
                  letterSpacing: 0.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // Height left above the on-screen keyboard (gun field typing mode).
    final available = MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    final cameraHeight = (available * 0.35).clamp(120.0, 320.0);
    // Newest answer is shown on its own; keep the list short.
    final earlier = _history.skip(1).take(20).toList();
    return Dialog(
      backgroundColor: theme.secondaryBackground,
      insetPadding: const EdgeInsets.all(12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480.0,
          maxHeight: available > 0 ? available : double.infinity,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      color: theme.tertiary, size: 22.0),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.titleMedium.override(
                        color: theme.primaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: theme.secondaryText),
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              // Scrolls when the keyboard leaves little room (no overflow).
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.0),
                        child: SizedBox(
                          height: cameraHeight,
                          child: MobileScanner(
                            controller: _controller,
                            onDetect: _onDetect,
                            placeholderBuilder: (context) => _cameraMessage(
                              theme,
                              Icons.photo_camera_rounded,
                              _stuck
                                  ? kTyreCameraStuckMessage
                                  : 'Starting camera… If asked, allow camera access.',
                              busy: !_stuck,
                            ),
                            errorBuilder: (context, error) => _cameraMessage(
                              theme,
                              Icons.no_photography_rounded,
                              error.errorCode ==
                                      MobileScannerErrorCode.permissionDenied
                                  ? kTyreCameraDeniedMessage
                                  : kTyreCameraUnavailableMessage,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      TyreScanFeedbackCard(
                        feedback: _latest ??
                            TyreScanFeedback(
                              tone: TyreScanTone.neutral,
                              title: widget.hint,
                            ),
                      ),
                      if (widget.showGunField) ...[
                        const SizedBox(height: 10.0),
                        TextField(
                          controller: _gunController,
                          focusNode: _gunFocus,
                          autofocus: true,
                          keyboardType:
                              _typing ? TextInputType.text : TextInputType.none,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
                          ],
                          onSubmitted: _onGunSubmit,
                          style: theme.bodyMedium.override(letterSpacing: 0.0),
                          decoration: tyreInputDecoration(
                            theme,
                            label: 'Scanner gun or typed barcode',
                            icon: Icons.keyboard_alt_outlined,
                          ).copyWith(
                            suffixIcon: IconButton(
                              tooltip:
                                  _typing ? 'Hide keyboard' : 'Type a barcode',
                              icon: Icon(
                                _typing
                                    ? Icons.keyboard_hide_rounded
                                    : Icons.keyboard_rounded,
                                color: theme.tertiary,
                              ),
                              onPressed: () {
                                setState(() => _typing = !_typing);
                                _gunFocus.unfocus();
                                Future.delayed(const Duration(milliseconds: 50),
                                    () => _gunFocus.requestFocus());
                              },
                            ),
                          ),
                        ),
                      ],
                      if (widget.keepHistory && earlier.isNotEmpty) ...[
                        const SizedBox(height: 10.0),
                        Text(
                          'Earlier scans',
                          style: theme.labelMedium.override(
                            color: theme.secondaryText,
                            letterSpacing: 0.0,
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        for (final f in earlier)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: TyreScanFeedbackCard(feedback: f),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6.0),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Torch',
                    onPressed: () => _controller.toggleTorch(),
                    icon: Icon(Icons.flashlight_on_rounded,
                        color: theme.secondaryText),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    onPressed: () => _controller.switchCamera(),
                    icon: Icon(Icons.cameraswitch_rounded,
                        color: theme.secondaryText),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Done',
                      style: theme.titleSmall.override(
                        color: theme.tertiary,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Outlined input look used on the Tyres page (white fill, `alternate`
/// border, blue focus).
InputDecoration tyreInputDecoration(
  FlutterFlowTheme theme, {
  required String label,
  String? hint,
  IconData? icon,
}) {
  OutlineInputBorder border(Color c, [double w = 1.0]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    isDense: true,
    labelText: label,
    hintText: hint,
    labelStyle: theme.bodySmall.override(
      color: theme.secondaryText,
      letterSpacing: 0.0,
    ),
    hintStyle: theme.bodySmall.override(
      color: theme.secondaryText,
      letterSpacing: 0.0,
    ),
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 20.0, color: theme.secondaryText),
    filled: true,
    fillColor: theme.secondaryBackground,
    enabledBorder: border(theme.alternate),
    focusedBorder: border(theme.tertiary, 1.5),
    errorBorder: border(theme.error),
    focusedErrorBorder: border(theme.error, 1.5),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 12.0, vertical: 14.0),
  );
}
