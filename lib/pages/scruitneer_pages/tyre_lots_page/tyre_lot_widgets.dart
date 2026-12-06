// TA1: shared tyre-lot display widgets (scrutineer Tyres page and the
// driver's read-only "Allocated Tyres" sheet). Theme tokens only.

import 'package:flutter/material.dart';

import '/components/app_message.dart';
import '/components/status_chip.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'tyre_lots_helpers.dart';

/// White card with the `alternate` border used on the Tyres page.
class TyreSectionCard extends StatelessWidget {
  const TyreSectionCard({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.padding = const EdgeInsets.all(16.0),
  });

  final Widget child;
  final String? title;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: theme.tertiary, size: 20.0),
                  const SizedBox(width: 8.0),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: theme.titleMedium.override(letterSpacing: 0.0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
          ],
          child,
        ],
      ),
    );
  }
}

/// Small rounded barcode label.
class TyreBarcodeChip extends StatelessWidget {
  const TyreBarcodeChip({super.key, required this.code, this.onRemove});

  final String code;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding:
          EdgeInsets.fromLTRB(10.0, 5.0, onRemove == null ? 10.0 : 4.0, 5.0),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              code,
              style: theme.bodySmall.override(
                color: theme.primaryText,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (onRemove != null)
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(12.0),
              child: Padding(
                padding: const EdgeInsets.only(left: 4.0),
                child: Icon(Icons.close_rounded,
                    size: 16.0, color: theme.secondaryText),
              ),
            ),
        ],
      ),
    );
  }
}

/// Race / Practice pill of a batch.
class TyreAllocationPill extends StatelessWidget {
  const TyreAllocationPill({super.key, required this.allocation});

  final String allocation;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isRace = allocation.trim() == kAllocationRace;
    final accent = isRace ? theme.primary : theme.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isRace ? 0.35 : 0.12),
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Text(
        allocationLabel(allocation),
        style: theme.bodySmall.override(
          color: theme.primaryText,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.0,
        ),
      ),
    );
  }
}

/// The batches of a lot: "Batch n" + Race/Practice + barcodes.
class TyreBatchesView extends StatelessWidget {
  const TyreBatchesView({super.key, required this.lot});

  final TyreLot lot;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (lot.batches.isEmpty) {
      return Text(
        'No tyres recorded for this lot.',
        style: theme.bodySmall.override(
          color: theme.secondaryText,
          letterSpacing: 0.0,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in lot.batches)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Batch ${b.batchNo}',
                      style: theme.bodyMedium.override(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.0,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    TyreAllocationPill(allocation: b.allocation),
                    const SizedBox(width: 8.0),
                    Text(
                      '${b.barcodes.length} ${b.barcodes.length == 1 ? 'tyre' : 'tyres'}',
                      style: theme.bodySmall.override(
                        color: theme.secondaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: [
                    for (final c in b.barcodes) TyreBarcodeChip(code: c),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Expandable lot card: lot no + category, assignment, batches. [onDelete]
/// shows a "Delete lot" button (only pass it for unassigned lots).
class TyreLotCard extends StatelessWidget {
  const TyreLotCard({
    super.key,
    required this.lot,
    required this.driverName,
    this.onDelete,
    this.initiallyExpanded = false,
  });

  final TyreLot lot;

  /// Name for an assigned lot ('-' when unknown); ignored when unassigned.
  final String driverName;
  final VoidCallback? onDelete;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: theme.tertiary,
          collapsedIconColor: theme.secondaryText,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16.0),
          childrenPadding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 12.0),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(
            'Lot ${lot.lotNumber.isEmpty ? kTyreDash : lot.lotNumber} · ${lot.categoryLabel}',
            style: theme.titleSmall.override(letterSpacing: 0.0),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${lotSizeSummary(lot)} · ${lotAllocationSummary(lot)}',
                  style: theme.bodySmall.override(
                    color: theme.secondaryText,
                    letterSpacing: 0.0,
                  ),
                ),
                const SizedBox(height: 6.0),
                lot.isAssigned
                    ? StatusChip(
                        type: AppMessageType.success,
                        icon: Icons.person_rounded,
                        label: tyreCompLine(lot.assignedCompNo, driverName),
                      )
                    : const StatusChip(
                        type: AppMessageType.info,
                        icon: Icons.hourglass_empty_rounded,
                        label: 'Not assigned',
                      ),
              ],
            ),
          ),
          children: [
            TyreBatchesView(lot: lot),
            if (onDelete != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline_rounded,
                      color: theme.error, size: 20.0),
                  label: Text(
                    'Delete lot',
                    style: theme.bodyMedium.override(
                      color: theme.error,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.0,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
