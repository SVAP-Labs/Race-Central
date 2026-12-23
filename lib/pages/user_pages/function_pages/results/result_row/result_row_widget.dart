import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'result_row_model.dart';
export 'result_row_model.dart';

/// One line of the race classification: position badge, driver, competition
/// number. A podium row gets the gold badge and a soft gold tint.
class ResultRowWidget extends StatefulWidget {
  const ResultRowWidget({
    super.key,
    this.rank,
    bool? isPodium,
    String? driver,
    String? team,
    String? compNo,
  })  : this.isPodium = isPodium ?? true,
        this.driver = driver ?? kMissingValue,
        this.team = team ?? kMissingValue,
        this.compNo = compNo ?? '';

  final int? rank;
  final bool isPodium;
  final String driver;
  final String team;
  final String compNo;

  @override
  State<ResultRowWidget> createState() => _ResultRowWidgetState();
}

class _ResultRowWidgetState extends State<ResultRowWidget> {
  late ResultRowModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ResultRowModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final podium = widget.isPodium;
    final rank = valueOrDefault<String>(widget.rank?.toString(), kMissingValue);
    final driver = valueOrDefault<String>(widget.driver, kMissingValue);
    final compNo = valueOrDash(widget.compNo);

    return Semantics(
      container: true,
      label: 'Position $rank, $driver, competition number $compNo',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: podium
              ? theme.primary.withValues(alpha: 0.14)
              : theme.primaryBackground,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36.0,
              height: 36.0,
              decoration: BoxDecoration(
                color: podium ? theme.primary : theme.alternate,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                rank,
                style: theme.labelLarge.override(
                  font: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  color: theme.primaryText,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                driver,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.titleMedium.override(
                  font: GoogleFonts.interTight(fontWeight: FontWeight.w500),
                  color: theme.primaryText,
                  fontSize: 16.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w500,
                  lineHeight: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 12.0),
            Text(
              compNo,
              style: theme.titleMedium.override(
                font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                color: theme.primaryText,
                fontSize: 18.0,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
